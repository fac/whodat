require "test_helper"

class AvatarsControllerTest < ActionDispatch::IntegrationTest
  setup { @person = people(:one) }

  test "photos require sign-in" do
    get avatar_path(@person)

    assert_redirected_to new_login_path
  end

  test "a signed-in user gets the photo, cached privately" do
    attach_photo(@person)
    sign_in_as users(:one)

    get avatar_path(@person)

    assert_response :success
    assert_equal "image/png", response.media_type
    assert_includes response.headers["Cache-Control"], "private"
    assert_includes response.headers["Cache-Control"], "max-age=3600"
  end

  test "a removed person's photo is not found" do
    attach_photo(@person)
    @person.discard!
    sign_in_as users(:one)

    get avatar_path(@person)

    assert_response :not_found
  end

  test "a person without a photo is not found" do
    sign_in_as users(:one)

    get avatar_path(@person)

    assert_response :not_found
  end

  private
    def attach_photo(person)
      person.avatar.attach(io: File.open(Rails.root.join("public/icon.png")), filename: "icon.png")
    end
end
