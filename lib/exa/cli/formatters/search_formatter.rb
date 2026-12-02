# frozen_string_literal: true

module Exa
  module CLI
    module Formatters
      class SearchFormatter
        def self.format(result, format)
          case format
          when "json"
            JSON.pretty_generate(result.to_h)
          when "pretty"
            format_pretty(result)
          when "text"
            format_text(result)
          when "toon"
            Exa::CLI::Base.encode_as_toon(result.to_h)
          else
            JSON.pretty_generate(result.to_h)
          end
        end

        # Writes one line per API warning to io (stderr by default). The API
        # says warnings are for logs, not for a model, so pretty and text
        # output leave them out; json and toon still carry them through to_h.
        def self.print_warnings(result, io = $stderr)
          (result.warnings || []).each do |warning|
            io.puts "Warning: #{warning['message']} (#{warning['path']})"
          end
        end

        private

        # Notices are written for a model to read, so pretty and text output
        # show them above the results.
        def self.notice_lines(result)
          (result.notices || []).map { |notice| "Notice: #{notice['message']}" }
        end

        # One line per search decision answer under a "Decisions:" header,
        # or none when the search asked no questions. An answer type this
        # gem does not know is shown by its type name.
        def self.decision_lines(result)
          answers = result.decisions&.dig("answers") || {}
          return [] if answers.empty?

          lines = answers.map do |name, answer|
            value = case answer["type"]
                    when "noul" then "noul #{answer['noul']}"
                    when "choice" then "#{answer['choice']} (confidence #{answer['confidence']})"
                    when "score" then "score #{answer['score']} (confidence #{answer['confidence']})"
                    else answer["type"]
                    end
            "  #{name}: #{value}"
          end
          ["Decisions:", *lines]
        end

        def self.format_pretty(result)
          output = notice_lines(result) + decision_lines(result)
          output << "" if output.any?
          result.results.each_with_index do |item, idx|
            output << "--- Result #{idx + 1} ---"
            output << "Title:       #{item['title']}"
            output << "URL:         #{item['url']}"
            output << "Score:       #{item['score']}" if item['score']
            output << ""
          end
          output.join("\n")
        end

        def self.format_text(result)
          output = notice_lines(result)
          decisions = decision_lines(result)
          output << decisions.join("\n") if decisions.any?
          result.results.each do |item|
            output << "#{item['title']}\n#{item['url']}"
          end
          output.join("\n\n")
        end
      end
    end
  end
end
