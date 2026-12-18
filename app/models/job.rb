class Job < ApplicationRecord
  belongs_to :customer
  belongs_to :technician, class_name: "User"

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

  scope :chronological, -> { order(:scheduled_start) }

  def overdue?
    !completed? && !cancelled? &&
      scheduled_end.present? && scheduled_end < Time.current
  end

  def duration_minutes
    return 0 unless scheduled_start && scheduled_end

    ((scheduled_end - scheduled_start) / 60).to_i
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
end
