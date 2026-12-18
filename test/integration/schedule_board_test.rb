require "test_helper"

class ScheduleBoardTest < ActionDispatch::IntegrationTest
  setup do
    # Monday at 10:00.
    travel_to Time.zone.local(2026, 6, 15, 10, 0)

    @office = create_user(:office)
    @technician = create_user(:technician, name: "Alex Morgan")
    @customer = create_customer(name: "Priya Patel")

    @today_job = create_job(
      technician: @technician, customer: @customer, title: "Boiler service",
      starts_at: Time.zone.local(2026, 6, 15, 13, 0)
    )
    @tomorrow_job = create_job(
      technician: @technician, customer: @customer, title: "Leak repair",
      starts_at: Time.zone.local(2026, 6, 16, 9, 0)
    )

    log_in @office
  end

  test "the schedule shows today's jobs on the board" do
    get schedule_path

    assert_response :success
    assert_select "a.board__job[href=?]", job_path(@today_job)
    assert_select "a.board__job", /Boiler service/
    assert_not_includes response.body, "Leak repair"
  end

  test "the schedule can show another day" do
    get schedule_path(date: "2026-06-16")

    assert_select "a.board__job", /Leak repair/
    assert_not_includes response.body, "Boiler service"
  end

  test "every technician has a row, with a shortcut to book them" do
    get schedule_path(date: "2026-06-16")

    assert_select ".board__name", "Alex Morgan"
    assert_select "a.board__book[href=?]", new_job_path(technician_id: @technician.id, date: "2026-06-16")
  end

  test "cancelled jobs are left off the board" do
    @today_job.update!(status: "cancelled")

    get schedule_path

    assert_select "a.board__job", count: 0
  end

  test "an invalid date falls back to today" do
    get schedule_path(date: "not-a-date")

    assert_response :success
    assert_select "a.board__job", /Boiler service/
  end

  test "the office dashboard shows today's numbers and board" do
    get office_dashboard_path

    assert_response :success
    assert_select "h1", "Dispatch Center"
    assert_select "a.board__job", /Boiler service/
    assert_select ".tile--alert", count: 0
  end

  test "the office dashboard flags jobs that are behind" do
    create_job(
      technician: @technician, customer: @customer, title: "Should have started",
      starts_at: Time.zone.local(2026, 6, 15, 9, 0)
    )

    get office_dashboard_path

    assert_select ".attention", /Should have started/
    assert_select ".tile--alert .tile__value", "1"
  end

  test "pages that show jobs subscribe to live updates" do
    [ office_dashboard_path, schedule_path, jobs_path, job_path(@today_job) ].each do |path|
      get path

      assert_select "turbo-cable-stream-source", { count: 1 }, "expected #{path} to subscribe"
    end
  end
end
