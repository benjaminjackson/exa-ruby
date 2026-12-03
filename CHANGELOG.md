# Changelog

All notable changes to the exa-ai gem will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.16.0] - 2026-12-03

### Added
- **Search Decisions** - `client.search(query, decisions: {...})` asks typed questions (`noul`, `choice`, `score`) that the API answers from the results. Question names and choice options are sent as given, and `SearchResult#decisions` returns the API's `decisions` object, `refusal` answers included. `exa-ai search --decisions JSON|@file` sends them; `pretty` and `text` output show each answer, and `json` output keeps `decisions`. With `search_stream`, the answers arrive on the `done` chunk
- **Websets support is back, for Websets V2** - Exa released Websets V2 on 2026-11-17, and everyone on the usage plan can now use the Websets API. Everything that 0.14.0 removed is back, with the same names, except the status helpers listed under Changed. The API paths under `https://api.exa.ai/websets/v0/` did not change
  - Commands (30): `exa-ai webset-*` (create, get, list, update, delete, cancel), `exa-ai webset-search-*` (create, get, cancel), `exa-ai webset-item-*` (list, get, delete), `exa-ai enrichment-*` (create, get, list, update, delete, cancel), `exa-ai import-*` (create, list, get, update, delete) and the Websets monitor commands `exa-ai monitor-*` (create, get, list, update, delete, runs-list, runs-get). The `monitor-*` commands are for Websets monitors. They are not the `search-monitor-*` commands, which call the separate search monitors API
  - Client methods: websets (`list_websets`, `get_webset`, `create_webset`, `update_webset`, `delete_webset`, `cancel_webset`), webset searches (`create_webset_search`, `get_webset_search`, `cancel_webset_search`), webset items (`list_items`, `get_item`, `delete_item`), enrichments (`create_enrichment`, `get_enrichment`, `update_enrichment`, `delete_enrichment`, `cancel_enrichment`), imports (`list_imports`, `create_import`, `upload_import`, `get_import`, `update_import`, `delete_import`) and Websets monitors and their runs (`create_monitor`, `list_monitors`, `get_monitor`, `update_monitor`, `delete_monitor`, `list_monitor_runs`, `get_monitor_run`)
  - Classes: the `Exa::Services::Websets` services, `Exa::Constants::Websets`, the `Webset*`, `Import*`, `Monitor`, `MonitorCollection`, `MonitorRun` and `MonitorRunCollection` resources, and their CLI formatters
- **New Websets fields** - `Webset#dashboard_url`, `WebsetSearch#max_people_per_company`, `Monitor#last_run`, `#next_run_at` and `#metadata`, and `MonitorRun#type` (`search` or `refresh`) and `#canceled_at`. Each one is also in `to_h`
- **New Websets options** - `max_people_per_company` (an integer of at least 1) on `create_webset_search` and in the `search` of `create_webset`; it is sent as `maxPeoplePerCompany`. `search:` on `list_websets` finds websets by ID, external ID or title (the API takes 2 to 50 characters). `status:` on `update_monitor` turns a monitor on or off (`enabled` or `disabled`)
- **New Websets flags** - `exa-ai webset-search-create --max-people-per-company N`, `exa-ai webset-list --search TEXT` and `exa-ai monitor-update --status enabled|disabled`

### Changed (compared with Websets before 0.14.0)
- **Validation follows the current Websets spec** - `create_webset_search` now requires `query` and `count`, and `exa-ai webset-search-create` needs `--query` and `--count`. `create_webset` and `exa-ai webset-create` no longer require a `search` or an `import`, and `create_webset` no longer limits the title to 1000 characters. `update_monitor` refuses a `status` other than `enabled` or `disabled`
- **Websets monitor behavior follows the spec** - `exa-ai monitor-create` and `exa-ai monitor-update` send `behavior` as `{type: "search", config: {query, count, behavior}}`. `--count` is now required on `monitor-create`, where `--query` is optional and the API then uses the webset's last search query. On `monitor-update`, any behavior flag now needs both `--query` and `--count`, because the API replaces the whole behavior; before, `monitor-update --count 25` could drop the query and mode. `--behavior-type` is optional and takes only `search`, the one type the API has; `refresh` is gone. Before 0.14.0, these commands sent the query, count and mode at the top level of `behavior`. With the client, pass `behavior:` to `create_monitor` and `update_monitor` in the spec shape. The text output of the `monitor-*` commands reads the query and count from `behavior.config`
- **`list_websets`, `list_imports`, `list_monitors` and `list_monitor_runs` return resource objects** - each item in their `data` is now an `Exa::Resources::Webset`, `Import`, `Monitor` or `MonitorRun`, like the result of `get_webset`, `get_import`, `get_monitor` and `get_monitor_run`. Before, each item was the raw API hash with camelCase string keys. The `json` and `toon` output of `exa-ai webset-list`, `import-list`, `monitor-list` and `monitor-runs-list` now uses each object's `to_h`, so the top-level keys are snake_case (such as `created_at` on every item and `monitor_id` on a monitor run) and fields with a null value are left out, like the matching `get` commands. In Ruby, a camelCase lookup on an item, such as `item["createdAt"]`, now raises `NameError`; `item["id"]` still works. Nested objects (such as a webset's `searches`, or a monitor's `cadence`, `behavior`, `last_run` and `metadata`) keep the API's keys. The `pretty` and `text` output of `webset-list`, `monitor-list` and `monitor-runs-list` does not change.
- **`get_item` and `list_items` return `WebsetItem` objects** - `get_item` now returns an `Exa::Resources::WebsetItem` instead of a Hash, and each item in the `data` of `list_items` is a `WebsetItem` instead of the raw API hash. Read an item's fields as attributes, such as `item.webset_id` and `item.properties["url"]`. The `json` and `toon` output of `exa-ai webset-item-get` and `webset-item-list` now uses `to_h`, so the top-level keys are snake_case (such as `webset_id` and `created_at`) and fields with a null value are left out. The json and toon output carry only the fields that `WebsetItem` maps. In Ruby, a camelCase lookup on an item, such as `item["websetId"]`, now raises `NameError`, and Hash methods such as `key?` and `fetch` are gone; `item["id"]` still works. `properties`, `evaluations` and `enrichments` keep the API's keys
- **`Webset#items` holds `WebsetItem` objects** - when `get_webset` is called with `expand: ["items"]`, each item in `Webset#items` is now an `Exa::Resources::WebsetItem`, like the result of `get_item`, instead of the raw API hash. `Webset#to_h` maps each item with `to_h`, so the `json` and `toon` output of `exa-ai webset-get` use snake_case keys for items (such as `webset_id`), like `webset-item-get`. A camelCase lookup on an item, such as `item["websetId"]`, now raises `NameError`; `item["id"]` still works
- **Status helpers** - these helpers checked a status that the API no longer sends, and they did not come back: `Webset#processing?`, `WebsetEnrichment#running?`, `Monitor#pending?`, `#active?` and `#paused?`, `MonitorRun#pending?`, and `WebsetSearch#failed?`. Use `Monitor#enabled?` and `#disabled?` for a monitor
- **Websets commands follow the current CLI rules** - like every other `exa-ai` command, a flag with no value, or with another flag or `-h` as its value, stops the command with one `Error: <flag>` line, exit 1 and no request. A flag in the ID position, such as `exa-ai webset-get --bogus`, stops with `Unknown option: --bogus`. Before 0.14.0, these commands sent the next flag as the value, and `enrichment-create`, `import-create`, `import-update`, `monitor-create` and `monitor-update` printed help for `-h` anywhere on the command line, even as a flag value

