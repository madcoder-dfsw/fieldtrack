# Small builders for the records most tests need.
module FactoryHelper
  PASSWORD = "TestPassword123!"

  def create_user(role, name: nil)
    User.create!(
      name: name || "Test #{role.to_s.humanize}",
      email_address: "#{role}-#{SecureRandom.hex(4)}@example.com",
      password: PASSWORD,
      role: role
    )
  end

  def create_customer(**attributes)
    defaults = { name: "John Smith", phone: "519-555-0101", address: "123 Main Street" }

    Customer.create!(defaults.merge(attributes))
  end

  # A one-hour job at 9:00 tomorrow unless told otherwise.
  def create_job(technician:, customer: nil, starts_at: nil, length: 1.hour, **attributes)
    starts_at ||= Time.current.tomorrow.change(hour: 9)

    defaults = {
      title: "Furnace repair",
      customer: customer || create_customer,
      technician: technician,
      scheduled_start: starts_at,
      scheduled_end: starts_at + length
    }

    Job.create!(defaults.merge(attributes))
  end
end
