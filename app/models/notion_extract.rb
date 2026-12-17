# Walk the hierarchy of a card (page) in the Who's Who Notion database to
# extract a person's properties. Used by the tasks in lib/tasks/notion.rake.
#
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
    name = name_node_text.split("[").first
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

  # When the person joined, for the Newbies category: the card's Joined date,
  # or when the card was created if Joined isn't filled in. joined_date is ""
  # rather than nil when missing, hence presence.
  def joined_on
    joined_date.presence || created_at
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
