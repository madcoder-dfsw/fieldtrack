# The public page a customer opens from a link the office sends them.
#
# It inherits from ActionController::Base rather than ApplicationController on
# purpose: there is no sign-in, and customers on older phones should not be
# turned away by the modern-browser check that staff pages use. The signed,
# expiring token in the URL is the only way in.
class TrackingController < ActionController::Base
  layout "public"

  rate_limit to: 60, within: 1.minute, only: :show

  before_action :keep_link_private

  def show
    @job = Job.find_by_tracking_token(params[:token])

    render :unavailable, status: :not_found unless @job
  end

  private

  # The URL is a bearer credential, so keep it out of caches and Referer headers.
  def keep_link_private
    response.headers["Cache-Control"] = "no-store"
    response.headers["Referrer-Policy"] = "no-referrer"
    response.headers["X-Robots-Tag"] = "noindex, nofollow"
  end
end
