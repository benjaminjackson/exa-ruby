# frozen_string_literal: true

module Exa
  module CLI
    module Formatters
      class WebsetItemFormatter
        # Where each item type keeps its title inside properties: type => [key, field]
        TITLE_PATHS = {
          "company" => ["company", "name"],
          "person" => ["person", "name"],
          "article" => ["article", "title"],
          "research_paper" => ["researchPaper", "title"],
          "custom" => ["custom", "title"]
        }.freeze

        def self.format(item, output_format)
          case output_format
          when "json"
            JSON.generate(item.to_h)
          when "pretty"
            format_as_pretty(item)
          when "text"
            format_as_text(item)
          when "toon"
            Exa::CLI::Base.encode_as_toon(item.to_h)
          else
            raise ArgumentError, "Unknown output format: #{output_format}"
          end
        end

        def self.format_collection(collection, output_format)
          case output_format
          when "json"
            JSON.generate(collection.to_h)
          when "pretty"
            format_collection_as_pretty(collection)
          when "text"
            format_collection_as_text(collection)
          when "toon"
            Exa::CLI::Base.encode_as_toon(collection.to_h)
          else
            raise ArgumentError, "Unknown output format: #{output_format}"
          end
        end

        # Reads the title from the type-specific part of properties; nil when absent.
        def self.title(item)
          properties = item.properties || {}
          key, field = TITLE_PATHS[properties["type"]]
          return nil unless key

          properties.dig(key, field)
        end
        private_class_method :title

        def self.format_as_pretty(item)
          properties = item.properties || {}
          lines = []
          lines << "Item ID:       #{item.id}"
          lines << "Type:          #{properties['type']}" if properties["type"]
          lines << "URL:           #{properties['url']}" if properties["url"]
          lines << "Title:         #{title(item)}" if title(item)
          lines << "Description:   #{properties['description']}" if properties["description"]
          lines << "Created:       #{item.created_at}" if item.created_at
          lines << "Updated:       #{item.updated_at}" if item.updated_at
          lines.join("\n")
        end
        private_class_method :format_as_pretty

        def self.format_as_text(item)
          properties = item.properties || {}
          lines = []
          lines << "Item: #{item.id}"
          lines << "Type: #{properties['type']}" if properties["type"]
          lines << "URL: #{properties['url']}" if properties["url"]
          lines << "Title: #{title(item)}" if title(item)
          lines << "Description: #{properties['description']}" if properties["description"]
          lines << "Created: #{item.created_at}" if item.created_at
          lines << "Updated: #{item.updated_at}" if item.updated_at
          lines.join("\n")
        end
        private_class_method :format_as_text

        def self.format_collection_as_pretty(collection)
          lines = []
          lines << "Webset Items (#{collection.data.length} items)"

          if collection.has_more
            lines << "Next Cursor:   #{collection.next_cursor}"
          end

          lines << ""

          collection.data.each_with_index do |item, idx|
            lines << "" if idx > 0  # Blank line between items

            properties = item.properties || {}
            lines << "Item ID:       #{item.id}"
            lines << "Type:          #{properties['type']}" if properties["type"]
            lines << "URL:           #{properties['url']}" if properties["url"]
            lines << "Title:         #{title(item)}" if title(item)
            lines << "Created:       #{item.created_at}" if item.created_at
            lines << "Updated:       #{item.updated_at}" if item.updated_at
          end

          lines.join("\n")
        end
        private_class_method :format_collection_as_pretty

        def self.format_collection_as_text(collection)
          lines = ["Webset Items (#{collection.data.length} items):"]
          collection.data.each_with_index do |item, idx|
            properties = item.properties || {}
            lines << "\n#{idx + 1}. #{item.id}"
            lines << "   Type: #{properties['type']}" if properties["type"]
            lines << "   URL: #{properties['url']}" if properties["url"]
            lines << "   Title: #{title(item)}" if title(item)
            lines << "   Created: #{item.created_at}" if item.created_at
            lines << "   Updated: #{item.updated_at}" if item.updated_at
          end

          if collection.has_more
            lines << "\nMore available (cursor: #{collection.next_cursor})"
          end

          lines.join("\n")
        end
        private_class_method :format_collection_as_text
      end
    end
  end
end
