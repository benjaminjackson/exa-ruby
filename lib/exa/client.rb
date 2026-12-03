# frozen_string_literal: true

module Exa
  # Main client for interacting with the Exa.ai API
  #
  # Provides methods for all supported Exa.ai operations including search,
  # content retrieval, answer generation, and agent runs.
  #
  # @example Basic usage
  #   client = Exa::Client.new(api_key: "your-key")
  #   results = client.search("ruby on rails")
  #   results.results.each { |r| puts r.title }
  #
  # @example Using configuration
  #   Exa.configure { |config| config.api_key = "your-key" }
  #   client = Exa::Client.new
  class Client
    # Initialize a new Exa client
    #
    # @param api_key [String, nil] API key for authentication. Falls back to Exa.api_key if not provided
    # @param options [Hash] Connection options
    # @option options [String] :base_url Custom API base URL (default: https://api.exa.ai)
    # @option options [Integer] :timeout Request timeout in seconds (default: 30)
    # @raise [ConfigurationError] If API key is not provided and not configured
    def initialize(api_key: nil, **options)
      @api_key = api_key || Exa.api_key
      @options = options

      validate_api_key!
    end

    # Execute a search query
    #
    # @param query [String] Search query
    # @param params [Hash] Additional search parameters
    # @option params [String] :type Search type (web, news, etc.)
    # @option params [Array<String>] :include_domains Domains to include in results
    # @option params [Array<String>] :exclude_domains Domains to exclude from results
    # @option params [Integer] :num_results Number of results to return
    #
    # Deprecated and legacy parameters still work. The API reports some of
    # them in the response's warnings:
    # - :type "fast" and "instant" are legacy; use "lite". "deep-reasoning"
    #   is legacy; use "deep".
    # - :start_crawl_date and :end_crawl_date are deprecated. The API ignores
    #   them and adds an IGNORED_FIELD warning.
    # - :include_text and :exclude_text are deprecated.
    # - :context (and :context_max_characters) is deprecated; use :highlights
    #   or :text.
    # - :highlights_num_sentences (highlights numSentences) is deprecated; use
    #   :highlights_max_characters. :highlights_per_url is deprecated and
    #   ignored by the API.
    # - :subpages and :subpage_target are deprecated on search; pass them to
    #   #get_contents instead.
    # - :livecrawl is deprecated; use :max_age_hours. :crawled_before_date is
    #   deprecated; use :snapshot_as_of, an alias with identical behavior.
    # @return [Resources::SearchResult] Search results with metadata
    def search(query, **params)
      Services::Search.new(connection, query: query, **params).call
    end

    # Find similar content to a given URL
    #
    # @deprecated The API marks /findSimilar as deprecated. Use #search with
    #   a query that describes the source page instead. This method still
    #   works. Its :start_crawl_date, :end_crawl_date, :include_text,
    #   :exclude_text, :context, :livecrawl and :crawled_before_date options
    #   are deprecated as on #search.
    # @param url [String] URL to find similar content for
    # @param options [Hash] Search options
    # @option options [Integer] :num_results Number of results to return
    # @return [Resources::FindSimilarResult] Similar results
    def find_similar(url, **options)
      Services::FindSimilar.new(connection, url: url, **options).call
    end

    # Get full page contents for URLs
    #
    # @param urls [Array<String>, String, nil] URL or URLs to fetch contents for,
    #   positional or as the urls: keyword. Leave out when passing :ids
    #   instead; urls is sent only when given. Nil and empty count as missing.
    # @param options [Hash] Fetch options
    # @option options [Array<String>] :ids Document IDs from earlier searches
    # @option options [Boolean, Hash] :context Deprecated; use :highlights or
    #   :text. The highlights numSentences and highlightsPerUrl keys are also
    #   deprecated; use maxCharacters. :subpages and :subpage_target stay
    #   valid here.
    # @option options [String] :livecrawl Deprecated; use :max_age_hours.
    # @option options [String] :crawled_before_date Deprecated; use
    #   :snapshot_as_of, an alias with identical behavior.
    # @raise [ArgumentError] when neither urls nor :ids is given
    # @return [Resources::ContentsResult] Page contents with metadata
    def get_contents(urls = nil, **options)
      urls ||= options.delete(:urls)
      urls = nil if urls.respond_to?(:empty?) && urls.empty?
      ids = options[:ids]
      ids = nil if ids.respond_to?(:empty?) && ids.empty?
      raise ArgumentError, "get_contents requires urls or the ids: option" unless urls || ids

      options = { urls: urls }.merge(options) if urls
      Services::GetContents.new(connection, **options).call
    end

    # Get AI-generated answers to a query
    #
    # @param query [String] Question or query
    # @param options [Hash] Answer options
    # @option options [String] :format Response format (default: standard)
    # @return [Resources::Answer] AI-generated answer with sources
    def answer(query, **options)
      Services::Answer.new(connection, query: query, **options).call
    end

    # Stream AI-generated answers to a query
    #
    # Returns partial answer chunks as they are generated by the API.
    #
    # @param query [String] Question or query
    # @param options [Hash] Answer options
    # @option options [Boolean] :text Include full text content (default: false)
    # @option options [Hash] :output_schema JSON schema for structured output
    # @yield [chunk] Yields each answer chunk as it arrives
    # @yieldparam chunk [Hash] Partial answer data with {"answer" => "text"}
    # @return [void]
    def answer_stream(query, **options, &block)
      Services::AnswerStream.new(connection, query: query, **options).call(&block)
    end

    # Stream a search with a synthesized answer
    #
    # The API streams /search only when an output schema is set, so
    # :output_schema is required.
    #
    # @param query [String] Search query
    # @param params [Hash] Search parameters, as for #search
    # @option params [Hash] :output_schema JSON schema for the synthesized output (required)
    # @yield [chunk] Yields each server-sent event as it arrives
    # @yieldparam chunk [Hash] Event with a "type" of text-delta, grounding,
    #   results, stream-reset or done. Chunks are yielded as received, so a
    #   summary requested with a schema arrives as a JSON string, not a Hash.
    # @raise [ArgumentError] when :output_schema is missing
    # @raise [Exa::Error] when the stream sends an error event
    # @return [void]
    def search_stream(query, **params, &block)
      Services::SearchStream.new(connection, query: query, **params).call(&block)
    end

    # Create a new agent run
    #
    # @param query [String] The query or task for the agent to execute (required)
    # @param params [Hash] Additional run parameters
    # @option params [Hash] :input Input data for the agent run
    # @option params [Array<Hash>] :data_sources Data sources for the agent run (up to 5)
    # @option params [Hash] :budget Spend limits, for example
    #   +{max_cost_dollars: 5.0, max_duration_seconds: 1800}+
    # @option params [String] :user_identifier Your identifier for the end user of this run
    # @option params [Hash] :metadata Custom metadata
    #
    # The parameter converter turns snake_case keys into camelCase at every depth,
    # so +budget+, +input+ and +data_sources+ items can use snake_case keys. Keys
    # inside +metadata+ and +output_schema+ are user data and go out exactly as given.
    # @return [Resources::AgentRun] The newly created agent run
    def agent_run_create(query:, **params)
      Services::AgentRunCreate.new(connection, query: query, **params).call
    end

    # Stream an agent run, yielding chunks as they arrive
    #
    # @param query [String] The query or task for the agent to execute (required)
    # @param params [Hash] Additional run parameters
    # @option params [Hash] :input Input data for the agent run
    # @option params [Array<Hash>] :data_sources Data sources for the agent run (up to 5)
    # @option params [Hash] :budget Spend limits, for example
    #   +{max_cost_dollars: 5.0, max_duration_seconds: 1800}+
    # @option params [String] :user_identifier Your identifier for the end user of this run
    # @option params [Hash] :metadata Custom metadata
    #
    # The parameter converter turns snake_case keys into camelCase at every depth,
    # so +budget+, +input+ and +data_sources+ items can use snake_case keys. Keys
    # inside +metadata+ and +output_schema+ are user data and go out exactly as given.
    #
    # @yield [event_type, data, event_id] Yields each streamed event as it arrives.
    #   Blocks and procs that take only (event_type, data) keep working; a lambda
    #   passed with & must accept three arguments.
    # @yieldparam event_type [String] Event name, for example "agent_run.completed"
    # @yieldparam data [Hash] The event's JSON payload
    # @yieldparam event_id [String, nil] The SSE id of the event, if the server sent one
    # @return [Resources::AgentRun, nil] The final run from the terminal event, or nil
    #   if the stream ended before one arrived
    def agent_run_stream(query:, **params, &block)
      Services::AgentRunStream.new(connection, query: query, **params).call(&block)
    end

    # Get the status and results of an agent run
    #
    # @param run_id [String] Agent run ID
    # @return [Resources::AgentRun] Agent run with current status and results
    def agent_run_get(run_id)
      Services::AgentRunGet.new(connection, run_id: run_id).call
    end

    # List all agent runs
    #
    # @param params [Hash] Listing parameters
    # @option params [Integer] :limit Maximum number of runs to return
    # @option params [String] :cursor Cursor for pagination
    # @return [Resources::AgentRunList] List of agent runs
    def agent_run_list(**params)
      Services::AgentRunList.new(connection, **params).call
    end

    # Cancel an in-progress agent run. The run ends at once with no results.
    #
    # @param run_id [String] Agent run ID
    # @return [Resources::AgentRun] The cancelled agent run
    def agent_run_cancel(run_id)
      Services::AgentRunCancel.new(connection, run_id: run_id).call
    end

    # Stop an in-progress agent run early. Unlike cancel, the run completes
    # with stop reason "stopped" and keeps the results gathered so far. The API
    # supports this only for runs with effort high, xhigh or ultra.
    #
    # @param run_id [String] Agent run ID
    # @return [Resources::AgentRun] The stopped agent run
    def agent_run_stop(run_id)
      Services::AgentRunStop.new(connection, run_id: run_id).call
    end

    # Delete an agent run
    #
    # @param run_id [String] Agent run ID
    # @return [Resources::AgentRunDeletion] The id of the deleted run and deleted: true
    def agent_run_delete(run_id)
      Services::AgentRunDelete.new(connection, run_id: run_id).call
    end

    # List events for an agent run
    #
    # @param run_id [String] Agent run ID
    # @param params [Hash] Listing parameters
    # @option params [Integer] :limit Maximum number of events to return
    # @option params [String] :cursor Cursor for pagination
    # @option params [String] :last_event_id Replay the events after this event id.
    #   The call then asks for server-sent events (Accept: text/event-stream with a
    #   Last-Event-ID header) and reads the whole response before it returns. The
    #   docs do not say whether the server closes the stream for a run that is still
    #   in progress, so for such a run this call may block until the run ends.
    #   If no data arrives within the connection's read timeout, the call raises
    #   Faraday::TimeoutError.
    #   The result has items {"id", "event", "data"}, has_more false and no cursor.
    # @return [Resources::AgentRunEventList] Agent run events with has_more and next_cursor
    def agent_run_events(run_id, **params)
      Services::AgentRunEvents.new(connection, run_id: run_id, **params).call
    end

    # Create a search monitor: a scheduled Exa search that posts new results to a webhook.
    # This is the /monitors API, not Websets monitors (see #create_monitor).
    #
    # @param search [Hash] Search to run (required: :query; optional :num_results,
    #   :include_domains, :exclude_domains, :contents)
    # @param webhook [Hash] Webhook to call (required: :url; optional :events)
    # @param params [Hash] Additional parameters
    # @option params [Hash] :trigger Schedule, e.g. { type: "interval", period: "1d" }.
    #   Without it the monitor runs only when triggered by hand.
    # @option params [String] :name Monitor name
    # @option params [Hash] :output_schema JSON schema for structured output (sent as given)
    # @option params [Hash] :metadata Custom metadata (sent as given)
    # @return [Resources::SearchMonitor] The new monitor. Its webhook_secret is returned only once.
    def search_monitor_create(search:, webhook:, **params)
      Services::SearchMonitors::Create.new(connection, search: search, webhook: webhook, **params).call
    end

    # List search monitors
    #
    # @param params [Hash] Filters and pagination
    # @option params [String] :status Filter by status (active, paused, disabled)
    # @option params [String] :name Filter by name (case-insensitive substring)
    # @option params [Hash] :metadata Filter by metadata key-value pairs
    # @option params [Integer] :limit Results per page
    # @option params [String] :cursor Cursor for pagination
    # @return [Resources::SearchMonitorList] One page of monitors
    def search_monitor_list(**params)
      Services::SearchMonitors::List.new(connection, **params).call
    end

    # Get a search monitor
    #
    # @param id [String] Monitor ID
    # @return [Resources::SearchMonitor] The monitor
    def search_monitor_get(id)
      Services::SearchMonitors::Get.new(connection, id: id).call
    end

    # Update a search monitor. Only the keys given are changed.
    #
    # @param id [String] Monitor ID
    # @param params [Hash] Fields to change: :name, :status, :search, :trigger,
    #   :webhook, :output_schema, :metadata. Pass trigger: nil to remove the schedule.
    # @return [Resources::SearchMonitor] The updated monitor
    def search_monitor_update(id, **params)
      Services::SearchMonitors::Update.new(connection, id: id, **params).call
    end

    # Delete a search monitor
    #
    # @param id [String] Monitor ID
    # @return [Resources::SearchMonitor] The deleted monitor
    def search_monitor_delete(id)
      Services::SearchMonitors::Delete.new(connection, id: id).call
    end

    # Run a search monitor now. Works when its status is active or paused.
    #
    # @param id [String] Monitor ID
    # @return [Resources::SearchMonitorTriggerResult] Whether a run started
    def search_monitor_trigger(id)
      Services::SearchMonitors::Trigger.new(connection, id: id).call
    end

    # Delete, pause or unpause every search monitor that matches a filter.
    # Call again until has_more is false.
    #
    # @param action [String] "delete", "pause" or "unpause"
    # @param filter [Hash] :name, :status and/or :metadata to match
    # @param dry_run [Boolean] Only report what would change. True unless you pass false.
    # @param limit [Integer, nil] Maximum monitors to change in this call
    # @return [Resources::SearchMonitorBatchResult] What changed, or would change
    def search_monitor_batch(action:, filter:, dry_run: true, limit: nil)
      Services::SearchMonitors::Batch.new(connection, action: action, filter: filter, dry_run: dry_run, limit: limit).call
    end

    # List the runs of a search monitor
    #
    # @param monitor_id [String] Monitor ID
    # @param params [Hash] Pagination: :limit, :cursor
    # @return [Resources::SearchMonitorList] One page of runs
    def search_monitor_runs_list(monitor_id, **params)
      Services::SearchMonitors::RunsList.new(connection, monitor_id: monitor_id, **params).call
    end

    # Get one run of a search monitor
    #
    # @param monitor_id [String] Monitor ID
    # @param run_id [String] Run ID
    # @return [Resources::SearchMonitorRun] The run
    def search_monitor_runs_get(monitor_id, run_id)
      Services::SearchMonitors::RunsGet.new(connection, monitor_id: monitor_id, run_id: run_id).call
    end

    # Search code repositories
    #
    # @deprecated The Exa API spec no longer lists POST /context. The
    #   endpoint still answers and this method still works, but no
    #   replacement is named. For code lookup, use #search.
    # @param query [String] Code search query
    # @param params [Hash] Search parameters
    # @option params [Array<String>] :languages Programming languages to search
    # @return [Resources::SearchResult] Code search results
    def context(query, **params)
      Services::Context.new(connection, query: query, **params).call
    end

    # List all websets
    #
    # @param params [Hash] Pagination parameters
    # @option params [String] :cursor Cursor for pagination
    # @option params [Integer] :limit Maximum number of websets to return
    # @return [Resources::WebsetCollection] Paginated list of websets
    def list_websets(**params)
      Services::Websets::List.new(connection, **params).call
    end

    # Get a specific webset by ID
    #
    # @param id [String] Webset ID
    # @param params [Hash] Optional parameters
    # @option params [Array<String>] :expand Resources to expand in response (e.g., ['items'])
    # @return [Resources::Webset] The requested webset
    def get_webset(id, **params)
      Services::Websets::Retrieve.new(connection, id: id, **params).call
    end

    # Delete a webset
    #
    # @param id [String] Webset ID
    # @return [Resources::Webset] The deleted webset
    def delete_webset(id)
      Services::Websets::Delete.new(connection, id: id).call
    end

    # Cancel in-progress operations on a webset
    #
    # @param id [String] Webset ID
    # @return [Resources::Webset] The webset with cancelled operations
    def cancel_webset(id)
      Services::Websets::Cancel.new(connection, id: id).call
    end

    # Update a webset's title and/or metadata
    #
    # @param id [String] Webset ID
    # @param params [Hash] Update parameters
    # @option params [String] :title Title for the webset
    # @option params [Hash] :metadata Metadata to update
    # @return [Resources::Webset] The updated webset
    def update_webset(id, **params)
      Services::Websets::Update.new(connection, id: id, **params).call
    end

    # Create a new webset
    #
    # @param params [Hash] Creation parameters
    # @option params [Hash] :search Search configuration
    # @return [Resources::Webset] The newly created webset
    def create_webset(**params)
      Services::Websets::Create.new(connection, **params).call
    end

    # Create a new enrichment for a webset
    #
    # @param webset_id [String] Webset ID
    # @param params [Hash] Enrichment parameters
    # @option params [String] :description Description of data to extract
    # @option params [String] :format Format type (text, url, options, etc.)
    # @option params [Array<Hash>] :options Options for enrichment
    # @option params [Hash] :metadata Custom metadata
    # @return [Resources::WebsetEnrichment] The newly created enrichment
    def create_enrichment(webset_id:, **params)
      Services::Websets::CreateEnrichment.new(connection, webset_id: webset_id, **params).call
    end

    # Get a specific enrichment by ID
    #
    # @param webset_id [String] Webset ID
    # @param id [String] Enrichment ID
    # @return [Resources::WebsetEnrichment] The requested enrichment
    def get_enrichment(webset_id:, id:)
      Services::Websets::RetrieveEnrichment.new(connection, webset_id: webset_id, id: id).call
    end

    # Update an enrichment
    #
    # @param webset_id [String] Webset ID
    # @param id [String] Enrichment ID
    # @param params [Hash] Update parameters
    # @option params [String] :description Updated description
    # @option params [String] :format Updated format
    # @option params [Array<Hash>] :options Updated options
    # @option params [Hash] :metadata Updated metadata
    # @return [Resources::WebsetEnrichment] The updated enrichment
    def update_enrichment(webset_id:, id:, **params)
      Services::Websets::UpdateEnrichment.new(connection, webset_id: webset_id, id: id, **params).call
    end

    # Delete an enrichment
    #
    # @param webset_id [String] Webset ID
    # @param id [String] Enrichment ID
    # @return [Resources::WebsetEnrichment] The deleted enrichment
    def delete_enrichment(webset_id:, id:)
      Services::Websets::DeleteEnrichment.new(connection, webset_id: webset_id, id: id).call
    end

    # Cancel a running enrichment
    #
    # @param webset_id [String] Webset ID
    # @param id [String] Enrichment ID
    # @return [Resources::WebsetEnrichment] The cancelled enrichment
    def cancel_enrichment(webset_id:, id:)
      Services::Websets::CancelEnrichment.new(connection, webset_id: webset_id, id: id).call
    end

    # Create a new search within a webset
    #
    # @param webset_id [String] Webset ID
    # @param params [Hash] Search parameters
    # @option params [String] :query The search query (required)
    # @option params [Integer] :count Number of results to find
    # @option params [Hash] :entity Entity type specification
    # @option params [Array<Hash>] :criteria Search criteria
    # @option params [Array<Hash>] :exclude Items to exclude from results
    # @option params [Array<Hash>] :scope Limit search to specific sources
    # @option params [Boolean] :recall Whether to estimate total available results
    # @option params [String] :behavior "override" or "append" (default: "override")
    # @option params [Hash] :metadata Custom metadata
    # @return [Resources::WebsetSearch] The newly created search
    def create_webset_search(webset_id:, **params)
      Services::Websets::CreateSearch.new(connection, webset_id: webset_id, **params).call
    end

    # Get a webset search by ID
    #
    # @param webset_id [String] Webset ID
    # @param id [String] Search ID
    # @return [Resources::WebsetSearch] The requested search
    def get_webset_search(webset_id:, id:)
      Services::Websets::GetSearch.new(connection, webset_id: webset_id, id: id).call
    end

    # Cancel a webset search
    #
    # @param webset_id [String] Webset ID
    # @param id [String] Search ID
    # @return [Resources::WebsetSearch] The cancelled search
    def cancel_webset_search(webset_id:, id:)
      Services::Websets::CancelSearch.new(connection, webset_id: webset_id, id: id).call
    end

    # Get a webset item by ID
    #
    # @param webset_id [String] Webset ID
    # @param id [String] Item ID
    # @return [Resources::WebsetItem] The requested item
    def get_item(webset_id:, id:)
      Services::Websets::GetItem.new(connection, webset_id: webset_id, id: id).call
    end

    # Delete a webset item by ID
    #
    # @param webset_id [String] Webset ID
    # @param id [String] Item ID
    # @return [Boolean] True if deletion was successful
    def delete_item(webset_id:, id:)
      Services::Websets::DeleteItem.new(connection, webset_id: webset_id, id: id).call
    end

    # List all items in a webset
    #
    # @param webset_id [String] Webset ID
    # @param params [Hash] Pagination parameters
    # @option params [String] :cursor Cursor for pagination
    # @option params [Integer] :limit Maximum number of items to return (default: 20)
    # @return [Resources::WebsetItemCollection] Paginated list of items
    def list_items(webset_id:, **params)
      Services::Websets::ListItems.new(connection, webset_id: webset_id, **params).call
    end

    # List all imports
    #
    # @param params [Hash] Pagination parameters
    # @option params [String] :cursor Cursor for pagination
    # @option params [Integer] :limit Maximum number of imports to return
    # @return [Resources::ImportCollection] Paginated list of imports
    def list_imports(**params)
      Services::Websets::ListImports.new(connection, **params).call
    end

    # Create a new import
    #
    # @param params [Hash] Import parameters
    # @option params [Integer] :size Size of the import file
    # @option params [Integer] :count Number of items to import
    # @option params [String] :title Import title
    # @option params [String] :format Import format (e.g., "csv")
    # @option params [Hash] :entity Entity type specification
    # @option params [Hash] :metadata Custom metadata
    # @option params [Hash] :csv CSV-specific configuration
    # @return [Resources::Import] The newly created import
    def create_import(**params)
      Services::Websets::CreateImport.new(connection, **params).call
    end

    # Upload a file for import (creates import and uploads file)
    #
    # @param file_path [String] Path to the file to upload
    # @param params [Hash] Import parameters
    # @option params [Integer] :count Number of items to import
    # @option params [String] :title Import title
    # @option params [String] :format Import format (e.g., "csv")
    # @option params [Hash] :entity Entity type specification
    # @option params [Hash] :metadata Custom metadata
    # @option params [Hash] :csv CSV-specific configuration
    # @return [Resources::Import] The created import (file size is inferred automatically)
    def upload_import(file_path:, **params)
      Services::Websets::UploadImport.new(connection, file_path: file_path, **params).call
    end

    # Get a specific import by ID
    #
    # @param id [String] Import ID
    # @return [Resources::Import] The requested import
    def get_import(id)
      Services::Websets::GetImport.new(connection, id: id).call
    end

    # Update an import
    #
    # @param id [String] Import ID
    # @param params [Hash] Update parameters
    # @option params [String] :title Updated title
    # @option params [Hash] :metadata Updated metadata
    # @return [Resources::Import] The updated import
    def update_import(id, **params)
      Services::Websets::UpdateImport.new(connection, id: id, **params).call
    end

    # Delete an import
    #
    # @param id [String] Import ID
    # @return [Resources::Import] The deleted import
    def delete_import(id)
      Services::Websets::DeleteImport.new(connection, id: id).call
    end

    # Create a new monitor for a webset
    #
    # @param webset_id [String] Webset ID
    # @param cadence [Hash] Schedule configuration with :cron and :timezone
    # @param behavior [Hash] Behavior configuration (type, query, etc.)
    # @param params [Hash] Additional monitor parameters
    # @option params [Hash] :metadata Custom metadata
    # @return [Resources::Monitor] The newly created monitor
    def create_monitor(webset_id:, cadence:, behavior:, **params)
      Services::Websets::Monitors::Create.new(connection, webset_id: webset_id, cadence: cadence, behavior: behavior, **params).call
    end

    # List all monitors
    #
    # @param params [Hash] Pagination parameters
    # @option params [String] :cursor Cursor for pagination
    # @option params [Integer] :limit Maximum number of monitors to return
    # @return [Resources::MonitorCollection] Paginated list of monitors
    def list_monitors(**params)
      Services::Websets::Monitors::List.new(connection, **params).call
    end

    # Get a specific monitor by ID
    #
    # @param id [String] Monitor ID
    # @return [Resources::Monitor] The requested monitor
    def get_monitor(id:)
      Services::Websets::Monitors::Get.new(connection, id: id).call
    end

    # Update a monitor
    #
    # @param id [String] Monitor ID
    # @param params [Hash] Update parameters
    # @option params [Hash] :cadence Updated schedule configuration
    # @option params [Hash] :behavior Updated behavior configuration
    # @option params [Hash] :metadata Updated metadata
    # @return [Resources::Monitor] The updated monitor
    def update_monitor(id:, **params)
      Services::Websets::Monitors::Update.new(connection, id: id, **params).call
    end

    # Delete a monitor
    #
    # @param id [String] Monitor ID
    # @return [Resources::Monitor] The deleted monitor
    def delete_monitor(id:)
      Services::Websets::Monitors::Delete.new(connection, id: id).call
    end

    # List all runs for a specific monitor
    #
    # @param monitor_id [String] Monitor ID
    # @param params [Hash] Pagination parameters
    # @option params [String] :cursor Cursor for pagination
    # @option params [Integer] :limit Maximum number of runs to return
    # @return [Resources::MonitorRunCollection] Paginated list of monitor runs
    def list_monitor_runs(monitor_id:, **params)
      Services::Websets::Monitors::Runs::List.new(connection, monitor_id: monitor_id, **params).call
    end

    # Get a specific monitor run by ID
    #
    # @param monitor_id [String] Monitor ID
    # @param id [String] Run ID
    # @return [Resources::MonitorRun] The requested monitor run
    def get_monitor_run(monitor_id:, id:)
      Services::Websets::Monitors::Runs::Get.new(connection, monitor_id: monitor_id, id: id).call
    end

    private

    def connection
      @connection ||= Connection.build(
        api_key: @api_key,
        **connection_options
      )
    end

    def connection_options
      options = {}
      options[:base_url] = @options[:base_url] if @options[:base_url]
      options[:timeout] = @options[:timeout] if @options[:timeout]
      options[:debug] = true if ENV["EXA_DEBUG"]
      options
    end

    def validate_api_key!
      return if @api_key && !@api_key.empty?

      raise ConfigurationError, "API key is required. Set it with Exa.configure or pass it to Client.new"
    end
  end
end
