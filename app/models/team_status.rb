# What each technician is doing right now: the job they are on, what is next,
# and how far through today's list they are.
class TeamStatus
  Entry = Struct.new(
    :technician, :current_job, :next_job, :booked_today, :completed_today,
    keyword_init: true
  )

  def initialize(schedule)
    @schedule = schedule
  end

  def entries
    @entries ||= @schedule.technicians.map do |technician|
      todays_jobs = @schedule.jobs_for(technician)

      Entry.new(
        technician: technician,
        current_job: underway_jobs.fetch(technician.id, []).first,
        next_job: todays_jobs.find(&:scheduled?),
        booked_today: todays_jobs.count { |job| !job.cancelled? },
        completed_today: todays_jobs.count(&:completed?)
      )
    end
  end

  private

  # Not limited to today: a job left running from yesterday is still what the
  # technician is "on" until somebody closes it.
  def underway_jobs
    @underway_jobs ||= Job.underway.includes(:customer).chronological.group_by(&:technician_id)
  end
end
