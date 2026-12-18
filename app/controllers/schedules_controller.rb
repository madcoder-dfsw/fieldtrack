# The day board: every technician's jobs for one day on a shared timeline.
class SchedulesController < ApplicationController
  before_action -> { require_role!(:office, :owner) }

  def show
    @schedule = DaySchedule.new(selected_date)
  end

  private

  def selected_date
    Date.iso8601(params[:date].to_s)
  rescue ArgumentError
    Time.zone.today
  end
end
