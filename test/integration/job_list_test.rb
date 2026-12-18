require "test_helper"

class JobListTest < ActionDispatch::IntegrationTest
  setup do
    # Monday at 10:00.
    travel_to Time.zone.local(2026, 6, 15, 10, 0)

    @office = create_user(:office)
    @alex = create_user(:technician, name: "Alex Morgan")
    @ben = create_user(:technician, name: "Ben Martin")
    patel = create_customer(name: "Priya Patel")
    smith = create_customer(name: "John Smith")

    create_job(technician: @alex, customer: patel, title: "Upcoming boiler service",
      starts_at: Time.zone.local(2026, 6, 16, 9, 0))
    create_job(technician: @ben, customer: smith, title: "Finished drain cleaning",
      starts_at: Time.zone.local(2026, 6, 12, 9, 0), status: "completed")
    create_job(technician: @ben, customer: smith, title: "Cancelled outlet repair",
      starts_at: Time.zone.local(2026, 6, 16, 13, 0), status: "cancelled")
    create_job(technician: @ben, customer: smith, title: "Forgotten thermostat fit",
      starts_at: Time.zone.local(2026, 6, 12, 13, 0))

    log_in @office
  end

  test "the list opens on unfinished jobs, oldest first" do
    get jobs_path

    assert_response :success
    assert_equal [ "Forgotten thermostat fit", "Upcoming boiler service" ], listed_titles
  end

  test "it can show completed, cancelled or overdue jobs" do
    get jobs_path(status: "completed")
    assert_equal [ "Finished drain cleaning" ], listed_titles

    get jobs_path(status: "cancelled")
    assert_equal [ "Cancelled outlet repair" ], listed_titles

    get jobs_path(status: "overdue")
    assert_equal [ "Forgotten thermostat fit" ], listed_titles
  end

  test "it can show every job, newest first" do
    get jobs_path(status: "all")

    assert_equal 4, listed_titles.size
    assert_equal "Cancelled outlet repair", listed_titles.first
  end

  test "it filters by technician" do
    get jobs_path(technician_id: @alex.id)

    assert_equal [ "Upcoming boiler service" ], listed_titles
  end

  test "it filters by day" do
    get jobs_path(status: "all", date: "2026-06-12")

    assert_equal [ "Forgotten thermostat fit", "Finished drain cleaning" ], listed_titles
  end

  test "it searches job titles and customer names" do
    get jobs_path(status: "all", q: "thermostat")
    assert_equal [ "Forgotten thermostat fit" ], listed_titles

    get jobs_path(status: "all", q: "patel")
    assert_equal [ "Upcoming boiler service" ], listed_titles
  end

  test "it says so when nothing matches" do
    get jobs_path(q: "no such job")

    assert_empty listed_titles
    assert_includes response.body, "No jobs match these filters."
  end

  test "an unknown status falls back to unfinished jobs" do
    get jobs_path(status: "teleported")

    assert_response :success
    assert_equal 2, listed_titles.size
  end

  test "malformed filter values are ignored rather than raising" do
    get jobs_path, params: { q: { a: "b" }, page: [ "1" ], technician_id: [ "x" ] }

    assert_response :success
  end

  test "long lists are split into pages" do
    customer = create_customer(name: "Bulk Customer")

    30.times do |index|
      create_job(technician: @alex, customer: customer, title: "Bulk job #{index}",
        starts_at: Time.zone.local(2026, 7, 1, 8, 0) + index.days)
    end

    get jobs_path(q: "Bulk job")
    assert_equal 25, listed_titles.size
    assert_select "nav.pagination a", /Next page/

    get jobs_path(q: "Bulk job", page: 2)
    assert_equal 5, listed_titles.size
    assert_select "nav.pagination a", /Previous page/
  end

  private

  def listed_titles
    css_select("turbo-frame#jobs_list tbody tr td:nth-child(2) a").map { |link| link.text.strip }
  end
end
