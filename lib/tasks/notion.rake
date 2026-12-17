namespace :notion do
  desc "Looks for Trello cards that have been archived (closed) and discards the person in the database"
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

    Person.kept.find_each do |person|
      Rails.logger.info "Checking #{person.name}"

      card = notion_cards[person.notion_card_id]
      if card.nil?
        Rails.logger.info "Card not found. Deleting #{person.name}"
        person.discard!
      elsif card.archived?
        # This branch is probably exluded by the query above.
        Rails.logger.info "Card archived. Deleting #{person.name}"
        person.discard!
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
          person.joined_date = card.joined_date || card.created_at

          person.save! # we need to save before attaching images so object exists

          
          if card.image_url.present?
            # There's an image in Notion
            if person.avatar.blank? || (person.avatar.filename.to_s != card.image_filename)
              # Download it and attach if we don't have one or it's different
              image_io = Down::NetHttp.open(card.image_url)
              person.avatar.attach(io: image_io, filename: card.image_filename)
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


  # Walk the hierarchy of the block on the Who's Who page to extract properties.
  # A card missing a property, or with one shaped differently, raises
  # NoMethodError or TypeError on the way down; those fall back to a blank
  # value. Anything else is a real failure and is left to propagate.
  class NotionExtract
    def self.from(node)
      new(node)
    end

    def initialize(node)
      @node = node
    end

    def notion_id
      @node.id
    rescue NoMethodError, TypeError
      ""
    end

    def archived?
      @node.archived
    end

    def name_node_text
      @node[:properties][:Name][:title][0][:text][:content]
    rescue NoMethodError, TypeError
      ""
    end

    def title_node_text
      @node[:properties][:"Job Title"][:rich_text][0][:text][:content]
    rescue NoMethodError, TypeError
      ""
    end

    def name
      name, _ = name_node_text.split("[")
      name.strip if name
    rescue NoMethodError, TypeError
      ""
    end

    def title
      # If the title is in the Title property
      return title_node_text unless title_node_text.blank?

      # Or maybe it's in the name property e.g. John Smith [Software Engineer]
      _, title = name_node_text.split("[")
      return title.gsub("]", "").strip if title
      ""
    rescue NoMethodError, TypeError
      ""
    end

    def team
      @node[:properties][:Team][:multi_select][0][:name]
    rescue NoMethodError, TypeError
      ""
    end

    def department
      @node[:properties][:Department][:select][:name]
    rescue NoMethodError, TypeError
      ""
    end

    def location
      @node[:properties][:Location][:select][:name]
    rescue NoMethodError, TypeError
      ""
    end

    def joined_date
      @node[:properties][:Joined][:date][:start]
    rescue NoMethodError, TypeError
      ""
    end

    def created_at
      @node.created_time
    rescue NoMethodError, TypeError
      ""
    end

    def updated_at
      @node.last_edited_time
    rescue NoMethodError, TypeError
      ""
    end

    def image_url
      @node&.cover&.file&.url || @node[:properties][:Attachments][:files][0][:file][:url]
    rescue NoMethodError, TypeError
      ""
    end

    def image_filename
      # Attachments have filenames: @node[:properties][:Attachments][:files][0][:name]
      # Cover files don't unfortunately:
      "#{name.downcase.gsub(/\W/, "_")[0..20]}-#{updated_at[0..9]}.jpg"
    rescue NoMethodError, TypeError
      ""
    end

    def to_s
      "#{notion_id}, #{name}, #{title}, #{team}, #{department}, #{location}, #{image_url[-20..]}, #{image_filename}, #{joined_date}, #{created_at}, #{updated_at}"
    end
  end
end
