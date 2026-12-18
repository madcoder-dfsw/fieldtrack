module Authorization
  extend ActiveSupport::Concern

  private

  def require_role!(*roles)
    unless roles.map(&:to_s).include?(Current.user&.role)
      head :forbidden
    end
  end
end
