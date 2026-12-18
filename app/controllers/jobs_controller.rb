class JobsController < ApplicationController
  before_action -> { require_role!(:office) }
  before_action :set_job, only: %i[show edit update]
  before_action :require_scheduled_job, only: %i[edit update]
  before_action :load_form_options, only: %i[new create edit update]

  def index
    @jobs = Job.includes(:customer, :technician).chronological
  end

  def show
  end

  def new
    @job = Job.new(
      customer_id: params[:customer_id],
      scheduled_start: Time.current.beginning_of_hour + 1.hour,
      scheduled_end: Time.current.beginning_of_hour + 2.hours
    )
  end

  def create
    @job = Job.new(job_params)

    if @job.save
      redirect_to @job, notice: "Job booked successfully.",
        status: :see_other
    else
      render :new, status: 422
    end
  end

  def edit
  end

  def update
    if @job.update(job_params)
      redirect_to @job, notice: "Job updated successfully.",
        status: :see_other
    else
      render :edit, status: 422
    end
  end

  private

  def set_job
    @job = Job.find(params[:id])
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
