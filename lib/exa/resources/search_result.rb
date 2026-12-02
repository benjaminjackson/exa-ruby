module Exa
  module Resources
    # Represents a search response from the Exa API
    #
    # This class wraps the JSON response from the /search endpoint and provides
    # a Ruby-friendly interface for accessing search results and metadata.
    #
    # Deprecated fields, kept for compatibility:
    # - resolved_search_type: the API marks resolvedSearchType deprecated. It
    #   may be an empty string; do not branch on it.
    # - search_type: searchType is not in the API spec.
    # - context: deprecated. Use the highlights or text of each result.
    #
    # decisions holds the API's decisions object as returned: answers maps
    # each question name to its answer. Use decisions&.dig("answers", name).
    class SearchResult < Struct.new(
      :results,
      :request_id,
      :resolved_search_type,
      :search_type,
      :context,
      :cost_dollars,
      :output,
      :warnings,
      :notices,
      :search_time,
      :decisions,
      keyword_init: true
    )
      def initialize(results:, request_id: nil, resolved_search_type: nil, search_type: nil, context: nil, cost_dollars: nil, output: nil,
                     warnings: nil, notices: nil, search_time: nil, decisions: nil)
        super
        freeze
      end

      def empty?
        results.empty?
      end

      def first
        results.first
      end
    end
  end
end
