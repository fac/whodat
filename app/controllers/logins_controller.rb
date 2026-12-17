class LoginsController < ApplicationController
  ALLOWED_HOSTED_DOMAIN = "freeagent.com".freeze

  def new
  end

  def destroy
    session[:user_id] = nil
    redirect_to root_path
  end

  def create
    if user = authenticate_with_google
      Current.user = user
      sign_in(user)
      redirect_to root_path
    else
      redirect_to new_login_path, alert: 'authentication_failed'
    end
  end

  private
    def authenticate_with_google
      if id_token = flash["google_sign_in"]["id_token"]
        identity = GoogleSignIn::Identity.new(id_token)
        unless allowed_identity?(identity)
          logger.warn "Google sign-in refused (hd=#{identity.hosted_domain.inspect}, email_verified=#{identity.email_verified?})"
          return nil
        end

        unless user = User.find_by(google_id: identity.user_id)
          user = User.create(google_id: identity.user_id, email: identity.email_address)
        end
        user
      elsif error = flash["google_sign_in"]["error"]
        logger.error "Google authentication error: #{error}"
        nil
      end
    end

    # Trust the signed `hd` (hosted domain) claim, not the email suffix: only
    # accounts managed by our Google Workspace carry it, whereas a personal
    # Google account can be registered with any email address.
    def allowed_identity?(identity)
      identity.hosted_domain == ALLOWED_HOSTED_DOMAIN && identity.email_verified?
    end
end
