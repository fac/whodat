require "test_helper"

class AuthenticationTest < ActiveSupport::TestCase
  setup { @session = ActionController::TestSession.new }

  test "a session lasts seven days from sign-in" do
    controller.send(:sign_in, users(:one))

    travel 6.days do
      controller.send(:authenticate)
      assert_equal users(:one), Current.user
    end

    Current.reset

    travel 8.days do
      controller.send(:authenticate)
      assert_nil Current.user
      assert_nil @session[:user_id]
    end
  end

  test "a session without a sign-in time counts as expired" do
    @session[:user_id] = users(:one).id

    controller.send(:authenticate)

    assert_nil Current.user
  end

  private
    # A fresh controller and request each time, sharing one session, as
    # successive requests from the same browser would.
    def controller
      request = ActionDispatch::TestRequest.create
      request.session = @session
      ApplicationController.new.tap { |controller| controller.request = request }
    end
end
