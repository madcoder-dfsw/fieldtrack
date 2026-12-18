class Job < ApplicationRecord
  # The only moves allowed between statuses. Completed and cancelled are final.
  TRANSITIONS = {
    "scheduled" => %w[en_route cancelled],
    "en_route" => %w[in_progress cancelled],
    "in_progress" => %w[completed],
    "completed" => [],
    "cancelled" => []
  }.freeze

  # The steps a technician works through in the field. Cancelling is an
  # office decision, so it is deliberately not in this list.
  FIELD_STATUSES = %w[en_route in_progress completed].freeze

  UNFINISHED_STATUSES = %w[scheduled en_route in_progress].freeze

  # Customer tracking links stop working this long after the appointment.
  TRACKING_LINK_LIFETIME = 30.days

  belongs_to :customer
  belongs_to :technician, class_name: "User"
  has_many :status_events, -> { order(:created_at, :id) },
    class_name: "JobStatusEvent", dependent: :destroy

  enum :status, {
    scheduled: "scheduled",
    en_route: "en_route",
    in_progress: "in_progress",
    completed: "completed",
    cancelled: "cancelled"
  }, validate: true

  validates :title, presence: true, length: { maximum: 150 }
  validates :description, length: { maximum: 2000 }
  validates :scheduled_start, :scheduled_end, presence: true
  validates :completion_notes, length: { maximum: 2000 }

  validate :valid_time_range
  validate :assigned_user_is_technician
  validate :technician_is_free, if: :booking_changed?

  scope :chronological, -> { order(:scheduled_start, :id) }
  scope :unfinished, -> { where(status: UNFINISHED_STATUSES) }
  scope :underway, -> { where(status: %w[en_route in_progress]) }
  scope :on_day, ->(date) { where(scheduled_start: date.in_time_zone.all_day) }

  # Two ranges overlap when each starts before the other ends. The end is
  # exclusive, so 9:00-10:00 and 10:00-11:00 do not overlap.
  scope :overlapping, ->(starts_at, ends_at) {
    where("jobs.scheduled_start < ? AND jobs.scheduled_end > ?", ends_at, starts_at)
  }

  # Unfinished and past its scheduled end.
  scope :overdue, -> { unfinished.where("jobs.scheduled_end < ?", Time.current) }

  # The start time has passed and work has not begun.
  scope :late_to_start, -> {
    where(status: %w[scheduled en_route]).where("jobs.scheduled_start < ?", Time.current)
  }

  scope :needing_attention, -> { overdue.or(late_to_start) }

  after_commit :broadcast_refreshes

  def self.search(query)
    return all if query.blank?

    term = "%#{sanitize_sql_like(query.strip)}%"

    joins(:customer).where(
      "jobs.title ILIKE :term OR customers.name ILIKE :term",
      term: term
    )
  end

  # Non-cancelled jobs that overlap the window, grouped by technician id.
  # Used to show who is free before a booking is saved.
  def self.conflicts_by_technician(starts_at, ends_at, except: nil)
    return {} unless starts_at && ends_at && ends_at > starts_at

    not_cancelled
      .where.not(id: except)
      .overlapping(starts_at, ends_at)
      .chronological
      .group_by(&:technician_id)
  end

  def self.find_by_tracking_token(token)
    find_signed(token, purpose: :tracking)
  end

  # Saves a new or edited booking. Returns false with errors on the record
  # when it cannot be saved, including when the database rejects a
  # double-booking that slipped past the validation (two people booking the
  # same technician at the same moment).
  def save_booking(by:)
    transaction do
      booking = new_record?
      save!
      status_events.create!(user: by, to_status: status) if booking
    end

    true
  rescue ActiveRecord::RecordInvalid
    false
  rescue ActiveRecord::StatementInvalid => error
    raise unless error.cause.is_a?(PG::ExclusionViolation)

    errors.add(:base, "#{technician.name} was just booked for an overlapping time. Choose another time or technician.")
    false
  end

  def can_transition_to?(new_status)
    TRANSITIONS.fetch(status, []).include?(new_status.to_s)
  end

  # The statuses this user may move the job to right now. Office staff can
  # make any valid move (including on a technician's behalf); a technician can
  # only work their own job forward; the owner is read-only.
  def statuses_available_to(user)
    allowed = TRANSITIONS.fetch(status, [])

    if user.office?
      allowed
    elsif user.technician? && technician_id == user.id
      allowed & FIELD_STATUSES
    else
      []
    end
  end

  # Moves the job to a new status and records who did it, in one transaction.
  # The row is locked first, so two people acting on the same job at once are
  # handled one after the other and the second sees the first one's result.
  def transition_to(new_status, by:, note: nil, completion_notes: nil)
    new_status = new_status.to_s

    with_lock do
      unless can_transition_to?(new_status)
        errors.add(:base, "This job is #{status.humanize.downcase} and cannot be changed to #{new_status.humanize.downcase}.")
        next false
      end

      previous_status = status
      self.status = new_status
      self.completion_notes = completion_notes.presence if new_status == "completed"
      save!

      status_events.create!(
        user: by,
        from_status: previous_status,
        to_status: new_status,
        note: note.presence
      )

      true
    end
  rescue ActiveRecord::RecordInvalid => error
    errors.add(:base, error.record.errors.full_messages.to_sentence) if errors.empty?

    # Put the unsaved status back, so the record matches the database and
    # the same object can be tried again.
    restore_attributes
    false
  end

  def finished?
    completed? || cancelled?
  end

  def overdue?
    !finished? && scheduled_end.present? && scheduled_end < Time.current
  end

  def late_to_start?
    (scheduled? || en_route?) &&
      scheduled_start.present? && scheduled_start < Time.current
  end

  def duration_minutes
    return 0 unless scheduled_start && scheduled_end

    ((scheduled_end - scheduled_start) / 60).to_i
  end

  def tracking_link_expires_at
    scheduled_end + TRACKING_LINK_LIFETIME
  end

  def tracking_link_active?
    tracking_link_expires_at.future?
  end

  # A signed token that identifies this job on the public tracking page.
  # It is only valid for tracking and stops working after the expiry time.
  def tracking_token
    signed_id(purpose: :tracking, expires_at: tracking_link_expires_at)
  end

  private

  def valid_time_range
    return unless scheduled_start && scheduled_end

    if scheduled_end <= scheduled_start
      errors.add(:scheduled_end, "must be after the start time")
    end
  end

  def assigned_user_is_technician
    return if technician.nil? || technician.technician?

    errors.add(:technician, "must have the technician role")
  end

  # Only re-check the schedule when the booking itself changes, so a status
  # update never fails because of a schedule check.
  def booking_changed?
    new_record? || will_save_change_to_technician_id? ||
      will_save_change_to_scheduled_start? || will_save_change_to_scheduled_end?
  end

  def technician_is_free
    return if cancelled? || technician.nil?
    return unless scheduled_start && scheduled_end && scheduled_end > scheduled_start

    clash = Job.not_cancelled
      .where(technician_id: technician_id)
      .where.not(id: id)
      .overlapping(scheduled_start, scheduled_end)
      .chronological
      .first

    return unless clash

    starts = clash.scheduled_start.strftime("%b %-d, %-l:%M %p")
    ends = clash.scheduled_end.strftime("%-l:%M %p")

    errors.add(
      :base,
      "#{technician.name} is already booked #{starts} – #{ends} (#{clash.title}). " \
      "Choose another time or technician."
    )
  end

  # Tells open pages to re-fetch themselves. The message carries no job data:
  # each browser reloads through the normal controllers, so everyone only ever
  # receives what their role is allowed to see.
  def broadcast_refreshes
    broadcast_refresh_to :dispatch

    [ technician_id, technician_id_before_last_save ].compact.uniq.each do |id|
      broadcast_refresh_to :technician, id
    end
  end
end
