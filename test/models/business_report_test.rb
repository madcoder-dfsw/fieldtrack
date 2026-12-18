require "test_helper"

class BusinessReportTest < ActiveSupport::TestCase
  setup do
    # Wednesday at noon. The week runs Monday 15th to Sunday 21st.
    travel_to Time.zone.local(2026, 6, 17, 12, 0)

    @alex = create_user(:technician, name: "Alex")
    @ben = create_user(:technician, name: "Ben")
    customer = create_customer

    monday = Time.zone.local(2026, 6, 15, 9, 0)

    create_job(technician: @alex, customer: customer, starts_at: monday, length: 1.hour, status: "completed")
    create_job(technician: @alex, customer: customer, starts_at: monday + 1.day, length: 2.hours, status: "completed")
    create_job(technician: @ben, customer: customer, starts_at: monday + 2.days + 6.hours, length: 1.hour)
    create_job(technician: @ben, customer: customer, starts_at: monday + 3.days, length: 1.hour, status: "cancelled")

    # The week before: outside "this week", inside "last 30 days".
    create_job(technician: @ben, customer: customer, starts_at: monday - 7.days, length: 1.hour, status: "completed")

    @report = BusinessReport.new(period: "week")
  end

  test "counts the jobs scheduled in the period" do
    assert_equal 4, @report.total_jobs
    assert_equal 1, @report.cancelled_jobs
    assert_equal 3, @report.booked_jobs
    assert_equal 2, @report.completed_jobs
    assert_equal 1, @report.open_jobs
  end

  test "completion rate is completed jobs over non-cancelled jobs" do
    assert_equal 67, @report.completion_rate
  end

  test "completion rate is empty when nothing was booked" do
    Job.delete_all

    assert_nil BusinessReport.new(period: "week").completion_rate
  end

  test "scheduled hours leave out cancelled jobs" do
    assert_equal 4.0, @report.scheduled_hours
  end

  test "workload shows each technician's jobs and hours, busiest first" do
    workload = @report.workload
    alex = workload.find { |entry| entry.technician == @alex }
    ben = workload.find { |entry| entry.technician == @ben }

    assert_equal @alex, workload.first.technician

    assert_equal 2, alex.jobs
    assert_equal 2, alex.completed
    assert_equal 3.0, alex.hours

    assert_equal 1, ben.jobs
    assert_equal 0, ben.completed
    assert_equal 1.0, ben.hours

    assert_equal 2, @report.busiest_workload
  end

  test "days cover the whole period, including days with no jobs" do
    days = @report.days

    assert_equal 7, days.size
    assert_equal Date.new(2026, 6, 15), days.first.date
    assert_equal [ 1, 1, 1, 0, 0, 0, 0 ], days.map(&:jobs)
    assert_equal [ 1, 1, 0, 0, 0, 0, 0 ], days.map(&:completed)
    assert_equal 1, @report.busiest_day
  end

  test "today only counts today's jobs" do
    report = BusinessReport.new(period: "today")

    assert_equal 1, report.booked_jobs
    assert_equal 0, report.completed_jobs
    assert_equal 1, report.days.size
  end

  test "last 30 days reaches back past this week" do
    report = BusinessReport.new(period: "last_30_days")

    # The two Monday and Tuesday jobs plus last week's, all completed.
    # Wednesday afternoon's job is today, so it counts; Thursday's does not.
    assert_equal 3, report.completed_jobs
    assert_equal 4, report.booked_jobs
    assert_equal 30, report.days.size
  end

  test "an unknown period falls back to this week" do
    report = BusinessReport.new(period: "forever")

    assert_equal "week", report.period
    assert_equal "This week", report.period_label
  end
end
