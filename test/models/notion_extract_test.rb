require "test_helper"

class NotionExtractTest < ActiveSupport::TestCase
  CREATED = "2026-03-02T10:00:00.000Z"

  test "joined_on is the Joined date when it's filled in" do
    card = card_with("Joined" => { "type" => "date", "date" => { "start" => "2026-06-01", "end" => nil } })

    assert_equal "2026-06-01", card.joined_on
  end

  test "joined_on falls back to when the card was created if Joined is empty" do
    card = card_with("Joined" => { "type" => "date", "date" => nil })

    assert_equal CREATED, card.joined_on
  end

  test "joined_on falls back to when the card was created if there's no Joined property" do
    assert_equal CREATED, card_with({}).joined_on
  end

  test "someone recently added to Notion without a Joined date counts as a newbie" do
    person = people(:one)
    person.avatar.attach(io: File.open(Rails.root.join("public/icon.png")), filename: "icon.png")

    travel_to Time.zone.parse(CREATED) + 1.month do
      person.update!(joined_date: card_with({}).joined_on)

      assert_includes Person.newbies, person
    end
  end

  private
    def card_with(properties)
      NotionExtract.from(Notion::Messages::Message.new(
        "id" => "card-1", "created_time" => CREATED,
        "last_edited_time" => CREATED, "properties" => properties
      ))
    end
end