### Fixed
- **`--wait` stops on canceled and paused** - with `--wait`, `exa-ai enrichment-create` now stops when the enrichment is canceled and exits 1, and `exa-ai webset-create` now stops when the webset is paused. Before, both kept polling until the 300-second timeout
- **Websets `Monitor` objects, and the `MonitorRun` that `get_monitor_run` returns, are now frozen on creation** - the `Monitor` `cadence` and `behavior` hashes passed in are frozen in place, so code that changed a `Monitor`, that `MonitorRun` or those hashes afterwards now raises `FrozenError`
- **`update_webset` checks its params** - `update_webset` now refuses keys other than `title` and `metadata` (such as `external_id`), and checks their limits before it sends a request: `title` must not be empty, metadata keys can have at most 250 characters, and metadata values must be strings of at most 1000 characters. Before, it sent all params to the API unchanged. `create_webset` now also refuses metadata keys longer than 250 characters
- **`exa-ai webset-update`, `webset-create`, `webset-search-create` and `monitor-update` validation errors** - when the client refuses a param, such as `--metadata '{"tags":["important"]}'` (metadata values must be Strings), `--count 0` on `webset-search-create` or `--status paused` on `monitor-update`, these commands now print one `Error:` line, exit 1 and send no request. Before, they printed `Unexpected error: <message>`
- **`exa-ai import-list` pretty and text output** - `exa-ai import-list` with `--output-format pretty` or `text` now prints the imports. Before, it stopped with `NoMethodError`, because `list_imports` returned hashes and the formatter read `Import` attributes
- **`exa-ai webset-item-get` and `webset-item-list` pretty and text output** - these commands now show the item type, URL, title and description (description on `webset-item-get` only) from the item's `properties`. The title comes from the part of `properties` for the item type, such as `company.name` or `researchPaper.title`. Before, they showed only the item ID and dates, because they read `url` and `title` at the top level of the item, where the API does not send them. The `Status` and `Entity` lines are gone, because the API spec defines neither for an item

## [0.15.0] - 2026-11-17

### Added
- **CHANGELOG.md ships in the gem** - the installed `exa-ai` gem now includes this changelog, so you can see what changed (deprecations, removed categories) without going online
- **`--print-request`** - `exa-ai search` and `exa-ai get-contents` take `--print-request`. It writes the JSON request body sent to the API to stderr as one line, then sends the request as usual. The body is one line on stderr. A deprecation warning for each deprecated flag comes before it; API warnings and error messages come after it. With `--strict`, a deprecated flag stops the command before any request, so no body is printed. Headers and the API key are never printed.
- **Flag list for wrappers** - `exa-ai search --flags-json` and `exa-ai get-contents --flags-json` print every flag the command accepts as JSON: the flag, the API field it sets, whether it is deprecated, what to type instead, and the reason when there is no replacement. They need no API key and send no request. The same data is in `Exa::CLI::SearchParser::FLAGS` and `Exa::CLI::GetContents::FLAGS`. The constants and the JSON are public API that wrappers can rely on
- **Deprecation warnings and `--strict`** - `exa-ai search` and `exa-ai get-contents` print one stderr line for each deprecated flag given, before the request is sent: `Warning: --livecrawl is deprecated; use --max-age-hours 0 --livecrawl-timeout 5000`, or the reason when the flag has no replacement. `--include-text` and `--exclude-text` have neither, so their line says only `is deprecated`. stdout does not change. With `--strict`, the same lines start with `Error:`, the command exits 1 and sends no request, so wrappers can refuse deprecated flags without a list of their own. The deprecated flags and their replacements come from the flag list. `exa-ai find-similar` does not warn and does not take `--strict`

### Deprecated
- **`exa-ai --livecrawl` flag** - help text and docs for `exa-ai search` and `exa-ai find-similar` now mark `--livecrawl` deprecated. Use `--max-age-hours 0 --livecrawl-timeout 5000`. The flag still works and sends the same request: `maxAgeHours: 0` and `livecrawlTimeout: 5000`, not the API's deprecated `livecrawl` field

