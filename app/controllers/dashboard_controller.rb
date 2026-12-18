class DashboardController < ApplicationController
  UPCOMING_DAYS = 14

  before_action -> { require_role!(:office) }, only: :office
  before_action -> { require_role!(:technician) }, only: :technician
  before_action -> { require_role!(:owner) }, only: :owner

  def show
    case Current.user.role
    when "office"
      redirect_to office_dashboard_path
    when "technician"
      redirect_to technician_dashboard_path
    when "owner"
      redirect_to owner_dashboard_path
    end
  end

  def office
    @schedule = DaySchedule.new(Time.zone.today)
    @attention_jobs = jobs_needing_attention
  end

  def technician
    today = Time.current.beginning_of_day
    jobs = Current.user.assigned_jobs.includes(:customer)

    # Unfinished jobs from earlier days stay at the top until they are closed.
    @carried_over_jobs = jobs.unfinished.where("jobs.scheduled_start < ?", today).chronological
    @today_jobs = jobs.on_day(Time.zone.today).chronological
    @upcoming_jobs = jobs.scheduled
      .where(scheduled_start: today.tomorrow..(today + UPCOMING_DAYS.days).end_of_day)
      .chronological

    unfinished = (@carried_over_jobs + @today_jobs).reject(&:finished?)
    @focus_job = unfinished.find { |job| job.en_route? || job.in_progress? } || unfinished.first
  end

  def owner
    @schedule = DaySchedule.new(Time.zone.today)
    @team = TeamStatus.new(@schedule)
    @attention_jobs = jobs_needing_attention
    @report = BusinessReport.new(period: params[:period].to_s)
    @recent_events = JobStatusEvent.recent.includes(:user, job: :customer).limit(10)
  end

  private

  def jobs_needing_attention
    Job.needing_attention.includes(:customer, :technician).chronological.to_a
  end
end
