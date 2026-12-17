ENV['RAILS_ENV'] ||= 'test'
require_relative "../config/environment"
require "rails/test_help"

class ActiveSupport::TestCase
  # Run tests in parallel with specified workers
  parallelize(workers: :number_of_processors)

  # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
  fixtures :all

  # Add more helper methods to be used by all tests here...
end

class ActionDispatch::IntegrationTest
  GoogleIdentityStub = Struct.new(:user_id, :email_address, :hosted_domain, :email_verified, keyword_init: true) do
    def email_verified? = email_verified
  end

  # Signs in through the real flow: the google_sign_in gem's authorization and
  # callback steps, then LoginsController#create. Only the two calls that would
  # reach Google are stubbed: exchanging the code for a token, and decoding it.
  def sign_in_as(user)
    identity = GoogleIdentityStub.new(user_id: user.google_id, email_address: user.email,
                                      hosted_domain: "freeagent.com", email_verified: true)

    with_google_returning(identity) do
      post "/google_sign_in/authorization", params: { proceed_to: create_login_url }
      state = Rack::Utils.parse_query(URI(response.location).query).fetch("state")

      get "/google_sign_in/callback", params: { code: "test-code", state: state }
      follow_redirect! # to LoginsController#create
    end

    assert_redirected_to root_path, "sign-in failed"
  end

  # People only appear in the game once they have a photo.
  def attach_photo(person)
    person.avatar.attach(io: File.open(Rails.root.join("public/icon.png")), filename: "icon.png")
  end

  private
    def with_google_returning(identity)
      callbacks = GoogleSignIn::CallbacksController
      original_id_token = callbacks.instance_method(:id_token)
      original_client_id = GoogleSignIn.client_id

      GoogleSignIn.client_id = "test-client-id" if original_client_id.blank?
      callbacks.define_method(:id_token) { "test-id-token" }
      callbacks.send(:private, :id_token)
      GoogleSignIn::Identity.define_singleton_method(:new) { |_token| identity }

      yield
    ensure
      callbacks.define_method(:id_token, original_id_token)
      callbacks.send(:private, :id_token)
      GoogleSignIn.client_id = original_client_id
      GoogleSignIn::Identity.singleton_class.send(:remove_method, :new)
    end
end
