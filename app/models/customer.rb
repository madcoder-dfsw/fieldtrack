class Customer < ApplicationRecord
  has_many :jobs, dependent: :restrict_with_error

  validates :name, :phone, :address, presence: true

  validates :name, length: { maximum: 150 }
  validates :phone, length: { maximum: 40 }
  validates :address, length: { maximum: 500 }
  validates :notes, length: { maximum: 2000 }

  validates :email,
    format: { with: URI::MailTo::EMAIL_REGEXP },
    allow_blank: true

  normalizes :email, with: ->(email) { email.strip.downcase }

  def self.search(query)
    return all if query.blank?

    term = "%#{sanitize_sql_like(query.strip)}%"

    where(
      "name ILIKE :term OR email ILIKE :term OR phone ILIKE :term",
      term: term
    )
  end
end
