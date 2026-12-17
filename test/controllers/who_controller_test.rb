require "test_helper"

# Smoke tests: load each page people use and check it renders. Rendering the
# layout also resolves the stylesheet, images and importmap JavaScript, which
# raise in tests if missing, so a broken asset pipeline fails here too.
class WhoControllerTest < ActionDispatch::IntegrationTest
  setup do
    @person = people(:one)
    attach_photo(@person)
  end

  test "the login page renders with the Google button" do
    get new_login_path

    assert_response :success
    assert_select "form[action=?]", "/google_sign_in/authorization"
  end

  test "the game requires sign-in" do
    get root_path

    assert_redirected_to new_login_path
  end

  test "the home page shows the categories and counts" do
    sign_in_as users(:one)

    get root_path

    assert_response :success
    assert_select "a[href=?]", play_path, text: "Everyone"
    assert_select ".count-footer", /Everyone: 1/
  end

  test "a round shows a person's masked name, title, name and photo" do
    sign_in_as users(:one)
    get root_path # starts a game

    get play_path

    assert_response :success
    assert_select "#masked_name", "B*** G****"
    assert_select "#title", "Founder"
    assert_select "#full_name", "Bill Gates"
    assert_select "img[src=?]", avatar_path(@person)

    get avatar_path(@person)
    assert_response :success
  end

  test "the next round keeps working after everyone has been shown" do
    sign_in_as users(:one)
    get root_path

    2.times do
      get play_path
      assert_response :success
    end
  end

  test "an empty category goes back to the home page" do
    sign_in_as users(:one)
    get root_path

    get play_path(edinburgh: true) # the only person has no location

    assert_redirected_to root_path
  end
end