### Fixed
- **`exa-ai agent-run-*` leading unknown flag** - `agent-run-get`, `agent-run-cancel`, `agent-run-delete`, `agent-run-events` and `agent-run-stop` now stop at an unknown flag in the run ID position with `Unknown option: <flag>`, exit 1 and send no request. Before, `exa-ai agent-run-get --bogus` sent a request for the run `--bogus`
- **`exa-ai get-contents` missing values** - when `--snapshot-as-of`, `--summary-query`, `--highlights-query` or `--subpage-target` has no value, or the next argument is another flag, `get-contents` now stops with one error line and sends no request. Before, it sent the request without the value. `get-contents` now reads its contents flags with the same code as `search` and `find-similar`, so the `--text-verbosity` error text is now the same as on `search`
- **`exa-ai get-contents` unknown flags** - `get-contents` now stops at a flag it does not know with `Error: unknown option <flag>` and sends no request. This includes `--livecrawl`, `--highlights-num-sentences` and `--highlights-per-url`, which `search` and `find-similar` take but `get-contents` does not. Before, `get-contents` dropped an unknown flag in silence, or used it as the URL when it came first
- **`exa-ai get-contents` own flag values and one-dash options** - when `--ids`, `--api-key`, `--output-format` or `--user-identifier` has no value, or the next argument is another flag, `get-contents` now stops with `Error: <flag> needs a value` and sends no request. An argument that starts with one dash, such as `-t`, now stops with `Error: unknown option <arg>`; `-h` still prints help. Before, `get-contents` used the next flag as the value, and used a one-dash argument as the URL
- **`exa-ai get-contents` with several URLs and with commas in a URL** - `get-contents` now takes several URLs as separate arguments: `exa-ai get-contents https://exa.ai https://www.anthropic.com/research`. Before, it dropped every URL after the first in silence. A URL that contains a comma, such as `https://example.com/maps/@40.7,-74.0`, is now sent as one URL. Before, `get-contents` cut it at the comma and sent the pieces as separate URLs. One argument is now cut only at a comma that comes right before `http://` or `https://`, so `https://exa.ai,https://www.anthropic.com/research` still sends two URLs. An argument with no `://` in it is cut at every comma, as before. `--ids` follows the same rule
- **Sub-option flags without their parent flag** - on `exa-ai search`, `exa-ai find-similar` and `exa-ai get-contents`, a sub-option flag now turns its parent on. For example, `--text-max-characters 3000` alone sends `text: {maxCharacters: 3000}`, the same as `--text --text-max-characters 3000`. This applies to the sub-options of `--text`, `--summary`, `--context` and `--highlights`. Before, the command accepted the sub-option and sent nothing for it. With the parent flag given, the request does not change. A command line that gave a sub-option alone got no content before and now gets that content, so Exa can charge more for it
- **`exa-ai search` `--api-key` and `--output-format` values** - when `--api-key` or `--output-format` has no value, or the next argument is another flag, `search` now stops with `Error: <flag> needs a value` and sends no request. Before, `search` used the next flag as the value: `--api-key --print-request` sent `--print-request` as the API key and did not print the request
- **Every flag value on `exa-ai search`, `get-contents` and `find-similar`** - when a flag that takes a value has no value, or the next argument is another flag, the command now stops with one `Error:` line that names the flag, exits 1 and sends no request. This adds the check to `--objective`, `--system-prompt`, `--user-identifier`, `--user-location`, `--additional-queries`, the four date flags, `--include-text`, `--exclude-text`, `--include-domains`, `--exclude-domains`, `--type`, `--category`, `--compliance`, `--text-verbosity` and `--highlights-verbosity`, and to `--api-key` and `--output-format` on `find-similar`. Before, the command used the next flag as the value: `--objective --strict` sent `--strict` as the objective and turned strict mode off. `exa-ai search --user-location` with no value now stops with an error; before, the flag was skipped. A free-text value that starts with `--` and contains a space, such as `--objective "--seed stage only"`, still works
- **Invalid choice values on `exa-ai search` and `find-similar`** - an invalid value for `--type`, `--category`, `--compliance` or `--text-verbosity` on `search`, or for `--text-verbosity` on `find-similar`, now stops with one line such as `Error: --type must be one of: auto, lite, ...`, exits 1 and sends no request. Before, the command printed `Unexpected error: Search type must be one of: ...` or a line that did not name the flag. The `--category` line on `find-similar` and the `--text-verbosity` line on `get-contents` now also name the flag. `exa-ai search` with no query now prints `Error: Query is required` instead of `Unexpected error: Query is required`
- **Every flag value on the other `exa-ai` commands** - on `answer`, `context`, `agent-run-create` and the other `agent-run-*` commands, and every `search-monitor-*` command, a flag that takes a value now stops the command with one `Error: <flag> needs a value` line, exit 1 and no request when the value is missing or the next argument is another flag. Before, the command used the next flag as the value or dropped the flag in silence: `exa-ai answer "..." --system-prompt --output-format json` sent `--output-format` as the system prompt, and `search-monitor-create --include-domains --webhook-url URL` sent `["--webhook-url"]` as the domain list. `exa-ai answer --user-location` with no value now stops with an error; before, the flag was skipped. A free-text value that starts with `--` and contains a space, such as `--system-prompt "--terse answers only"`, still works
- **Error lines on stderr when Ruby warnings are off** - `exa-ai context` now prints its error lines (`Error: Query argument required`, API errors and `Unexpected error:`) on stderr. Before, it printed them on stdout, so a script that read stdout got the error text as the result. The `agent-run-*` and `search-monitor-*` commands now print their error and warning lines with `$stderr.puts` instead of `warn`, with the same text. Before, these lines printed nothing when Ruby warnings were off (`RUBYOPT=-W0`), and only the exit status showed the error
- **Unknown options and `-h` as a value** - `exa-ai answer`, `exa-ai agent-run-create` and `exa-ai context` now stop at an unknown option that starts with `--` with `Error: unknown option <option>`, exit 1 and send no request. Before, `answer` added the option to the query text, and `agent-run-create` and `context` dropped it in silence. A query word that starts with `--` is now not possible on `answer`, the same as on `search`. On every command, `-h` given where a flag's value is expected now stops the command with `Error: <flag> needs a value (got the flag -h)` and sends no request. Before, the command sent `-h` as the value: `exa-ai answer "..." --system-prompt -h` sent `systemPrompt: "-h"`. `exa-ai search` still prints help and exits 0 for `-h` anywhere on the command line

