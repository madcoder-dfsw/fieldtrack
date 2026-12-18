# One day's jobs laid out per technician, with the arithmetic the timeline
# needs to place each job along a time axis.
class DaySchedule
  DEFAULT_FIRST_HOUR = 7
  DEFAULT_LAST_HOUR = 19

  attr_reader :date

  def initialize(date)
    @date = date
  end

  def today?
    date == Time.zone.today
  end

  def jobs
    @jobs ||= Job.on_day(date).includes(:customer, :technician).chronological.to_a
  end

  def technicians
    @technicians ||= User.technician.order(:name).to_a
  end

  def jobs_for(technician)
    jobs_by_technician.fetch(technician.id, [])
  end

  def booked_count
    jobs.count { |job| !job.cancelled? }
  end

  def count_with_status(*statuses)
    jobs.count { |job| statuses.include?(job.status) }
  end

  # The hour marks along the top of the timeline.
  def hours
    (first_hour...last_hour).map { |hour| day_start.change(hour: hour) }
  end

  # How far along the axis a moment sits, as a percentage from the left edge.
  def offset_percent(time)
    elapsed = time - axis_start
    total = axis_end - axis_start

    (elapsed / total * 100).clamp(0, 100).round(2)
  end

  def width_percent(job)
    (offset_percent(job.scheduled_end) - offset_percent(job.scheduled_start)).round(2)
  end

  # Where to draw the "now" line, or nil when it is not on this day's axis.
  def now_percent
    now = Time.current

    offset_percent(now) if today? && now.between?(axis_start, axis_end)
  end

  private

  def jobs_by_technician
    @jobs_by_technician ||= jobs.group_by(&:technician_id)
  end

  def day_start
    @day_start ||= date.in_time_zone
  end

  # The axis covers normal working hours and stretches to fit any job booked
  # earlier or later than that.
  def first_hour
    [ DEFAULT_FIRST_HOUR, *jobs.map { |job| job.scheduled_start.hour } ].min
  end

  def last_hour
    [ DEFAULT_LAST_HOUR, *jobs.map { |job| end_hour(job) } ].max
  end

  def end_hour(job)
    finish = job.scheduled_end

    return 24 if finish.to_date > date

    finish.min.zero? && finish.sec.zero? ? finish.hour : finish.hour + 1
  end

  def axis_start
    day_start.change(hour: first_hour)
  end

  def axis_end
    last_hour == 24 ? day_start.tomorrow : day_start.change(hour: last_hour)
  end
end
