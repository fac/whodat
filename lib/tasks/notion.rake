namespace :notion do
  desc "Deletes people, and their photos, whose Notion card has been deleted or archived"
  task clean: :environment do
    Rails.logger = Logger.new(STDOUT)
    Rails.logger.info "Cleaning database"

    client = Notion::Client.new
    database_id = ENV['NOTION_DATABASE_ID']

    notion_cards = {}
    results = client.database_query(database_id: database_id, sorts: [{ property: "Name", direction: "ascending" }]) do |page|
      page.results.each do |result|
        card = NotionExtract.from(result)
        notion_cards[card.notion_id] = card
      end
    end

    Person.find_each do |person|
      Rails.logger.info "Checking #{person.name}"

      card = notion_cards[person.notion_card_id]
      if card.nil?
        Rails.logger.info "Card not found. Deleting #{person.name}"
        person.destroy_with_avatar!
      elsif card.archived?
        # This branch is probably exluded by the query above.
        Rails.logger.info "Card archived. Deleting #{person.name}"
        person.destroy_with_avatar!
      end
    end
  end

  # This is the point that we start considering Notion updates as new changes
  # so as not to lose the old created_at dates from Trello
  desc "Loads (and updates) people from the Notion board"
  task load_people: :environment do
    Rails.logger = Logger.new(STDOUT)
    Rails.logger.info "Loading cards from Notion"

    client = Notion::Client.new
    database_id = ENV['NOTION_DATABASE_ID']

    # Photo URLs come from cards anyone with edit access to the database can
    # change. Headshots are a few MB at most, so refuse anything over 20 MB
    # rather than fill the dyno's disk, and refuse URLs or redirects that point
    # at private or internal addresses.
    photo_download_options = { max_size: 20.megabytes, allow_private: false }

    results = client.database_query(database_id: database_id, sorts: [{ property: "Name", direction: "ascending" }]) do |page|
      page.results.each do |result|
        begin
          card = NotionExtract.from(result)
          person = Person.find_or_initialize_by(notion_card_id: card.notion_id)

          Rails.logger.info "checking #{card.name}"

          person.name = card.name
          person.title = card.title
          person.team = card.department
          person.location = card.location
          person.joined_date = card.joined_on

          person.save! # we need to save before attaching images so object exists


          if card.image_url.present?
            # There's an image in Notion
            if person.avatar.blank? || (person.avatar.filename.to_s != card.image_filename)
              # Download it and attach if we don't have one or it's different
              photo = Down::NetHttp.download(card.image_url, **photo_download_options)
              begin
                person.avatar.attach(io: photo, filename: card.image_filename)
              ensure
                photo.close! # deletes the temporary file
              end
              Rails.logger.info "Attached image #{card.image_filename} to #{person.name}"
            end
          else
            # There's no image in Notion
            if person.avatar.attached?
              # Remove any existing image
              person.avatar.purge
              Rails.logger.info "Removed image from #{person.name}"
            end
          end
          Rails.logger.info "Person #{person.name}, #{person.title}, #{person.team} updated"

        rescue StandardError => error
          # Keep going with the other cards, but say which one failed and why.
          Rails.logger.error "Could not update #{card&.name.inspect} (#{card&.notion_id}): #{error.class}: #{error.message}"
        end
      end
    end
  end

  desc "Debug notion integration"
  task debug: :environment do
    Rails.logger = Logger.new(STDOUT)
    Rails.logger.info "Loading from Notion"

    client = Notion::Client.new
    database_id = ENV['NOTION_DATABASE_ID']
    raise "Missing environment variable NOTION_DATABASE_ID" if database_id.nil?

    results = client.database_query(database_id: database_id, sorts: [{ property: "Name", direction: "ascending" }]) do |page|
      page.results.each do |result|
        line = NotionExtract.from(result).to_s
        puts line
      end
    end
  end
end