## [0.14.0] - 2026-11-16

### Removed
- **Websets support (breaking change)** - every command and client method that calls `https://api.exa.ai/websets/v0/` is gone, with no deprecation release first. Code that uses them must change before it upgrades
  - Commands removed (30): `exa-ai webset-*` (create, get, list, update, delete, cancel), `exa-ai webset-search-*` (create, get, cancel), `exa-ai webset-item-*` (list, get, delete), `exa-ai enrichment-*` (create, get, list, update, delete, cancel), `exa-ai import-*` (create, list, get, update, delete) and the Websets monitor commands `exa-ai monitor-*` (create, get, list, update, delete, runs-list, runs-get)
  - Client methods removed: websets (`list_websets`, `get_webset`, `create_webset`, `update_webset`, `delete_webset`, `cancel_webset`), webset searches (`create_webset_search`, `get_webset_search`, `cancel_webset_search`), webset items (`list_items`, `get_item`, `delete_item`), enrichments (`create_enrichment`, `get_enrichment`, `update_enrichment`, `delete_enrichment`, `cancel_enrichment`), imports (`list_imports`, `create_import`, `upload_import`, `get_import`, `update_import`, `delete_import`) and Websets monitors and their runs (`create_monitor`, `list_monitors`, `get_monitor`, `update_monitor`, `delete_monitor`, `list_monitor_runs`, `get_monitor_run`)
  - Classes removed: the `Exa::Services::Websets` services, `Exa::Constants::Websets`, the `Webset*`, `Import*`, `Monitor`, `MonitorCollection`, `MonitorRun` and `MonitorRunCollection` resources, and their CLI formatters
  - Instead: to build and enrich lists, use the Agent API (`agent_run_create` and the other `agent_run_*` methods, `exa-ai agent-run-*`). To run a search on a schedule and get new results, use search monitors (`search_monitor_*`, `exa-ai search-monitor-*`), which stay

### Added
- **`exa-ai find-similar` contents flags** - `find-similar` now takes every Content Extraction flag that `search` takes. The 16 new flags are `--text-verbosity`, `--context`, `--context-max-characters`, `--subpages`, `--subpage-target`, `--links`, `--image-links`, `--highlights`, `--highlights-max-characters`, `--highlights-num-sentences`, `--highlights-per-url`, `--highlights-query`, `--livecrawl`, `--livecrawl-timeout`, `--max-age-hours` and `--snapshot-as-of`. Both commands share one implementation in `Exa::CLI::ContentsFlags`
- **Monitors API** - `search_monitor_create`, `_list`, `_get`, `_update`, `_delete`, `_trigger`, `_batch`, `_runs_list` and `_runs_get` cover the `/monitors` API: scheduled searches that post new results to a webhook. CLI commands `exa-ai search-monitor-*`.
- **Agent run errors** - `AgentRun#error` holds the `{type, code, message}` the API returns for a failed run, and `to_h` includes it. The CLI prints it for a failed run
- **`lite` and `deep-lite` search types** - `search(type: "lite")` and `type: "deep-lite"`, also on `exa-ai search --type`. `lite` accepts only a limited set of parameters; the API rejects a request with any other
- **Search warnings, notices and search time** - `SearchResult#warnings`, `#notices` and `#search_time`; `ContentsResult#search_time` and `FindSimilarResult#search_time`. `exa-ai search` prints each warning to stderr as `Warning: <message> (<path>)` and shows notices in `pretty` and `text` output
- **`Answer#request_id`** - from the API's `requestId`, also in `to_h`
- **New content options** - `snapshot_as_of` and `crawled_before_date` on search and find-similar go under `contents`. New flat keys `text_link_style`, `text_include_sections`, `text_exclude_sections`, `highlights_verbosity`, `highlights_dynamic` and `rich_image_links` fold under `text`, `highlights` and `extras`
- **Dynamic highlights header** - when a request sets `highlights.dynamic` or `highlights.verbosity`, `search`, `find_similar`, `get_contents` and `search_stream` send the header `Exa-Beta: dynamic-highlights-2026-08-28`, which the API requires for these options
- **`search_stream`** - `client.search_stream(query, output_schema:, **params) { |chunk| ... }` yields each server-sent event (`text-delta`, `grounding`, `results`, `stream-reset`, `done`). It requires `output_schema`, because the API streams search only with one. An `error` event raises `Exa::Error`
- **Answer stream errors** - an `ERROR` event in an `answer_stream` raises `Exa::Error` with the API's message
- **`get_contents` with document IDs** - `client.get_contents(ids: [...])` sends only `ids`; `urls` is sent only when given
- **`exa-ai search` flags** - `--objective`, `--user-identifier`, `--compliance hipaa` and `--snapshot-as-of`. `--user-location` also takes a JSON object (`{"country":"US","latitude":...,"longitude":...}`) or `@file`
- **`exa-ai get-contents` flags** - `--ids`, `--max-age-hours`, `--snapshot-as-of`, `--user-identifier`, `--compliance`, `--highlights`, `--highlights-query`, `--highlights-max-characters`, `--highlights-verbosity` and `--text-verbosity`. URLs are optional when `--ids` is given
- **`exa-ai answer` flags** - `--model` (`exa`, `exa-pro`, `exa-research`, `exa-fast`), `--user-location` and `--user-identifier`, with and without `--stream`
- **Stop an agent run** - `agent_run_stop` and `exa-ai agent-run-stop` call `POST /agent/runs/{id}/stop`. The run completes with stop reason `stopped` and keeps its results. The API supports it only for effort `high`, `xhigh` and `ultra`
- **Agent run budget, metadata and user flags** - `exa-ai agent-run-create` takes `--max-cost-dollars`, `--max-duration-seconds`, `--metadata` and `--user-identifier`
- **Agent run event replay** - `agent_run_events(run_id, last_event_id: "7")` replays the events after that id over server-sent events and returns the same `AgentRunEventList`
- **Event pages on the CLI** - `exa-ai agent-run-events` takes `--limit` and `--cursor`
- **More agent run output** - pretty and text output show the stop reason of a completed run. Pretty output also shows the cost of each data source, usage, and the field and confidence of each grounding item

