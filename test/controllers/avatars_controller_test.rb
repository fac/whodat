require "test_helper"

class AvatarsControllerTest < ActionDispatch::IntegrationTest
  test "photos require sign-in" do
    get avatar_path(people(:one))

    assert_redirected_to new_login_path
  end
end
