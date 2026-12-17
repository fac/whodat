require "test_helper"

class LoginsControllerTest < ActiveSupport::TestCase
  FakeIdentity = Struct.new(:user_id, :email_address, :hosted_domain, :email_verified, keyword_init: true) do
    def email_verified? = email_verified
  end

  test "signs in a verified account from the company Workspace" do
    identity = FakeIdentity.new(user_id: "g-staff", email_address: "staff@freeagent.com",
                                hosted_domain: "freeagent.com", email_verified: true)

    user = assert_difference -> { User.count }, 1 do
      authenticate_with(identity)
    end

    assert_equal "g-staff", user.google_id
  end

  test "refuses a personal Google account, even with a company email address" do
    identity = FakeIdentity.new(user_id: "g-personal", email_address: "staff@freeagent.com",
                                hosted_domain: nil, email_verified: true)

    assert_no_difference -> { User.count } do
      assert_nil authenticate_with(identity)
    end
  end

  test "refuses another Workspace domain" do
    identity = FakeIdentity.new(user_id: "g-other", email_address: "x@freeagent.com.evil.test",
                                hosted_domain: "freeagent.com.evil.test", email_verified: true)

    assert_nil authenticate_with(identity)
  end

  test "refuses an unverified email" do
    identity = FakeIdentity.new(user_id: "g-unverified", email_address: "staff@freeagent.com",
                                hosted_domain: "freeagent.com", email_verified: false)

    assert_nil authenticate_with(identity)
  end

  test "refuses a token that fails validation" do
    assert_nil authenticate_with(GoogleSignIn::Identity::ValidationError.new("Token expired"))
  end

  private
    # The google_sign_in gem hands the verified token to LoginsController#create
    # through the flash, which an integration test can't set, so call the
    # authentication step directly with a stand-in for the decoded token, or
    # the error decoding it raises.
    def authenticate_with(identity_or_error)
      controller = LoginsController.new
      controller.define_singleton_method(:flash) { { "google_sign_in" => { "id_token" => "token" } } }

      GoogleSignIn::Identity.define_singleton_method(:new) do |_token|
        identity_or_error.is_a?(Exception) ? raise(identity_or_error) : identity_or_error
      end
      controller.send(:authenticate_with_google)
    ensure
      GoogleSignIn::Identity.singleton_class.send(:remove_method, :new)
    end
end

class LoginsCallbackTest < ActionDispatch::IntegrationTest
  test "visiting the callback directly sends you back to the login page" do
    get create_login_path

    assert_redirected_to new_login_path
  end

  test "a company account signs in through the whole Google flow" do
    sign_in_as users(:one)

    get root_path

    assert_response :success
  end
end

class LogoutTest < ActionDispatch::IntegrationTest
  test "logging out resets the whole session" do
    sign_in_as users(:one)
    get root_path # stores a game seed in the session alongside the sign-in
    assert session[:random_seed]

    delete login_path

    assert_redirected_to root_path
    assert_nil session[:user_id]
    assert_nil session[:signed_in_at]
    assert_nil session[:random_seed]

    get root_path
    assert_redirected_to new_login_path
  end
end
