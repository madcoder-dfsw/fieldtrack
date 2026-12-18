require "test_helper"

class OwnerOverviewTest < ActionDispatch::IntegrationTest
  setup do
    # Monday at 10:00.
    travel_to Time.zone.local(2026, 6, 15, 10, 0)

    @owner = create_user(:owner)
    @technician = create_user(:technician, name: "Alex Morgan")
    @customer = create_customer(name: "Priya Patel")

    @running = create_job(
      technician: @technician, customer: @customer, title: "Boiler service",
      starts_at: Time.zone.local(2026, 6, 15, 9, 30), status: "in_progress"
    )

    # Booked for Friday and never started.
    @forgotten = create_job(
      technician: create_user(:technician, name: "Ben Martin"), customer: @customer, title: "Forgotten job",
      starts_at: Time.zone.local(2026, 6, 12, 9, 0)
    )

    log_in @owner
  end

  test "the owner sees what is happening right now" do
    get owner_dashboard_path

    assert_response :success
    assert_select "h1", "Business Overview"
    assert_select ".team__row", /Alex Morgan.*Boiler service/m
    assert_select ".attention", /Forgotten job/
    assert_select ".tile--alert .tile__value", "1"
  end

  test "the owner sees performance for the chosen period" do
    get owner_dashboard_path(period: "month")

    assert_response :success
    assert_select ".segmented__item--active", "This month"
    assert_select "turbo-frame#performance"
    assert_includes response.body, "Workload by technician"
  end

  test "an unknown period falls back to this week" do
    get owner_dashboard_path(period: "forever")

    assert_response :success
    assert_select ".segmented__item--active", "This week"
  end

  test "recent activity shows who did what" do
    @running.status_events.create!(user: @technician, from_status: "en_route", to_status: "in_progress")

    get owner_dashboard_path

    assert_select ".feed__item", /Alex Morgan started/
  end

  test "the owner can look at jobs, the schedule and customers" do
    [ jobs_path, job_path(@running), schedule_path, customers_path, customer_path(@customer) ].each do |path|
      get path

      assert_response :success, "expected #{path} to load"
    end
  end

  test "the owner is not offered any way to change a job" do
    get job_path(@running)

    assert_select "#actions", count: 0
    assert_select "a[href=?]", edit_job_path(@running), count: 0
    assert_not_includes response.body, "Customer tracking link"
  end

  test "the owner cannot book, edit or manage customers" do
    [ new_job_path, edit_job_path(@forgotten), new_customer_path, edit_customer_path(@customer), availability_jobs_path ].each do |path|
      get path

      assert_response :forbidden, "expected #{path} to be forbidden"
    end

    assert_no_difference "Job.count" do
      post jobs_path, params: { job: { title: "Nope" } }
    end

    assert_response :forbidden
  end
end
