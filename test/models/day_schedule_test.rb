require "test_helper"

class DayScheduleTest < ActiveSupport::TestCase
  setup do
    # Monday at 10:00.
    travel_to Time.zone.local(2026, 6, 15, 10, 0)

    @today = Date.new(2026, 6, 15)
    @technician = create_user(:technician, name: "Alex")
    @other = create_user(:technician, name: "Ben")
    @customer = create_customer

    @morning = create_job(
      technician: @technician, customer: @customer,
      starts_at: Time.zone.local(2026, 6, 15, 9, 0), length: 1.hour
    )
  end

  test "groups the day's jobs by technician" do
    schedule = DaySchedule.new(@today)

    assert_equal [ @morning ], schedule.jobs_for(@technician)
    assert_empty schedule.jobs_for(@other)
  end

  test "leaves out jobs on other days" do
    create_job(technician: @other, customer: @customer, starts_at: Time.zone.local(2026, 6, 16, 9, 0))

    assert_equal [ @morning ], DaySchedule.new(@today).jobs
  end

  test "counts booked jobs without cancelled ones" do
    create_job(
      technician: @other, customer: @customer,
      starts_at: Time.zone.local(2026, 6, 15, 13, 0), status: "cancelled"
    )

    schedule = DaySchedule.new(@today)

    assert_equal 1, schedule.booked_count
    assert_equal 1, schedule.count_with_status("scheduled")
    assert_equal 1, schedule.count_with_status("cancelled")
    assert_equal 0, schedule.count_with_status("en_route", "in_progress")
  end

  # The default axis runs 7:00 to 19:00: twelve hours.
  test "places a job along the default working day" do
    schedule = DaySchedule.new(@today)

    assert_equal 12, schedule.hours.size
    assert_in_delta 16.67, schedule.offset_percent(@morning.scheduled_start), 0.01
    assert_in_delta 8.33, schedule.width_percent(@morning), 0.01
  end

  test "stretches the axis to fit an early job" do
    create_job(
      technician: @other, customer: @customer,
      starts_at: Time.zone.local(2026, 6, 15, 5, 0), length: 1.hour
    )

    schedule = DaySchedule.new(@today)

    assert_equal 14, schedule.hours.size
    assert_equal 5, schedule.hours.first.hour
  end

  test "stretches the axis to fit a late job" do
    create_job(
      technician: @other, customer: @customer,
      starts_at: Time.zone.local(2026, 6, 15, 19, 30), length: 1.hour
    )

    schedule = DaySchedule.new(@today)

    # 7:00 to 21:00, because the job ends at 20:30.
    assert_equal 14, schedule.hours.size
  end

  test "marks the current time on today's board only" do
    assert_in_delta 25.0, DaySchedule.new(@today).now_percent, 0.01
    assert_nil DaySchedule.new(@today + 1).now_percent
  end

  test "knows whether it is showing today" do
    assert DaySchedule.new(@today).today?
    assert_not DaySchedule.new(@today + 1).today?
  end
end
