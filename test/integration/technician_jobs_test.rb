require "test_helper"

class TechnicianJobsTest < ActionDispatch::IntegrationTest
  setup do
    # Monday at 8:00.
    travel_to Time.zone.local(2026, 6, 15, 8, 0)

    @technician = create_user(:technician)
    @other_technician = create_user(:technician)
    @customer = create_customer(name: "Priya Patel", notes: "Gate code 4411")

    @mine = create_job(
      technician: @technician, customer: @customer, title: "Boiler service",
      starts_at: Time.zone.local(2026, 6, 15, 9, 0)
    )
    @theirs = create_job(
      technician: @other_technician, customer: @customer, title: "Leak repair",
      starts_at: Time.zone.local(2026, 6, 15, 9, 0)
    )

    log_in @technician
  end

  test "a technician sees their own jobs and nobody else's" do
    get technician_dashboard_path

    assert_response :success
    assert_select ".job-card", /Boiler service/
    assert_not_includes response.body, "Leak repair"
  end

  test "the next job is highlighted with its first step" do
    get technician_dashboard_path

    assert_select ".job-card--focus", /Boiler service/
    assert_select ".job-card--focus form[action=?]", job_status_path(@mine)
    assert_select ".job-card--focus input[name=status][value=en_route]"
  end

  test "upcoming jobs are listed and unrelated days are not" do
    create_job(
      technician: @technician, customer: @customer, title: "Thermostat fit",
      starts_at: Time.zone.local(2026, 6, 18, 13, 0)
    )
    create_job(
      technician: @technician, customer: @customer, title: "Far future job",
      starts_at: Time.zone.local(2026, 8, 1, 13, 0)
    )

    get technician_dashboard_path

    assert_includes response.body, "Thermostat fit"
    assert_not_includes response.body, "Far future job"
  end

  test "an unfinished job from an earlier day stays on the list" do
    create_job(
      technician: @technician, customer: @customer, title: "Friday leftover",
      starts_at: Time.zone.local(2026, 6, 12, 9, 0), status: "in_progress"
    )

    get technician_dashboard_path

    assert_includes response.body, "Still open from earlier"
    assert_select ".job-card--focus", /Friday leftover/
  end

  test "a technician can open their own job with what they need on site" do
    get job_path(@mine)

    assert_response :success
    assert_select "h1", "Boiler service"
    assert_includes response.body, "Priya Patel"
    assert_includes response.body, "Gate code 4411"
    assert_select "#actions input[name=status][value=en_route]"
  end

  test "a technician is not offered office actions" do
    get job_path(@mine)

    assert_select "input[name=status][value=cancelled]", count: 0
    assert_select "a[href=?]", edit_job_path(@mine), count: 0
    assert_not_includes response.body, "Customer tracking link"
  end

  test "a technician cannot open another technician's job" do
    get job_path(@theirs)

    assert_response :not_found
  end

  test "a technician cannot reach office or owner pages" do
    [ jobs_path, schedule_path, customers_path, new_job_path, edit_job_path(@mine), availability_jobs_path ].each do |path|
      get path

      assert_response :forbidden, "expected #{path} to be forbidden"
    end
  end
end
