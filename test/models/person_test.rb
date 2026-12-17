require "test_helper"

class PersonTest < ActiveSupport::TestCase
  setup { @person = people(:one) }

  test "destroy_with_avatar! deletes the person and their photo straight away" do
    @person.avatar.attach(io: File.open(Rails.root.join("public/icon.png")), filename: "icon.png")
    blob = @person.avatar.blob

    @person.destroy_with_avatar!

    assert_not Person.exists?(@person.id)
    assert_not ActiveStorage::Blob.exists?(blob.id)
    assert_not blob.service.exist?(blob.key), "the photo file should be gone from storage"
  end

  test "destroy_with_avatar! works for someone without a photo" do
    @person.destroy_with_avatar!

    assert_not Person.exists?(@person.id)
  end
end
