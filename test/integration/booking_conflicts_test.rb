require "test_helper"

# Double-booking, as office staff meet it: the picker that shows who is free,
# and the refusal when a clashing booking is submitted anyway.
class BookingConflictsTest < ActionDispatch::IntegrationTest
  setup do
    # Monday at 10:00, so "tomorrow at 9:00" is Tuesday 16 June.
    travel_to Time.zone.local(2026, 6, 15, 10, 0)

    @office = create_user(:office)
    @busy = create_user(:technician, name: "Busy Bee")
    @free = create_user(:technician, name: "Free Bird")
    @customer = create_customer

    @nine = Time.zone.local(2026, 6, 16, 9, 0)
    @existing = create_job(technician: @busy, customer: @customer, title: "Existing job", starts_at: @nine)

    log_in @office
  end

  test "a clashing booking is refused with an explanation" do
    assert_no_difference "Job.count" do
      post jobs_path, params: { job: booking(technician: @busy, starts_at: @nine + 30.minutes) }
    end

    assert_response 422
    assert_select ".form-errors", /Busy Bee is already booked/
  end

  test "a back-to-back booking is accepted" do
    assert_difference "Job.count", 1 do
      post jobs_path, params: { job: booking(technician: @busy, starts_at: @nine + 1.hour) }
    end

    assert_redirected_to job_path(Job.order(:id).last)
  end

  test "the same time with another technician is accepted" do
    assert_difference "Job.count", 1 do
      post jobs_path, params: { job: booking(technician: @free, starts_at: @nine) }
    end
  end

  test "booking records who booked the job" do
    post jobs_path, params: { job: booking(technician: @free, starts_at: @nine) }

    event = Job.order(:id).last.status_events.first

    assert event.booking?
    assert_equal @office, event.user
  end

  test "rescheduling onto another job is refused" do
    later = create_job(technician: @busy, customer: @customer, title: "Later job", starts_at: @nine + 3.hours)

    patch job_path(later), params: {
      job: { scheduled_start: @nine + 30.minutes, scheduled_end: @nine + 90.minutes }
    }

    assert_response 422
    assert_equal @nine + 3.hours, later.reload.scheduled_start
  end

  test "reassigning to a free technician is accepted" do
    patch job_path(@existing), params: { job: { technician_id: @free.id } }

    assert_redirected_to job_path(@existing)
    assert_equal @free, @existing.reload.technician
  end

  test "a job that is underway can no longer be edited" do
    @existing.update!(status: "en_route")

    patch job_path(@existing), params: { job: { title: "Changed" } }

    assert_redirected_to job_path(@existing)
    assert_equal "Existing job", @existing.reload.title
  end

  test "the booking form shows who is free for the chosen time" do
    get availability_jobs_path, params: {
      scheduled_start: "2026-06-16T09:30",
      scheduled_end: "2026-06-16T10:30"
    }

    assert_response :success
    assert_select "turbo-frame#technician_picker"
    assert_select "label.picker__option--busy", /Busy Bee/
    assert_select "label.picker__option--busy", /Existing job/
    assert_select "label.picker__option--busy", text: /Free Bird/, count: 0
    assert_select "label.picker__option", /Free Bird\s+Free/
  end

  test "the availability check keeps the chosen technician selected" do
    get availability_jobs_path, params: {
      scheduled_start: "2026-06-16T13:00",
      scheduled_end: "2026-06-16T14:00",
      technician_id: @free.id
    }

    assert_select "input[type=radio][value=?][checked]", @free.id.to_s
    assert_select "label.picker__option--busy", count: 0
  end

  test "editing a job does not show it as clashing with itself" do
    get availability_jobs_path, params: {
      scheduled_start: "2026-06-16T09:00",
      scheduled_end: "2026-06-16T10:00",
      job_id: @existing.id
    }

    assert_select "label.picker__option--busy", count: 0
  end

  test "the availability check copes with a missing or invalid time" do
    get availability_jobs_path, params: { scheduled_start: "not a time", scheduled_end: "" }

    assert_response :success
    assert_select "label.picker__option--busy", count: 0
  end

  test "the new booking form opens with the technician picker" do
    get new_job_path(technician_id: @free.id, date: "2026-06-18")

    assert_response :success
    assert_select "form[data-controller=booking]"
    assert_select "input[type=radio][value=?][checked]", @free.id.to_s
    assert_select "input[name='job[scheduled_start]'][value=?]", "2026-06-18T09:00"
  end

  private

  def booking(technician:, starts_at:)
    {
      title: "New job",
      customer_id: @customer.id,
      technician_id: technician.id,
      scheduled_start: starts_at,
      scheduled_end: starts_at + 1.hour
    }
  end
end
