require "test_helper"

class JobTest < ActiveSupport::TestCase
  setup do
    @customer = Customer.create!(
      name: "John Smith",
      phone: "519-555-0101",
      address: "123 Main Street"
    )

    @technician = User.create!(
      name: "Test Technician",
      email_address: "job-model-tech@example.com",
      password: "TestPassword123!",
      role: :technician
    )

    @job = Job.new(
      title: "Plumbing repair",
      customer: @customer,
      technician: @technician,
      scheduled_start: 1.day.from_now,
      scheduled_end: 1.day.from_now + 1.hour
    )
  end

  test "valid job" do
    assert @job.valid?, @job.errors.full_messages.join(", ")
  end

  test "job defaults to scheduled" do
    assert @job.scheduled?
  end

  test "title is required" do
    @job.title = nil
    assert_not @job.valid?
  end

  test "customer is required" do
    @job.customer = nil
    assert_not @job.valid?
  end

  test "technician is required" do
    @job.technician = nil
    assert_not @job.valid?
  end

  test "end time must be after start time" do
    @job.scheduled_end = @job.scheduled_start
    assert_not @job.valid?
  end

  test "non-technician cannot be assigned" do
    @technician.update!(role: :office)

    @job.technician = @technician

    assert_not @job.valid?
    assert @job.errors[:technician].any?
  end

  test "duration is calculated in minutes" do
    @job.scheduled_end = @job.scheduled_start + 90.minutes

    assert_equal 90, @job.duration_minutes
  end

  test "unfinished past job is overdue" do
    @job.scheduled_start = 2.hours.ago
    @job.scheduled_end = 1.hour.ago

    assert @job.overdue?
  end

  test "completed job is not overdue" do
    @job.scheduled_start = 2.hours.ago
    @job.scheduled_end = 1.hour.ago
    @job.status = :completed

    assert_not @job.overdue?
  end
end