### Changed
- **`--category github` rejected** - `exa-ai search` and `exa-ai find-similar` no longer accept `--category github`, which is not in the API's category list. The Ruby client still sends any category it is given
- **`agent_run_delete` returns `Exa::Resources::AgentRunDeletion`** - The API answers a delete with `{id, object: "agent_run.deleted", deleted: true}`. Use `#deleted?` and `#id`. Before, the method returned an `AgentRun` whose status was nil

### Fixed
- **Summaries that are not JSON** - when a request gives a summary schema, `search` and `get_contents` keep a summary that is not valid JSON, an empty one included, as the String received. Before, one such summary raised `JSON::ParserError` and the caller lost every result
- **String content keys** - a String key that names a content option (`"text"`, `"text_max_characters"`, `"contents"`, or a key inside `text`, `highlights`, `summary`, `extras`, `context` or `contents`) now matches the same Symbol key. `get_contents(urls, "text" => true, text_max_characters: 500)` sends one `text` key, and `text: {"max_characters" => 5}, text_max_characters: 7` no longer raises `JSON::GeneratorError`. On `search`, a top-level `"text"` now goes under `contents`. Keys inside a schema stay as given
- **JSON summaries on `search`** - a flat `summary_schema` and a `summary.schema` inside a caller's own `contents` now give parsed JSON summaries, as `summary: {schema:}` does. Before, the summaries came back as JSON strings
- **Live CRLF streams** - `answer_stream` and `search_stream` now yield each chunk of a stream with `\r\n` line endings as it arrives. Before, they yielded these chunks only after the stream ended, so an error event was raised late. A `data:` line with no space after the colon is now read
- **Flat content keys on `get_contents`** - flat keys such as `text_max_characters`, `summary_schema` and `highlights_verbosity` now fold under `text`, `summary` and `highlights`, as on `search`. Before, `get_contents` sent them at the top level, where the API does not know them. A flat `highlights_verbosity` now sends the `Exa-Beta` header, and a flat `summary_schema` now gives parsed JSON summaries
- **Content options in any order** - `text_max_characters: 500, text: true` sends `text: {maxCharacters: 500}`. Before, a flat key given before its parent key was dropped
- **Caller's own `contents` hash** - on `search`, `find_similar`, `search_stream`, agent runs and search monitors, it and the folded flat content keys now merge into one `contents`, nested hashes included, so `contents: {text: {max_characters: 5}}, text: true` keeps `max_characters`. A `"contents"` String key now merges into the same `contents` key; before, it gave two keys and JSON encoding raised a duplicate key error. Flat keys written inside `contents` are sent as given, not folded
- **Agent run stream parsing** - the stream reads the `id:` line and passes it to the block as a third argument (blocks and procs that take two arguments keep working; a lambda must accept three), accepts `\r\n` line endings and fields with no space after the colon, and skips comment lines
- **Exa Connect provider slugs** - the CLI help and README use the documented slugs `fiber` and `particle` (not `fiber_ai` and `particle_news`) and list `polymarket` and `macrobond`
- **`agent-run-create --wait` limit** - when the stream drops, polling now waits up to 3 hours (the longest an `ultra` run can take) instead of 5 minutes
- **`--effort` help includes `ultra`**
- **camelCase request keys for contents, find-similar, answer, context and agent runs** - `get_contents`, `find_similar`, `answer`, `answer` streaming and `context` now send camelCase keys (for example `systemPrompt`, `outputSchema`, `subpageTarget`, `tokensNum`), and nested keys are converted too (for example `budget.maxCostDollars` on agent runs). Keys inside `outputSchema`, `schema`, `metadata`, `data` and `exclusion` are sent as given
- **find-similar content options** - `text` and `summary` go under `contents`, as the spec requires
- **`exa-ai get-contents` option values** - an option that takes a value no longer has its value read again as the URL argument when the option comes before the URL
- **Contents flags that take text on `exa-ai search` and `exa-ai find-similar`** - `--summary-query`, `--highlights-query`, `--snapshot-as-of` and `--subpage-target` now stop with one error line and send no request when no value follows or when the next argument starts with `--`. Before, `--summary --summary-query --text` sent `--text` as the summary query and lost `--text`, these flags given last with no value were dropped in silence, and `--subpage-target` given last sent `subpageTarget: [null]`
- **Unknown flags on `exa-ai search` and `exa-ai find-similar`** - an argument that starts with `--` and is not a known flag now stops the command with `Error: unknown option <flag>`. Before, `find-similar --highlight https://a.com` sent `--highlight` as the URL, and `search` added the unknown flag to the query

### Deprecated
These still work. Help text, doc comments, README and docs now mark them with their replacements
- **`find_similar` and `exa-ai find-similar`** - the API deprecates `/findSimilar`. Use `search` with a query that describes the source page
- **`context` and `exa-ai context`** - `/context` is not in the API spec. No replacement is named; for code lookup, use `search`
- **Legacy search types** - `fast` and `instant` (use `lite`), `deep-reasoning` (use `deep`) and `neural` (not in the spec)
- **`start_crawl_date` and `end_crawl_date`** - the API ignores them and returns an `IGNORED_FIELD` warning
- **`include_text` and `exclude_text`**
- **The `context` contents option and `context` response field** - use `highlights` or `text`
- **`highlights` `num_sentences` and `highlights_per_url`** - use `max_characters`; the API ignores `highlights_per_url`
- **`subpages` and `subpage_target` on `search` and `find_similar`** - they stay valid on `get_contents`
- **`resolved_search_type`** - may be an empty string; `search_type` is not in the API spec
- **`livecrawl` and `crawled_before_date` contents options** - use `max_age_hours` instead of `livecrawl`. `crawled_before_date` is an alias of `snapshot_as_of` with identical behavior; use `snapshot_as_of`

## [0.13.0] - 2026-11-16

