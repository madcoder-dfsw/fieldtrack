class DashboardController < ApplicationController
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
  end

  def technician
  end

  def owner
  end
end
