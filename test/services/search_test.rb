require "test_helper"

class SearchTest < Minitest::Test
  def setup
    super
    @connection = Exa::Connection.build(api_key: "test_key")
  end

  def test_initialize_with_connection_and_params
    service = Exa::Services::Search.new(@connection, query: "test query")

    assert_instance_of Exa::Services::Search, service
  end

  def test_sets_default_search_type_to_auto
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          type: "auto"
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "test")
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_raises_error_on_invalid_search_type
    assert_raises(ArgumentError) do
      Exa::Services::Search.new(@connection, query: "test", type: "keyword")
    end

    assert_raises(ArgumentError) do
      Exa::Services::Search.new(@connection, query: "test", type: "invalid")
    end
  end

  def test_accepts_neural_search_type
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "test", type: "neural")
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_accepts_fast_search_type
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "test", type: "fast")
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_accepts_deep_reasoning_search_type
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "test", type: "deep-reasoning")
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_accepts_instant_search_type
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "test", type: "instant")
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_posts_to_search_endpoint
    stub_request(:post, "https://api.exa.ai/search")
      .with(body: hash_including(query: "ruby programming"))
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "ruby programming")
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_returns_search_result_object
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 200,
        body: {
          results: [
            { title: "Test Result", url: "https://example.com", score: 0.95 }
          ],
          requestId: "abc123",
          resolvedSearchType: "neural"
        }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "test")
    result = service.call

    assert_instance_of Exa::Resources::SearchResult, result
    assert_equal 1, result.results.length
    assert_equal "abc123", result.request_id
    assert_equal "neural", result.resolved_search_type
  end

  def test_call_maps_output_field_from_response
    output_data = {
      "content" => "Synthesized answer",
      "grounding" => [{ "field" => "content", "citations" => [{ "url" => "https://example.com", "title" => "Example" }] }]
    }

    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 200,
        body: {
          results: [],
          requestId: "abc123",
          output: output_data
        }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "test")
    result = service.call

    assert_equal output_data, result.output
  end

  DECISION_ANSWERS = {
    "sells_to_businesses" => { "type" => "noul", "noul" => 0.87 },
    "status" => { "type" => "choice", "choice" => "acquired", "probabilities" => { "acquired" => 0.9, "shut_down" => 0.1 }, "confidence" => 0.9 },
    "developer_focus" => { "type" => "score", "score" => 2, "legend" => { "0" => "none", "1" => "some", "2" => "strong" },
                           "probabilities" => { "2" => 0.8 }, "confidence" => 0.8 },
    "founding_year" => { "type" => "refusal" },
    "headcount_band" => { "type" => "range", "low" => 100 }
  }.freeze

  def test_call_sends_decisions_and_returns_every_answer_as_given
    stub_request(:post, "https://api.exa.ai/search")
      .with(body: hash_including(
        "decisions" => {
          "decisionPrompt" => "Answer about Mailgun, the email API company.",
          "questions" => {
            "sells_to_businesses" => { "type" => "noul", "instructions" => "Does Mailgun sell mainly to businesses?" },
            "status" => { "type" => "choice", "instructions" => "What is Mailgun's status today?",
                          "criteria" => { "operating" => "Still operating", "shut_down" => "Shut down or stopped operating" } }
          }
        }
      ))
      .to_return(
        status: 200,
        body: { results: [], requestId: "abc123", decisions: { answers: DECISION_ANSWERS } }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    result = Exa::Services::Search.new(
      @connection,
      query: "Mailgun (https://www.mailgun.com) company",
      decisions: {
        decision_prompt: "Answer about Mailgun, the email API company.",
        questions: {
          sells_to_businesses: { type: "noul", instructions: "Does Mailgun sell mainly to businesses?" },
          status: { type: "choice", instructions: "What is Mailgun's status today?",
                    criteria: { operating: "Still operating", shut_down: "Shut down or stopped operating" } }
        }
      }
    ).call

    assert_equal({ "answers" => DECISION_ANSWERS }, result.decisions)
    assert_equal({ "answers" => DECISION_ANSWERS }, result.to_h[:decisions])
  end

  def test_call_output_is_nil_when_absent
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 200,
        body: {
          results: [],
          requestId: "abc123"
        }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "test")
    result = service.call

    assert_nil result.output
  end

  def test_call_raises_unauthorized_on_401
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 401,
        body: { error: "Invalid API key" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "test")

    assert_raises(Exa::Unauthorized) do
      service.call
    end
  end

  def test_call_raises_server_error_on_500
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 500,
        body: { error: "Internal server error" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(@connection, query: "test")

    assert_raises(Exa::InternalServerError) do
      service.call
    end
  end

  def test_call_sends_all_search_parameters
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "AI research",
          type: "deep",
          numResults: 20,
          category: "research paper"
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "AI research",
      type: "deep",
      numResults: 20,
      category: "research paper"
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_sends_people_category
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "John Smith software engineer",
          category: "people"
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "John Smith software engineer",
      category: "people"
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_sends_company_category
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "Anthropic AI safety",
          category: "company"
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "Anthropic AI safety",
      category: "company"
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_date_range_parameters
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          startPublishedDate: "2025-10-12T04:00:00.000Z",
          endPublishedDate: "2025-10-20T03:59:59.999Z",
          startCrawlDate: "2025-10-12T04:00:00.000Z",
          endCrawlDate: "2025-10-20T03:59:59.999Z"
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      start_published_date: "2025-10-12T04:00:00.000Z",
      end_published_date: "2025-10-20T03:59:59.999Z",
      start_crawl_date: "2025-10-12T04:00:00.000Z",
      end_crawl_date: "2025-10-20T03:59:59.999Z"
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_text_filter_parameters
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          includeText: ["peer-reviewed"],
          excludeText: ["paid-partnership"]
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      include_text: ["peer-reviewed"],
      exclude_text: ["paid-partnership"]
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_contents_text_as_boolean
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: { text: true }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      text: true
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_contents_text_as_hash
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: {
            text: {
              maxCharacters: 3000,
              includeHtmlTags: true
            }
          }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      text: {
        max_characters: 3000,
        include_html_tags: true
      }
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_contents_summary_as_boolean
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: { summary: true }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      summary: true
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_contents_summary_as_hash
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: {
            summary: {
              query: "Main points",
              schema: { type: "object", properties: {} }
            }
          }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      summary: {
        query: "Main points",
        schema: { type: "object", properties: {} }
      }
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_contents_context_as_boolean
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: { context: true }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      context: true
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_contents_context_as_hash
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: {
            context: {
              maxCharacters: 5000
            }
          }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      context: {
        max_characters: 5000
      }
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_subpage_crawling
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: {
            subpages: 1,
            subpageTarget: ["about", "pricing"]
          }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      subpages: 1,
      subpage_target: ["about", "pricing"]
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_additional_queries_parameter
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          additionalQueries: ["related query 1", "related query 2"]
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      additional_queries: ["related query 1", "related query 2"]
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_output_schema_parameter
    schema = { type: "object", properties: { name: { type: "string" } } }

    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          outputSchema: schema
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      output_schema: schema
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_user_location_parameter
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          userLocation: "US"
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      user_location: "US"
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_highlights_as_boolean
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: { highlights: true }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      highlights: true
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_highlights_as_hash_with_snake_case_conversion
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: {
            highlights: {
              maxCharacters: 200,
              numSentences: 3,
              highlightsPerUrl: 5,
              query: "key findings"
            }
          }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      highlights: {
        max_characters: 200,
        num_sentences: 3,
        highlights_per_url: 5,
        query: "key findings"
      }
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_links_and_image_links_extraction
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: {
            extras: {
              links: 3,
              imageLinks: 3
            }
          }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      extras: {
        links: 3,
        image_links: 3
      }
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_nests_livecrawl_under_contents
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: hash_including(
            livecrawl: "always"
          )
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      text: true,
      livecrawl: "always"
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_livecrawl_timeout_under_contents
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: hash_including(
            livecrawlTimeout: 10000
          )
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      text: true,
      livecrawl_timeout: 10000
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_max_age_hours_under_contents
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: hash_including(
            maxAgeHours: 24
          )
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      text: true,
      max_age_hours: 24
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_text_include_sections
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: {
            text: {
              includeSections: ["abstract", "introduction"]
            }
          }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      text: {
        include_sections: ["abstract", "introduction"]
      }
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_handles_text_verbosity_in_contents
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          contents: {
            text: {
              verbosity: "standard"
            }
          }
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      text: { verbosity: "standard" }
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_passes_moderation_parameter
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          moderation: true
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      moderation: true
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_system_prompt_parameter
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          systemPrompt: "You are a research assistant"
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      system_prompt: "You are a research assistant"
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_num_results_parameter
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          numResults: 20
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      num_results: 20
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_converts_include_and_exclude_domains_parameters
    stub_request(:post, "https://api.exa.ai/search")
      .with(
        body: hash_including(
          query: "test",
          includeDomains: ["example.com"],
          excludeDomains: ["spam.com"]
        )
      )
      .to_return(
        status: 200,
        body: { results: [], requestId: "test123" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "test",
      include_domains: ["example.com"],
      exclude_domains: ["spam.com"]
    )
    service.call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_call_parses_json_summary_when_schema_requested
    json_summary = { "jobs" => [{ "title" => "Engineer" }] }

    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 200,
        body: {
          results: [
            { "url" => "https://example.com", "summary" => json_summary.to_json }
          ],
          requestId: "test123",
          resolvedSearchType: "neural"
        }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "AI startups with open roles",
      summary: { schema: { type: "object" } }
    )
    result = service.call

    assert_equal json_summary, result.results.first["summary"]
    assert_instance_of Hash, result.results.first["summary"]
  end

  def test_call_does_not_parse_summary_without_schema
    plain_summary = "This page lists job openings at the company."

    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 200,
        body: {
          results: [
            { "url" => "https://example.com", "summary" => plain_summary }
          ],
          requestId: "test123",
          resolvedSearchType: "neural"
        }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    service = Exa::Services::Search.new(
      @connection,
      query: "AI startups with open roles",
      summary: { query: "What jobs are available?" }
    )
    result = service.call

    assert_equal plain_summary, result.results.first["summary"]
    assert_instance_of String, result.results.first["summary"]
  end

  def test_accepts_lite_search_type
    stub_request(:post, "https://api.exa.ai/search")
      .with(body: hash_including(type: "lite"))
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    Exa::Services::Search.new(@connection, query: "Series A climate tech startups", type: "lite").call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_accepts_deep_lite_search_type
    stub_request(:post, "https://api.exa.ai/search")
      .with(body: hash_including(type: "deep-lite"))
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    Exa::Services::Search.new(@connection, query: "Series A climate tech startups", type: "deep-lite").call

    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_snapshot_as_of_goes_under_contents
    body = posted_search_body(snapshot_as_of: "2026-01-01T00:00:00Z")

    assert_equal "2026-01-01T00:00:00Z", body.dig("contents", "snapshotAsOf")
    refute body.key?("snapshotAsOf")
  end

  def test_crawled_before_date_goes_under_contents
    body = posted_search_body(crawled_before_date: "2026-01-01T00:00:00Z")

    assert_equal "2026-01-01T00:00:00Z", body.dig("contents", "crawledBeforeDate")
  end

  def test_nested_text_link_style_goes_to_contents_text_link_style
    body = posted_search_body(text: { link_style: "citation" })

    assert_equal "citation", body.dig("contents", "text", "linkStyle")
  end

  def test_nested_highlights_verbosity_goes_to_contents_highlights_verbosity
    body = posted_search_body(highlights: { verbosity: "high" })

    assert_equal "high", body.dig("contents", "highlights", "verbosity")
  end

  def test_nested_extras_rich_image_links_goes_to_contents_extras_rich_image_links
    body = posted_search_body(extras: { rich_image_links: 3 })

    assert_equal 3, body.dig("contents", "extras", "richImageLinks")
  end

  def test_user_identifier_goes_to_user_identifier
    body = posted_search_body(user_identifier: "user_42")

    assert_equal "user_42", body["userIdentifier"]
  end

  def test_objective_and_compliance_go_to_top_level
    body = posted_search_body(objective: "Find primary sources", compliance: "hipaa")

    assert_equal "Find primary sources", body["objective"]
    assert_equal "hipaa", body["compliance"]
  end

  def test_user_location_hash_is_sent_as_object
    body = posted_search_body(user_location: { country: "US", latitude: 37.77, longitude: -122.42 })

    assert_equal({ "country" => "US", "latitude" => 37.77, "longitude" => -122.42 }, body["userLocation"])
  end

  def test_flat_text_keys_fold_under_contents_text
    body = posted_search_body(text_link_style: "full", text_include_sections: ["body"], text_exclude_sections: ["footer"])

    assert_equal({ "linkStyle" => "full", "includeSections" => ["body"], "excludeSections" => ["footer"] }, body.dig("contents", "text"))
  end

  def test_flat_highlights_keys_fold_under_contents_highlights
    body = posted_search_body(highlights_verbosity: "low", highlights_dynamic: true)

    assert_equal({ "verbosity" => "low", "dynamic" => true }, body.dig("contents", "highlights"))
  end

  def test_flat_rich_image_links_folds_under_contents_extras
    body = posted_search_body(rich_image_links: 2)

    assert_equal 2, body.dig("contents", "extras", "richImageLinks")
  end

  def test_dynamic_highlights_sends_exa_beta_header
    stub_request(:post, "https://api.exa.ai/search")
      .with(headers: { "Exa-Beta" => "dynamic-highlights-2026-08-28" })
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    Exa::Services::Search.new(@connection, query: "Series A climate tech startups", highlights: { dynamic: true }).call

    assert_requested :post, "https://api.exa.ai/search", headers: { "Exa-Beta" => "dynamic-highlights-2026-08-28" }
  end

  def test_highlights_verbosity_sends_exa_beta_header
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    Exa::Services::Search.new(@connection, query: "Series A climate tech startups", highlights_verbosity: "low").call

    assert_requested :post, "https://api.exa.ai/search", headers: { "Exa-Beta" => "dynamic-highlights-2026-08-28" }
  end

  def test_plain_search_sends_no_exa_beta_header
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    Exa::Services::Search.new(@connection, query: "Series A climate tech startups", text: { verbosity: "full" }).call

    assert_requested(:post, "https://api.exa.ai/search") { |request| !request.headers.key?("Exa-Beta") }
  end

  def test_beta_headers_reads_string_keys
    body = { "contents" => { "highlights" => { "dynamic" => true } } }

    assert_equal({ "Exa-Beta" => "dynamic-highlights-2026-08-28" }, Exa::Services::Search.beta_headers(body))
  end

  def test_beta_headers_is_empty_when_highlights_is_true
    assert_equal({}, Exa::Services::Search.beta_headers({ contents: { highlights: true } }))
  end

  def test_parses_json_summary_for_nested_summary_schema
    result = search_with_json_summary(summary: { schema: { type: "object" } })

    assert_equal({ "funding" => "Series A" }, result.results.first["summary"])
  end

  def test_parses_json_summary_for_flat_summary_schema
    result = search_with_json_summary(summary_schema: { type: "object" })

    assert_equal({ "funding" => "Series A" }, result.results.first["summary"])
  end

  def test_keeps_summary_that_is_not_json_as_received
    results = [
      { "url" => "https://example.com/a", "summary" => '{"funding":"Series A"}' },
      { "url" => "https://example.com/b", "summary" => "" },
      { "url" => "https://example.com/c", "summary" => "The page lists open roles." }
    ]
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(status: 200, body: { results: results }.to_json,
                 headers: { "Content-Type" => "application/json" })

    result = Exa::Services::Search.new(@connection, query: "Series A climate tech startups",
                                                    summary_schema: { type: "object" }).call

    assert_equal [{ "funding" => "Series A" }, "", "The page lists open roles."],
                 result.results.map { |item| item["summary"] }
  end

  def test_parses_json_summary_for_summary_schema_inside_contents
    result = search_with_json_summary(contents: { summary: { schema: { type: "object" } } })

    assert_equal({ "funding" => "Series A" }, result.results.first["summary"])
  end

  def test_call_sends_nested_text_options_under_contents
    sent_body = nil
    stub_request(:post, "https://api.exa.ai/search")
      .with { |request| sent_body = request.body }
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    Exa::Services::Search.new(
      @connection,
      query: "venture-backed SaaS companies", num_results: 2, text: { max_characters: 500 }
    ).call

    assert_equal({ "maxCharacters" => 500 }, JSON.parse(sent_body).dig("contents", "text"))
  end

  private

  # Stubs /search to return one result whose summary is a JSON string, then
  # runs a search with the given params and returns the result.
  def search_with_json_summary(**params)
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(
        status: 200,
        body: { results: [{ "url" => "https://example.com", "summary" => { funding: "Series A" }.to_json }] }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    Exa::Services::Search.new(@connection, query: "Series A climate tech startups", **params).call
  end

  # Stubs /search, runs a search with the given params and returns the
  # JSON body the service posted.
  def posted_search_body(**params)
    posted_body = nil
    stub_request(:post, "https://api.exa.ai/search")
      .with { |request| posted_body = JSON.parse(request.body) }
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    Exa::Services::Search.new(@connection, query: "Series A climate tech startups", **params).call
    posted_body
  end

end