### Removed
- **Research API support** - Removed the `research_start`, `research_list` and `research_get` client methods and the `exa-ai research-start`, `research-get` and `research-list` commands. Exa retired the Research API (it now returns HTTP 410). Use the Agent API instead (`agent_run_create(query: ...)`, `exa-ai agent-run-create --query ...`)

### Fixed
- **Unmapped error statuses now raise** - Any 4xx or 5xx status without its own error class (for example 405, 409, 410, 501) now raises `Exa::ClientError` or `Exa::ServerError` with the API's message. Before, these responses returned as if the request worked, and callers got resources with nil fields. Code that relied on that silent return must now rescue the error
- **Streaming errors keep the API message** - `answer` streaming and agent run streaming now show the error message from the API, not only `HTTP <status>`
- **Failed import file uploads now raise** - `UploadImport` raises when the PUT to the upload URL fails (for example an expired URL). Before, it reported success

## [0.12.2] - 2026-07-23

### Fixed
- **`tweet` category removed** - The Exa API now rejects `category: "tweet"` with a hard error, so `exa-ai search` and `exa-ai find-similar` no longer accept or advertise it. Valid categories are: company, publication, news, github, personal site, people, financial report

### Changed
- **`--output-schema` note in help text** - `deep` and `deep-reasoning` searches no longer auto-synthesize the `output` field; the API returns it only when an output schema is supplied. The `--type` and `--output-schema` help now say so
- **Shared category list** - `exa-ai find-similar` references `Exa::CLI::SearchParser::VALID_CATEGORIES` instead of keeping a hand-synced copy

## [0.12.1] - 2026-06-29

### Fixed
- **`--effort` help text** - Corrected the listed values to match the full API set: `minimal, low, medium, high, xhigh, auto` (was missing `minimal`, `xhigh`, and `auto`)

## [0.12.0] - 2026-06-29

### Added
- **Agent API** - Full support for Exa's Agent Run API: create, list, get, delete, and stream agent runs (`client.create_agent_run`, `client.list_agent_runs`, `client.get_agent_run`, `client.delete_agent_run`)
- **AgentRun resource** - New `Exa::Resources::AgentRun` and `Exa::Resources::AgentRunList` resource objects wrapping agent run API responses
- **CLI agent-run commands** - New `exa agent-run create`, `agent-run list`, `agent-run get`, and `agent-run delete` subcommands
- **Live streaming** - `exa agent-run create --wait` streams events in real time with live status updates
- **Structured output & grounding** - CLI renders structured output and grounding sources from agent run responses
- **Exa Connect data sources** - `--input-data` flag on `agent-run create` to pass Exa Connect data sources (websets, web streams)
- **Input exclusion** - `--input-exclusion` flag to exclude specific domains or URLs from agent runs
- **Previous run chaining** - `--previous-run-id` flag to chain an agent run to a prior one for iterative workflows

## [0.11.2] - 2026-05-03

### Fixed
- **PaymentRequired error** - Middleware now raises `Exa::PaymentRequired` on 402 responses instead of a generic error

## [0.11.1] - 2026-03-20

### Fixed
- **Structured summary parsing** - When `summary: { schema: ... }` is provided, the gem now automatically parses the JSON-encoded summary string returned by the API into a Ruby Hash. Plain text summaries (no schema) are unchanged.

### Changed
- **Parameter consolidation** - Flat content sub-parameters (e.g., `text_max_characters`, `highlights_query`) are now automatically nested under their parent hashes before conversion, simplifying CLI integration

## [0.11.0] - 2026-03-19

### Added
- **Text verbosity** - Added `--text-verbosity` CLI flag with `compact`, `standard`, and `full` options for controlling text extraction detail level
- **System prompt** - Added `--system-prompt` CLI flag and `system_prompt` parameter (converts to `systemPrompt`) for AI-powered search customization
- **Content moderation** - Added `--moderation` CLI flag to enable content moderation on search results

### Changed
- **Livecrawl flag** - `--livecrawl` is now a boolean flag (was a mode string). Enables livecrawl with smart defaults: `maxAgeHours=0` and `livecrawlTimeout=5000`. Use `--livecrawl-timeout` and `--max-age-hours` to override defaults

### Fixed
- **Category list** - Removed deprecated `pdf` category from valid categories

## [0.10.0] - 2026-03-07

### Added
- **Livecrawl support** - Added `livecrawl` and `max_age_hours` parameters to search, with CLI `--livecrawl` and `--max-age-hours` flags
- **Deep-reasoning search type** - Added `deep-reasoning` and `instant` search types alongside existing types
- **Output field** - Search results now include an `output` field for deep-reasoning responses
- **Additional search parameters** - Added `additional_queries`, `output_schema`, and `user_location` parameter conversions
- **Integration tests** - Comprehensive integration tests for post-v0.9.0 search features including deep-reasoning

### Fixed
- **Parameter conversion** - `num_results`, `include_domains`, `exclude_domains`, and highlights now correctly convert to camelCase in request body
- **CLI search parser** - Updated to support current API search types (`auto`, `fast`, `deep`, `neural`, `instant`, `deep-reasoning`)
- **Livecrawl validation** - Added proper validation for livecrawl parameter values in CLI
- **User location** - Use ISO country code format per API spec
- **VCR cassettes** - Re-recorded search cassettes against live API for accuracy

## [0.9.0] - 2026-02-24

### Added
- **Webset title support** - Websets can now be created and updated with an optional `title` field via both the Ruby client and CLI (`--title` flag on `webset-create` and `webset-update`)

### Fixed
- **Integration test stability** - Added pre/post-suite sweep of stale websets to prevent hitting concurrent webset API limits during test runs

## [0.8.0] - 2026-02-13

### Added
- **Automatic .env file loading** - CLI and library now automatically load environment variables from .env files, eliminating the need to manually set EXA_API_KEY environment variable

### Changed
- **dotenv dependency** - Moved dotenv from development to runtime dependency to support automatic .env file loading

## [0.7.2] - 2026-02-13

