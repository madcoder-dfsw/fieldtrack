class User < ApplicationRecord
  has_many :assigned_jobs, class_name: "Job", foreign_key: :technician_id, dependent: :restrict_with_error
  has_many :job_status_events, dependent: :restrict_with_error

  has_secure_password

  has_many :sessions, dependent: :destroy

  normalizes :email_address, with: ->(email) { email.strip.downcase }

  enum :role, {
    office: 0,
    technician: 1,
    owner: 2
  }, validate: true

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true
end
