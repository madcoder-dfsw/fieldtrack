require "test_helper"

# Double-booking protection: the validation that explains the problem, and
# the database constraint that guarantees it.
class JobSchedulingTest < ActiveSupport::TestCase
  setup do
    @office = create_user(:office)
    @technician = create_user(:technician)
    @customer = create_customer
    @nine = Time.current.tomorrow.change(hour: 9)

    # Booked 9:00-10:00.
    @existing = create_job(technician: @technician, customer: @customer, starts_at: @nine)
  end

  test "an overlapping job for the same technician is rejected" do
    job = build_job(starts_at: @nine + 30.minutes)

    assert_not job.valid?
    assert_match "already booked", job.errors[:base].first
  end

  test "a job that surrounds an existing job is rejected" do
    job = build_job(starts_at: @nine - 1.hour, length: 3.hours)

    assert_not job.valid?
  end

  test "back-to-back jobs are allowed" do
    assert build_job(starts_at: @nine + 1.hour).valid?
    assert build_job(starts_at: @nine - 1.hour).valid?
  end

  test "another technician can be booked for the same time" do
    job = build_job(starts_at: @nine, technician: create_user(:technician))

    assert job.valid?
  end

  test "a cancelled job frees its time" do
    @existing.update!(status: "cancelled")

    assert build_job(starts_at: @nine).valid?
  end

  test "a completed job still holds its time" do
    @existing.update!(status: "completed")

    assert_not build_job(starts_at: @nine).valid?
  end

  test "changing a job does not clash with itself" do
    @existing.scheduled_end += 30.minutes

    assert @existing.valid?
  end

  test "moving a job onto another job is rejected" do
    later = create_job(technician: @technician, customer: @customer, starts_at: @nine + 2.hours)

    later.scheduled_start = @nine + 30.minutes
    later.scheduled_end = @nine + 90.minutes

    assert_not later.valid?
  end

  test "the database rejects a double-booking even when validation is skipped" do
    job = build_job(starts_at: @nine + 30.minutes)

    assert_raises(ActiveRecord::StatementInvalid) do
      job.save!(validate: false)
    end
  end

  test "the database allows back-to-back jobs" do
    job = build_job(starts_at: @nine + 1.hour)

    assert job.save(validate: false)
  end

  # Two people booking at the same moment can both pass the validation. This
  # stands in for that race by switching the validation off for one record.
  test "a booking the database rejects comes back as a validation error" do
    job = build_job(starts_at: @nine + 30.minutes)
    job.define_singleton_method(:technician_is_free) { }

    assert_no_difference "Job.count" do
      assert_not job.save_booking(by: @office)
    end

    assert_match "just booked", job.errors[:base].first
    assert job.new_record?
  end

  test "conflicts are grouped by technician for the availability check" do
    free_technician = create_user(:technician)

    conflicts = Job.conflicts_by_technician(@nine + 30.minutes, @nine + 90.minutes)

    assert_equal [ @existing ], conflicts[@technician.id]
    assert_nil conflicts[free_technician.id]
  end

  test "the availability check can leave out the job being edited" do
    conflicts = Job.conflicts_by_technician(@nine, @nine + 1.hour, except: @existing.id)

    assert_empty conflicts
  end

  test "the availability check needs a valid window" do
    assert_empty Job.conflicts_by_technician(@nine, @nine)
    assert_empty Job.conflicts_by_technician(nil, @nine)
  end

  private

  def build_job(starts_at:, length: 1.hour, technician: @technician)
    Job.new(
      title: "Second job",
      customer: @customer,
      technician: technician,
      scheduled_start: starts_at,
      scheduled_end: starts_at + length
    )
  end
end