### Changed
- **Removed native extension dependency** - Removed unused `ld-eventsource` dependency, eliminating FFI and native compilation requirements

### Fixed
- **CLI improvements** - Corrected cursor field name in webset-list help text, improved dispatcher executable handling
- **Search defaults** - Changed default search type to `auto` for better results

## [0.7.1] - 2026-01-20

### Added
- **Answer command --skip-citations flag** - Added `--skip-citations` and `--no-citations` flags to the answer command to omit citations from output, saving tokens when citations aren't needed

### Changed
- **Documentation improvements** - Added Ruby requirements and macOS setup instructions, simplified table of contents
- **Test improvements** - Enhanced CLI integration test error messages, made setup commands fail fast instead of skip, improved handling of missing API keys

## [0.7.0] - 2026-01-13

### Added
- **Search categories** - Added support for people and company categories in search command

### Changed
- **CLI argument parsing** - Refactored search command argument parsing into reusable module
- **LinkedIn workaround removed** - Removed legacy LinkedIn-specific workaround

## [0.6.1] - 2025-12-07

### Changed
- **Enhanced pretty format output** - Replaced JSON.pretty_generate with human-readable text format across all CLI formatters for better readability

### Fixed
- **CLI enrichment flags** - Removed unused enrichment flags that were causing confusion
- **Webset import/search scope validation** - Added proper validation to prevent conflicts between import and search scope parameters
- **CLI formatter test** - Fixed enrichment CLI integration test to properly handle pretty format output (text instead of JSON)
- **Test cleanup** - Improved webset cleanup in tests to cancel all searches before deletion, preventing concurrent request limit issues

## [0.6.0] - 2025-11-28

### Added

#### Webset Imports
- **Import API operations** - Full support for creating and managing webset imports from CSV files
- **File upload service** - Service for uploading CSV files to create websets from external data
- **Import resource objects** - Resource objects for handling import responses and status
- **Import CLI commands** - Complete CLI interface for import operations (create, list, get)
- **Create websets from imports** - Direct webset creation from import results

#### Webset Monitors
- **Monitor API operations** - Comprehensive support for creating, retrieving, listing, updating, and deleting webset monitors
- **Monitor resource objects** - Resources for handling monitor configurations and schedules
- **Monitor CLI commands** - Full CLI suite for monitor operations (create, get, list, update, delete)
- **Automated webset updates** - Schedule periodic searches to keep websets up-to-date

#### CLI Enhancements
- **TOON output format** - New output format option for CLI commands supporting TOON serialization

### Changed
- **Entity type validation** - Refactored and consolidated entity type validation logic across webset operations

## [0.5.0] - 2025-11-26

### Added
- Updated search types to use `fast` and `deep` instead of deprecated types

### Changed
- Prioritized detailed error messages from API responses for better debugging
- CLI error messages now use $stderr instead of $stdout
- CLI output now flushes stdout to ensure piped output reaches destination immediately

### Fixed
- Corrected CLI help messages to reference `exa-ai` instead of `exa-api`
- Improved webset-create CLI test error handling

## [0.4.1] - 2025-11-26

### Changed
- Added comprehensive codebase patterns documentation for service objects, resources, and CLI commands
- Improved test coverage for webset-search CLI commands

## [0.4.0] - 2025-11-23

### Added

#### Websets API Support
- **Complete Websets CRUD operations** - Full implementation of Websets API with create, retrieve, list, update, delete, and cancel operations
- **Webset Searches** - Create, retrieve, and cancel searches within websets with entity type support, custom criteria, and recall modes
- **Webset Items** - List, retrieve, and delete items in websets with expand parameter support
- **Webset Enrichments** - Full CRUD operations for enrichments with support for text, URL, and options formats
- **Parameter validation** - Client-side validation for webset creation and search operations with custom entity type support
- **Resource expansion** - Optional expand parameter to include nested resources (e.g., items) in webset responses

#### CLI Enhancements
- **Webset commands** - Complete CLI interface for websets (create, get, list, update, delete, cancel)
- **Webset search commands** - CLI for search operations (create, get, cancel) with wait flag for polling
- **Webset item commands** - CLI for item operations (list, get, delete)
- **Enrichment commands** - Full CLI suite for enrichments (create, get, list, update, delete, cancel)
- **Find similar command** - New CLI command for finding content similar to a URL
- **Improved help output** - Organized command categories with examples for better discoverability
- **File loading support** - Support for @file.json syntax in CLI for loading JSON parameters from files

#### Testing Infrastructure
- **WebsetsCleanupHelper** - Automatic resource cleanup for integration tests to prevent test interference
- **Minitest fail-fast** - Added minitest-fail-fast gem for faster test development workflow
- **Comprehensive integration tests** - Full test coverage for websets, searches, items, and enrichments (536+ tests)
- **Improved test queries** - Updated to use realistic, domain-specific queries instead of generic placeholders
- **VCR improvements** - Better cassette management with :once record mode to prevent unnecessary API calls

#### Infrastructure
- **WebsetsParameterConverter** - Snake_case to camelCase conversion for webset parameters
- **WebsetFormatter** - Output formatting for websets in json/pretty/text formats
- **EnrichmentFormatter** - Output formatting for enrichments with status helper methods
- **WebsetItemFormatter** - Formatting for individual webset items
- **Cursor-based pagination** - Support for cursor-based pagination in webset listing

### Changed
- **Test development workflow** - Updated guidelines for when to run full test suite vs. single tests
- **VCR configuration** - Changed from :new_episodes to :once mode to prevent accidental API token usage
- **Authentication** - Uses x-api-key header (carried forward from 0.3.1)

### Fixed
- **Test isolation** - Improved EXA_API_KEY handling with proper preservation and restoration
- **Test data realism** - Fixed API errors by using realistic queries instead of generic test data
- **CLI integration tests** - Converted to smoke tests with proper API key handling
- **VCR cassette recording** - Fixed debug logging contamination in VCR cassettes
- **Enrichment format support** - Updated to use supported formats (text, url, options) and removed unsupported email/phone formats

## [0.3.1] - 2025-10-28

### Added

