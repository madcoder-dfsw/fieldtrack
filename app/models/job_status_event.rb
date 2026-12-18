# One row per status change: who moved the job, from what, to what, and when.
# The first event for a job has no from_status and records the booking.
class JobStatusEvent < ApplicationRecord
  belongs_to :job
  belongs_to :user

  validates :to_status, inclusion: { in: Job.statuses.keys }
  validates :from_status, inclusion: { in: Job.statuses.keys }, allow_nil: true
  validates :note, length: { maximum: 500 }

  scope :recent, -> { order(created_at: :desc, id: :desc) }

  def booking?
    from_status.nil?
  end
end
