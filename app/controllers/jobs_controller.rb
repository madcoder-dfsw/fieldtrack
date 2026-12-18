class JobsController < ApplicationController
  PER_PAGE = 25

  before_action -> { require_role!(:office, :owner) }, only: :index
  before_action -> { require_role!(:office) }, only: %i[new create edit update availability]
  before_action :set_job, only: %i[show edit update]
  before_action :require_scheduled_job, only: %i[edit update]
  before_action :load_form_options, only: %i[new create edit update]

  def index
    @technicians = User.technician.order(:name)
    @filters = params.permit(:q, :status, :technician_id, :date).to_h
    @page = [ params[:page].to_s.to_i, 1 ].max

    # One extra row tells us whether there is a next page without a COUNT.
    jobs = filtered_jobs
      .includes(:customer, :technician)
      .offset((@page - 1) * PER_PAGE)
      .limit(PER_PAGE + 1)
      .to_a

    @jobs = jobs.first(PER_PAGE)
    @next_page = jobs.size > PER_PAGE
  end

  # Office and owner can open any job. A technician can only open their own;
  # anyone else's is reported as not found.
  def show
    @events = @job.status_events.includes(:user)
  end

  def new
    start = default_start

    @job = Job.new(
      customer_id: params[:customer_id],
      technician_id: params[:technician_id],
      scheduled_start: start,
      scheduled_end: start + 1.hour
    )
  end

  def create
    @job = Job.new(job_params)

    if @job.save_booking(by: Current.user)
      redirect_to @job, notice: "Job booked successfully.",
        status: :see_other
    else
      render :new, status: 422
    end
  end

  def edit
  end

  def update
    @job.assign_attributes(job_params)

    if @job.save_booking(by: Current.user)
      redirect_to @job, notice: "Job updated successfully.",
        status: :see_other
    else
      render :edit, status: 422
    end
  end

  # Renders the technician picker for a time window, showing who is free.
  # The booking form reloads this as the office changes the appointment time.
  def availability
    job = Job.new(
      technician_id: params[:technician_id],
      scheduled_start: parse_time(params[:scheduled_start]),
      scheduled_end: parse_time(params[:scheduled_end])
    )

    render partial: "jobs/technician_picker", locals: {
      job: job,
      technicians: User.technician.order(:name),
      excluded_job_id: params[:job_id].to_s.presence
    }
  end

  private

  def set_job
    @job = visible_jobs.find(params[:id])
  end

  def visible_jobs
    Current.user.technician? ? Current.user.assigned_jobs : Job.all
  end

  def require_scheduled_job
    return if @job.scheduled?

    redirect_to @job,
      alert: "Only scheduled jobs can be edited.",
      status: :see_other
  end

  def load_form_options
    @customers = Customer.order(:name)
    @technicians = User.technician.order(:name)
  end

  def filtered_jobs
    technician_id = params[:technician_id].to_s

    jobs = Job.search(params[:q].to_s)
    jobs = jobs.where(technician_id: technician_id) if technician_id.present?
    jobs = jobs.on_day(filter_date) if filter_date

    case params[:status]
    when "all"
      jobs.order(scheduled_start: :desc)
    when "overdue"
      jobs.overdue.chronological
    when "completed", "cancelled"
      jobs.where(status: params[:status]).order(scheduled_start: :desc)
    when "scheduled", "en_route", "in_progress"
      jobs.where(status: params[:status]).chronological
    else
      # The default view is the to-do list: everything not finished, oldest first.
      jobs.unfinished.chronological
    end
  end

  def filter_date
    parse_date(params[:date])
  end

  # A date chosen on the schedule board opens the form on that day at 9:00.
  # Otherwise the form starts at the next full hour.
  def default_start
    date = parse_date(params[:date])

    if date && date > Time.zone.today
      date.in_time_zone.change(hour: 9)
    else
      Time.current.beginning_of_hour + 1.hour
    end
  end

  def parse_date(value)
    Date.iso8601(value.to_s)
  rescue ArgumentError
    nil
  end

  def parse_time(value)
    Time.zone.parse(value.to_s)
  rescue ArgumentError
    nil
  end

  def job_params
    params.require(:job).permit(
      :customer_id,
      :technician_id,
      :title,
      :description,
      :scheduled_start,
      :scheduled_end
    )
  end
end
