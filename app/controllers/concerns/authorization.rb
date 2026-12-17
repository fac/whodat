module Authorization
  extend ActiveSupport::Concern

  included do
    before_action :require_login
  end

  private

  def require_login
    return if Current.user

    flash[:error] = "You must log in to see this page"
    redirect_to(new_login_path)
  end
end
