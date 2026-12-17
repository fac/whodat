class LoginsController < ApplicationController
  ALLOWED_HOSTED_DOMAIN = "freeagent.com".freeze

  def new
  end

  def destroy
    reset_session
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
      # Absent when /login/create is visited directly rather than via the gem's callback.
      result = flash["google_sign_in"] || {}

      if id_token = result["id_token"]
        identity = GoogleSignIn::Identity.new(id_token)
        unless allowed_identity?(identity)
          logger.warn "Google sign-in refused (hd=#{identity.hosted_domain.inspect}, email_verified=#{identity.email_verified?})"
          return nil
        end

        find_or_create_user(identity)
      elsif error = result["error"]
        logger.error "Google authentication error: #{error}"
        nil
      end
    rescue GoogleSignIn::Identity::ValidationError => error
      logger.warn "Google sign-in token rejected: #{error.message}"
      nil
    end

    # The unique index on google_id settles two simultaneous first sign-ins.
    def find_or_create_user(identity)
      User.find_or_create_by!(google_id: identity.user_id) { |user| user.email = identity.email_address }
    rescue ActiveRecord::RecordNotUnique
      User.find_by!(google_id: identity.user_id)
    end

    # Trust the signed `hd` (hosted domain) claim, not the email suffix: only
    # accounts managed by our Google Workspace carry it, whereas a personal
    # Google account can be registered with any email address.
    def allowed_identity?(identity)
      identity.hosted_domain == ALLOWED_HOSTED_DOMAIN && identity.email_verified?
    end
end
