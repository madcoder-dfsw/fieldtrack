module Authorization
  extend ActiveSupport::Concern

  private

  def require_role!(*roles)
    deny_access unless roles.map(&:to_s).include?(Current.user&.role)
  end

  def deny_access
    render "errors/forbidden", status: :forbidden
  end
end
