# Moves a job through its workflow: a technician working their own job
# forward, or the office cancelling a job or updating it on someone's behalf.
class Jobs::StatusesController < ApplicationController
  NOTICES = {
    "en_route" => "Marked as en route.",
    "in_progress" => "Job started.",
    "completed" => "Job completed.",
    "cancelled" => "Job cancelled."
  }.freeze

  before_action -> { require_role!(:office, :technician) }
  before_action :set_job

  def update
    new_status = params[:status].to_s

    # What this role may ever set, whatever state the job is in.
    return deny_access unless settable_statuses.include?(new_status)

    moved = @job.transition_to(
      new_status,
      by: Current.user,
      note: params[:note],
      completion_notes: params[:completion_notes]
    )

    if moved
      redirect_back_or_to job_path(@job), notice: NOTICES.fetch(new_status), status: :see_other
    else
      # Usually a stale page: someone else already moved the job on.
      redirect_back_or_to job_path(@job), alert: @job.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private

  # A technician can only reach their own jobs; anyone else's is not found.
  def set_job
    jobs = Current.user.technician? ? Current.user.assigned_jobs : Job.all

    @job = jobs.find(params[:job_id])
  end

  def settable_statuses
    Current.user.technician? ? Job::FIELD_STATUSES : NOTICES.keys
  end
end
