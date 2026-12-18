# The owner's numbers for a period: how many jobs were booked, how many were
# completed or cancelled, and how the work was spread across technicians.
#
# A job belongs to the period its scheduled start falls in. Everything is
# worked out from one query, so the figures on the page always agree with
# each other. At this company's size (eight technicians) that is a few
# hundred rows per month.
class BusinessReport
  PERIODS = {
    "today" => "Today",
    "week" => "This week",
    "month" => "This month",
    "last_30_days" => "Last 30 days"
  }.freeze

  DEFAULT_PERIOD = "week"

  Row = Struct.new(:technician_id, :status, :starts_at, :ends_at)
  Workload = Struct.new(:technician, :jobs, :completed, :hours, keyword_init: true)
  Day = Struct.new(:date, :jobs, :completed, keyword_init: true)

  attr_reader :period

  def initialize(period: nil, now: Time.current)
    @period = PERIODS.key?(period) ? period : DEFAULT_PERIOD
    @now = now
  end

  def period_label
    PERIODS.fetch(period)
  end

  def range
    case period
    when "today" then @now.all_day
    when "month" then @now.all_month
    when "last_30_days" then (@now - 29.days).beginning_of_day..@now.end_of_day
    else @now.all_week
    end
  end

  def total_jobs
    rows.size
  end

  def cancelled_jobs
    rows.count { |row| row.status == "cancelled" }
  end

  # Cancelled jobs are left out of everything below: they were not work.
  def booked_jobs
    booked_rows.size
  end

  def completed_jobs
    booked_rows.count { |row| row.status == "completed" }
  end

  def open_jobs
    booked_jobs - completed_jobs
  end

  # Completed jobs as a percentage of non-cancelled jobs in the period.
  # nil when nothing was booked, so the page can say so instead of showing 0%.
  def completion_rate
    return nil if booked_jobs.zero?

    (completed_jobs * 100.0 / booked_jobs).round
  end

  def scheduled_hours
    hours_for(booked_rows)
  end

  # One entry per technician, busiest first.
  def workload
    @workload ||= begin
      by_technician = booked_rows.group_by(&:technician_id)

      entries = User.technician.order(:name).map do |technician|
        technician_rows = by_technician.fetch(technician.id, [])

        Workload.new(
          technician: technician,
          jobs: technician_rows.size,
          completed: technician_rows.count { |row| row.status == "completed" },
          hours: hours_for(technician_rows)
        )
      end

      entries.sort_by { |entry| [ -entry.jobs, entry.technician.name ] }
    end
  end

  def busiest_workload
    workload.map(&:jobs).max.to_i
  end

  # One entry per calendar day in the period, including days with no jobs.
  def days
    @days ||= begin
      by_date = booked_rows.group_by { |row| row.starts_at.to_date }

      (range.begin.to_date..range.end.to_date).map do |date|
        day_rows = by_date.fetch(date, [])

        Day.new(
          date: date,
          jobs: day_rows.size,
          completed: day_rows.count { |row| row.status == "completed" }
        )
      end
    end
  end

  def busiest_day
    days.map(&:jobs).max.to_i
  end

  private

  def rows
    @rows ||= Job.where(scheduled_start: range)
      .pluck(:technician_id, :status, :scheduled_start, :scheduled_end)
      .map do |technician_id, status, starts_at, ends_at|
        Row.new(technician_id, status, starts_at.in_time_zone, ends_at.in_time_zone)
      end
  end

  def booked_rows
    @booked_rows ||= rows.reject { |row| row.status == "cancelled" }
  end

  def hours_for(selected_rows)
    seconds = selected_rows.sum { |row| row.ends_at - row.starts_at }

    (seconds / 3600.0).round(1)
  end
end
