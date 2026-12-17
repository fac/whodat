module Authentication
  extend ActiveSupport::Concern

  SESSION_LIFETIME = 7.days

  included do
    before_action :authenticate
    helper_method :logged_in?
  end

  private

  def logged_in?
    Current.user.present?
  end

  def authenticate
    return unless session[:user_id]

    if session_expired?
      reset_session
    elsif authenticated_user = User.find_by(id: session[:user_id])
      Current.user = authenticated_user
    end
  end

  # Sessions live in a signed cookie, so logging out can't revoke a copy of it;
  # this cap bounds how long a copied or leaver's cookie keeps working. A session
  # without a sign-in time predates the cap and counts as expired.
  def session_expired?
    signed_in_at = session[:signed_in_at]
    signed_in_at.nil? || Time.at(signed_in_at) < SESSION_LIFETIME.ago
  end

  def sign_in(user)
    reset_session # also prevents session fixation
    session[:user_id] = user.id
    session[:signed_in_at] = Time.current.to_i
  end
end
