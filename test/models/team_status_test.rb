require "test_helper"

class TeamStatusTest < ActiveSupport::TestCase
  setup do
    # Monday at 10:00.
    travel_to Time.zone.local(2026, 6, 15, 10, 0)

    @busy = create_user(:technician, name: "Alex")
    @waiting = create_user(:technician, name: "Ben")
    @idle = create_user(:technician, name: "Chris")
    customer = create_customer

    create_job(
      technician: @busy, customer: customer, title: "Done earlier",
      starts_at: Time.zone.local(2026, 6, 15, 8, 0), status: "completed"
    )
    @current = create_job(
      technician: @busy, customer: customer, title: "On it now",
      starts_at: Time.zone.local(2026, 6, 15, 9, 30), status: "in_progress"
    )
    @next = create_job(
      technician: @waiting, customer: customer, title: "This afternoon",
      starts_at: Time.zone.local(2026, 6, 15, 14, 0)
    )

    @entries = TeamStatus.new(DaySchedule.new(Date.new(2026, 6, 15))).entries.index_by(&:technician)
  end

  test "shows the job a technician is on and their progress today" do
    entry = @entries[@busy]

    assert_equal @current, entry.current_job
    assert_equal 2, entry.booked_today
    assert_equal 1, entry.completed_today
  end

  test "shows what is next for a technician who has not started" do
    entry = @entries[@waiting]

    assert_nil entry.current_job
    assert_equal @next, entry.next_job
  end

  test "shows nothing for a technician with no jobs" do
    entry = @entries[@idle]

    assert_nil entry.current_job
    assert_nil entry.next_job
    assert_equal 0, entry.booked_today
  end

  test "a job left running from an earlier day is still the current job" do
    left_open = create_job(
      technician: @idle, customer: create_customer, title: "Left open",
      starts_at: Time.zone.local(2026, 6, 12, 9, 0), status: "in_progress"
    )

    entries = TeamStatus.new(DaySchedule.new(Date.new(2026, 6, 15))).entries.index_by(&:technician)

    assert_equal left_open, entries[@idle].current_job
  end
end