#### CLI Features
- **Answer formatter** - New answer formatter module imported into CLI for improved answer output formatting

#### Testing
- **CLI executable tests** - Comprehensive test suite validating CLI executables and their functionality

### Changed
- **Authentication header** - Migrated from Bearer token authentication to x-api-key header for API requests (internal change, no user-facing impact)

### Fixed
- **Gem name conflict** - Resolved conflict with unrelated 'exa' gem to ensure proper gem resolution

## [0.3.0] - 2025-10-20

### Added

#### Answer Endpoint Enhancements
- **Streaming support** - `--stream` flag to stream answers as they're generated
- **System prompt support** - `--system-prompt` flag for custom answer instructions

#### Research CLI Enhancements
- **Model selection** - Updated `research-start` command with model options

#### Get Contents CLI Enhancements
- **Advanced parameters** - Expanded `get-contents` command with additional content extraction options

### Changed
- N/A

### Fixed
- N/A

### Deprecated
- N/A

### Removed
- N/A

### Security
- N/A

## [0.2.0] - 2025-10-19

### Added

#### Advanced Search Features
- **Date range filtering** - Filter search results by publication date and crawl date:
  - `start_published_date` / `end_published_date` - Results published within date range
  - `start_crawl_date` / `end_crawl_date` - Results crawled within date range
- **Text filtering** - Include and exclude results based on text content:
  - `include_text` - Results must contain specified phrase
  - `exclude_text` - Results must not contain specified phrase
- **Full webpage text extraction** - Retrieve and process full page content:
  - Boolean or advanced configuration with `max_characters` and `include_html_tags`
  - Configurable character limits for API cost control
  - Optional HTML tag preservation for LLM compatibility
- **AI-powered summaries** - Generate structured summaries with custom prompts and schemas:
  - Custom summary prompts for tailored LLM instructions
  - JSON schema support for structured output
  - Full customization of summary format and content
- **Context formatting for RAG** - Format results as context strings for LLM retrieval-augmented generation:
  - Automatic context string generation from search results
  - Configurable character limits
- **Subpage crawling** - Extract content from related subpages:
  - Specify number of subpages to crawl
  - Fuzzy text matching for subpage targeting (e.g., "about", "docs", "pricing")
- **Links and image extraction** - Extract URLs and image URLs from results:
  - Configurable count per result
  - Separate image link extraction

#### Parameter Conversion Infrastructure
- **ParameterConverter** - Dedicated service for converting Ruby parameters to API format:
  - Snake_case to camelCase conversion
  - Nested content parameter handling
  - Reusable component for future parameter transformations

#### CLI Enhancements
- Comprehensive date range flags: `--start-published-date`, `--end-published-date`, `--start-crawl-date`, `--end-crawl-date`
- Text filtering flags: `--include-text`, `--exclude-text` (repeatable)
- Content extraction flags:
  - Text: `--text`, `--text-max-characters`, `--include-html-tags`
  - Summary: `--summary`, `--summary-query`, `--summary-schema` (with @file syntax)
  - Context: `--context`, `--context-max-characters`
  - Subpages: `--subpages`, `--subpage-target` (repeatable)
  - Links: `--links`, `--image-links`
- Enhanced help text with organized option categories
- JSON schema file loading with `@filename` syntax

#### Testing
- 9 new comprehensive integration tests covering all search features
- Tests for individual features and multi-feature combinations
- Parameter conversion validation tests

#### Documentation
- Extended README with advanced search examples
- Complete CLI usage documentation for all new flags
- Ruby API examples for all new features
- Usage patterns for combining multiple features

### Changed
- Search command help text reorganized for clarity
- Parameter handling through centralized ParameterConverter

### Fixed
- N/A

### Deprecated
- N/A

### Removed
- N/A

### Security
- N/A

## [0.1.0] - 2025-10-19

### Added

#### API Features
- **Search endpoint** - Full-featured web search with query, type filters, include/exclude domains, and pagination
- **Answer endpoint** - Direct answers for queries
- **Context endpoint** - Code search with language filtering and file type support
- **Get Contents endpoint** - Retrieve full page contents from URLs
- **Research endpoints** - Async research operations:
  - `start_research` - Begin long-running research tasks
  - `get_research` - Check research task status and results
  - `list_research` - List all research tasks

#### Configuration Options
- Multiple configuration methods:
  - Environment variable (`EXA_API_KEY`)
  - Configuration block (`Exa.configure`)
  - Per-request API key flag
- Customizable timeouts and connection options
- Debug logging support

#### CLI Tools (8 commands)
- `exa search` - Execute search queries from command line
- `exa answer` - Get AI-generated answers
- `exa context` - Search code repositories
- `exa contents` - Fetch full page contents
- `exa research start` - Begin async research
- `exa research get` - Check research results
- `exa research list` - List active research tasks
- `exa version` - Display gem version

#### CLI Features
- Multiple output formats (JSON, table, JSONL)
- Structured output support with `--output-schema` flag
- Text rendering for human-readable results
- Proper error messages and exit codes

#### Infrastructure
- Full error hierarchy (Client, Server, Configuration errors)
- HTTP client built on Faraday with:
  - Bearer token authentication
  - JSON request/response handling
  - Configurable timeouts
  - Custom error middleware
  - Debug logging support
- Resource objects (immutable Structs) wrapping API responses
- Comprehensive test suite (339 tests)
- VCR integration for deterministic testing
- WebMock for stubbed HTTP responses

#### Documentation
- Comprehensive README with installation and usage examples
- Inline code documentation following Ruby conventions
- Project architecture guide (CLAUDE.md)
- OpenAPI specification files for reference
- Test helper setup for development

### Fixed
- N/A (initial release)

### Deprecated
- N/A (initial release)

### Removed
- N/A (initial release)

### Security
- API keys filtered from VCR cassettes
- No hardcoded credentials
- Bearer token authentication properly configured
- Dependency security scanning recommended

## Future Releases

- YARD documentation for public API
- GitHub Actions CI/CD pipeline
- Additional language support in CLI examples
