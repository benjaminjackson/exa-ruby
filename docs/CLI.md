# CLI Command Reference

Complete reference for the `exa-ai` command-line interface.

## Table of Contents

- [Global Options](#global-options)
- [search](#search)
- [answer](#answer)
- [find-similar (deprecated)](#find-similar-deprecated)
- [context (deprecated)](#context-deprecated)
- [get-contents](#get-contents)
- [search-monitor](#search-monitor)
- [Websets](#websets)
- [Output Formats](#output-formats)

## Global Options

All commands support these options:

- `--api-key KEY` - Override API key from environment
- `--output-format FORMAT` - json, pretty, or text (varies by command)
- `--help, -h` - Show command help
- `exa-ai --version` - Show version
- `exa-ai --help` - Show available commands

## search

Search the web using fast or deep search.

### Basic Usage

```bash
exa-ai search "ruby programming"
exa-ai search "machine learning" --num-results 10
exa-ai search "AI" --type deep
```

### Filtering Options

```bash
# Include specific domains
exa-ai search "tutorials" --include-domains "github.com,dev.to"

# Exclude specific domains
exa-ai search "programming" --exclude-domains "outdated-site.com"

# Combine filters
exa-ai search "Python" \
  --include-domains "github.com" \
  --exclude-domains "reddit.com"
```

### Date Filtering

```bash
# Filter by published date
exa-ai search "AI research" \
  --start-published-date "2025-01-01T00:00:00.000Z" \
  --end-published-date "2025-12-31T23:59:59.999Z"

# Filter by crawl date (deprecated: the API ignores these and returns a warning)
exa-ai search "news" \
  --start-crawl-date "2025-10-01T00:00:00.000Z" \
  --end-crawl-date "2025-10-31T23:59:59.999Z"
```

### Text Filtering (deprecated)

`--include-text` and `--exclude-text` are deprecated. They still work, and matching is approximate (word-level, not exact phrase).

```bash
# Must include phrase
exa-ai search "machine learning" --include-text "neural networks"

# Must exclude phrase
exa-ai search "programming" --exclude-text "paid-partnership"

# Combine inclusion and exclusion
exa-ai search "Python" \
  --include-text "open source" \
  --exclude-text "deprecated"
```

### Content Extraction

```bash
# Extract full webpage text
exa-ai search "Ruby" --text

# With character limit
exa-ai search "AI" --text --text-max-characters 3000

# Include HTML tags in text
exa-ai search "web" --text --include-html-tags

# Generate AI summaries
exa-ai search "climate change" \
  --summary \
  --summary-query "What are the main points?"

# Format as LLM context (deprecated: use --highlights or --text)
exa-ai search "kubernetes" \
  --context \
  --context-max-characters 5000

# Crawl subpages: --subpages is deprecated on search, so send the result URLs to get-contents
exa-ai get-contents "https://ruby-lang.org" \
  --subpages 1 \
  --subpage-target about \
  --subpage-target docs

# Extract links
exa-ai search "web development" \
  --links 3 \
  --image-links 2
```

### Search Decisions

```bash
# Ask typed questions that the API answers from the results (inline JSON or @file)
exa-ai search "Mailgun (https://www.mailgun.com) company" --output-format pretty \
  --decisions '{"questions":{"sells_to_businesses":{"type":"noul","instructions":"Does Mailgun sell mainly to businesses?"}}}'
```

Question names and choice options are sent as given. `pretty` and `text` output show each answer under `Decisions:`, for example `sells_to_businesses: noul 0.87` or `status: acquired (confidence 0.9)`. `json` output keeps the whole `decisions` object.

### Output Options

```bash
# Pretty format (human-readable)
exa-ai search "ruby" --output-format pretty

# JSON format (default)
exa-ai search "ruby" --output-format json
```

### Options Summary

- `QUERY` - Search query (required)
- `--num-results N` - Number of results (default: 10)
- `--type TYPE` - Search type: auto (default), lite, deep-lite, deep. Legacy: fast and instant (use lite), deep-reasoning (use deep), neural (still accepted, not in the spec)
- `--category CAT` - company, publication, news, personal site, people, or financial report. `github` is not in the spec and is rejected
- `--include-domains DOMAINS` - Comma-separated domains
- `--exclude-domains DOMAINS` - Comma-separated domains
- `--start-published-date DATE` - ISO 8601 date string
- `--end-published-date DATE` - ISO 8601 date string
- `--start-crawl-date DATE` - Deprecated. The API ignores it and returns a warning
- `--end-crawl-date DATE` - Deprecated. The API ignores it and returns a warning
- `--include-text TEXT` - Deprecated. Phrase to include (approximate match)
- `--exclude-text TEXT` - Deprecated. Phrase to exclude (approximate match)
- `--text` - Include full webpage text
- `--text-max-characters N` - Limit text length
- `--include-html-tags` - Keep HTML tags in text
- `--summary` - Include AI summary
- `--summary-query QUERY` - Custom summary query
- `--context` - Deprecated. Use `--highlights` or `--text`
- `--context-max-characters N` - Deprecated. Limit context length
- `--subpages N` - Deprecated on search. Use `exa-ai get-contents --subpages`
- `--subpage-target TARGET` - Deprecated on search. Use `exa-ai get-contents --subpage-target`
- `--highlights-num-sentences N` - Deprecated. Use `--highlights-max-characters`
- `--highlights-per-url N` - Deprecated. The API ignores it
- `--livecrawl` - Deprecated. Use `--max-age-hours 0 --livecrawl-timeout 5000`
- `--decisions JSON` - Typed questions the API answers from the results, as inline JSON or `@file`. A missing value, bad JSON or an unreadable file stops the command with exit 1 and no request
- `--links N` - Number of links to extract
- `--image-links N` - Number of image links to extract
- `--output-format FORMAT` - json or pretty
- `--print-request` - Write the JSON request body sent to the API to stderr as one line; the request is still sent. A deprecation warning for each deprecated flag comes before the body; API warnings and error messages come after it. Headers and the API key are never printed
- `--strict` - Stop with an error instead of a warning when a deprecated flag is given. The command prints one `Error:` line per deprecated flag, exits 1, and sends no request. Without a deprecated flag, `--strict` changes nothing
- `--flags-json` - Print every flag this command accepts as a JSON array and exit 0. It needs no API key, sends no request, and wins over every other argument. See "Flag list for wrappers" in the README

Each deprecated flag prints one line on stderr before the request is sent, for example `Warning: --livecrawl is deprecated; use --max-age-hours 0 --livecrawl-timeout 5000`. When a flag has no replacement, the line gives the reason instead; `--include-text` and `--exclude-text` have neither, so their line says only that the flag is deprecated. stdout does not change. With `--strict`, the same lines start with `Error:`, the command exits 1, and no request is sent. `exa-ai get-contents` does the same for its deprecated flags; `exa-ai find-similar` does not warn and does not take `--strict`.

## answer

Generate comprehensive answers to questions with source citations.

### Basic Usage

```bash
exa-ai answer "What is the capital of France?"
exa-ai answer "Latest developments in quantum computing"
```

### With Text Content

```bash
# Include full text from source pages
exa-ai answer "Ruby on Rails best practices" --text
```

### Output Options

```bash
# Pretty format
exa-ai answer "How do I learn machine learning?" --output-format pretty

# JSON format (default)
exa-ai answer "What is AI?" --output-format json
```

### Options Summary

- `QUERY` - Question to answer (required)
- `--text` - Include full text content from sources
- `--output-format FORMAT` - json or pretty (default: json)

### Response Fields

- `answer` - The generated answer
- `citations` - Array of source citations with URLs
- `cost_dollars` - Cost of the request

## find-similar (deprecated)

The API marks `/findSimilar` as deprecated. `exa-ai find-similar` still works. Use `exa-ai search` with a query that describes the source page instead. Its `--start-crawl-date`, `--end-crawl-date`, `--include-text` and `--exclude-text` flags are deprecated as on `search`.

```bash
exa-ai find-similar "https://arxiv.org/abs/2307.06435" --num-results 5
exa-ai find-similar "https://arxiv.org/abs/2307.06435" --highlights --highlights-query "key findings" --links 3
```

`find-similar` takes the same Content Extraction flags as `search`: `--text`, `--text-max-characters`, `--text-verbosity`, `--include-html-tags`, `--summary`, `--summary-query`, `--summary-schema`, `--context`, `--context-max-characters`, `--subpages`, `--subpage-target`, `--links`, `--image-links`, `--highlights`, `--highlights-max-characters`, `--highlights-num-sentences`, `--highlights-per-url`, `--highlights-query`, `--livecrawl`, `--livecrawl-timeout`, `--max-age-hours` and `--snapshot-as-of`. They go under `contents` in the request. `--highlights-query` and the other `--highlights-*` flags have an effect only with `--highlights`. The search-only flags, such as `--type` and `--output-schema`, are not available.

## context (deprecated)

`/context` is not in the Exa API spec. `exa-ai context` still works, but no replacement is named. For code lookup, use `exa-ai search`.

Find relevant code snippets and documentation from repositories.

### Basic Usage

```bash
exa-ai context "authentication with JWT"
exa-ai context "React hooks"
exa-ai context "async/await patterns"
```

### Token Allocation

```bash
# Fixed token count
exa-ai context "React hooks" --tokens-num 5000

# Dynamic allocation (default)
exa-ai context "authentication" --tokens-num dynamic
```

### Output Options

```bash
# Text format
exa-ai context "async/await" --output-format text

# JSON format (default)
exa-ai context "authentication" --output-format json
```

### Options Summary

- `QUERY` - Search query (required)
- `--tokens-num NUM` - Token allocation: integer or "dynamic" (default: dynamic)
- `--output-format FORMAT` - json or text (default: json)

## get-contents

Retrieve full text content from web pages.

### Single Page

```bash
exa-ai get-contents "https://example.com/article"
```

### Multiple Pages

```bash
# Several URLs, each a separate argument
exa-ai get-contents https://site1.com https://site2.com https://site3.com
```

### With Options

```bash
# Include full text
exa-ai get-contents "https://example.com" --text

# Include highlighted sections
exa-ai get-contents "https://example.com" --highlights

# Include summary
exa-ai get-contents "https://example.com" --summary

# Combine options
exa-ai get-contents url1 url2 \
  --text \
  --highlights \
  --summary
```

### Output Options

```bash
# Pretty format
exa-ai get-contents "https://example.com" --output-format pretty

# JSON format (default)
exa-ai get-contents "https://example.com" --output-format json
```

### Options Summary

- `URL ...` - One or more URLs, as separate arguments (required unless `--ids` is given). `URL1,URL2` in one argument also works when each URL starts with `http://` or `https://`. A comma inside a URL stays part of that URL
- `--text` - Include full text content
- `--highlights` - Include highlighted sections
- `--summary` - Include summary
- `--context` - Deprecated. Use `--highlights` or `--text`
- `--output-format FORMAT` - json or pretty (default: json)
- `--print-request` - Write the JSON request body sent to the API to stderr as one line; the request is still sent. A deprecation warning for each deprecated flag comes before the body; API warnings and error messages come after it. Headers and the API key are never printed
- `--strict` - Stop with an error instead of a warning when a deprecated flag is given. The command prints one `Error:` line per deprecated flag, exits 1, and sends no request. Without a deprecated flag, `--strict` changes nothing
- `--flags-json` - Print every flag this command accepts as a JSON array and exit 0. It needs no API key, sends no request, and wins over every other argument. See "Flag list for wrappers" in the README


## search-monitor

Search monitors run an Exa search on a schedule and post new results to a webhook (the `/monitors` API). They are a different product from Websets monitors (`exa-ai monitor-*`). Each command has its own executable, `exa-ai-search-monitor-<command>`, and `exa-ai search-monitor-<command>` runs the same thing. All take `--api-key`, `--output-format json|pretty|text|toon` and `--help`.

| Command | Arguments and options |
|---|---|
| `search-monitor-create` | `--query TEXT` and `--webhook-url URL` (required); `--period 1d`, `--name`, `--num-results`, `--include-domains a,b`, `--exclude-domains a,b`, `--webhook-events a,b`, `--output-schema JSON\|@file`, `--metadata JSON\|@file` |
| `search-monitor-list` | `--status`, `--name`, `--limit`, `--cursor` |
| `search-monitor-get` | `ID` |
| `search-monitor-update` | `ID`; `--name`, `--status active\|paused`, `--query`, `--period`, `--remove-trigger`, `--webhook-url`, `--webhook-events`, `--output-schema`, `--metadata` |
| `search-monitor-delete` | `ID` |
| `search-monitor-trigger` | `ID` (runs the monitor now) |
| `search-monitor-batch` | `--action delete\|pause\|unpause` (required); filter `--status`, `--name`, `--metadata JSON`; `--limit`; `--execute` |
| `search-monitor-runs-list` | `MONITOR_ID`; `--limit`, `--cursor` |
| `search-monitor-runs-get` | `MONITOR_ID RUN_ID` |

Without `--period`, a monitor runs only when you call `search-monitor-trigger`. The create response holds the webhook secret, which the API returns only once. `search-monitor-batch` is a dry run unless you pass `--execute`.

```bash
exa-ai-search-monitor-create --query "AI/ML infrastructure startups with Series A funding" \
  --webhook-url https://your-app.example/webhooks/exa --period 1d --output-format pretty
exa-ai-search-monitor-batch --action pause --status active            # dry run
exa-ai-search-monitor-batch --action pause --status active --execute  # apply
```

## Websets

Websets are datasets of companies, people, articles or other entities that Exa finds, checks against your criteria and enriches (the `/websets/v0/` API). Each command has its own executable, `exa-ai-<command>`, and `exa-ai <command>` runs the same thing. All take `--api-key`, `--output-format json|pretty|text` and `--help`. JSON options also take `@file.json`.

A flag with no value, or with another flag or `-h` as its value, stops the command with one `Error: <flag>` line, exit 1 and no request. A flag in an ID position, such as `exa-ai webset-get --bogus`, stops with `Unknown option: --bogus`.

| Command | Arguments and options |
|---|---|
| `webset-create` | `--search JSON` or `--import ID` (both optional, not together); `--enrichments JSON`, `--exclude JSON`, `--external-id ID`, `--title TITLE`, `--metadata JSON`, `--wait` |
| `webset-list` | `--limit N`, `--cursor CURSOR`, `--search TEXT` (2 to 50 characters; matches ID, external ID or title) |
| `webset-get` | `WEBSET_ID` |
| `webset-update` | `WEBSET_ID`; `--title TITLE`, `--metadata JSON` |
| `webset-delete` | `WEBSET_ID`; `--force` |
| `webset-cancel` | `WEBSET_ID` |
| `webset-search-create` | `WEBSET_ID`; `--query QUERY` and `--count N` (required); `--entity TYPE`, `--entity-description TEXT`, `--criteria JSON`, `--exclude JSON`, `--scope JSON`, `--max-people-per-company N` (at least 1; for person searches), `--recall`, `--behavior override\|append`, `--metadata JSON` |
| `webset-search-get` | `WEBSET_ID SEARCH_ID` |
| `webset-search-cancel` | `WEBSET_ID SEARCH_ID` |
| `webset-item-list` | `WEBSET_ID`; `--limit N`, `--cursor CURSOR` |
| `webset-item-get` | `WEBSET_ID ITEM_ID` |
| `webset-item-delete` | `WEBSET_ID ITEM_ID` |
| `enrichment-create` | `WEBSET_ID`; `--description TEXT` and `--format TYPE` (required); `--options JSON`, `--metadata JSON`, `--wait` |
| `enrichment-list` | `WEBSET_ID` |
| `enrichment-get` | `WEBSET_ID ENRICHMENT_ID` |
| `enrichment-update` | `WEBSET_ID ENRICHMENT_ID`; `--description TEXT`, `--format TYPE`, `--options JSON`, `--metadata JSON` |
| `enrichment-delete` | `WEBSET_ID ENRICHMENT_ID`; `--force` |
| `enrichment-cancel` | `WEBSET_ID ENRICHMENT_ID` |
| `import-create` | `FILE`; `--count N`, `--title TEXT`, `--format TYPE`, `--entity-type TYPE`, `--entity-description TEXT`, `--csv-identifier N`, `--metadata JSON`, `--quiet` |
| `import-list` | none |
| `import-get` | `IMPORT_ID` |
| `import-update` | `IMPORT_ID`; `--title TEXT`, `--metadata JSON` |
| `import-delete` | `IMPORT_ID` |
| `monitor-create` | `WEBSET_ID`; `--cron EXPR`, `--timezone TZ` and `--count N` (required); `--query TEXT` (default: the last search query), `--behavior-mode override\|append`, `--behavior-type search` (the only type, and the default) |
| `monitor-list` | `--limit N`, `--cursor CURSOR` |
| `monitor-get` | `MONITOR_ID` |
| `monitor-update` | `MONITOR_ID`; `--status enabled\|disabled`, `--cron EXPR`, `--timezone TZ`; `--count N`, `--query TEXT`, `--behavior-mode override\|append`, `--behavior-type search` (to change the search, give both `--query` and `--count`: the API replaces the whole behavior) |
| `monitor-delete` | `MONITOR_ID` |
| `monitor-runs-list` | `MONITOR_ID`; `--limit N`, `--cursor CURSOR` |
| `monitor-runs-get` | `MONITOR_ID RUN_ID` |

The `monitor-*` commands manage Websets monitors: a cron schedule that runs a new search on one webset. They are not the `search-monitor-*` commands, which call the separate search monitors API and post results to a webhook. A webset's JSON output includes `dashboardUrl`, a link to the webset in the Exa dashboard.

```bash
exa-ai webset-create --search '{"query":"Seed-stage climate tech companies in Europe","count":10}' --wait
exa-ai webset-search-create WEBSET_ID --query "CTOs at Series A AI infrastructure startups" \
  --count 20 --entity person --max-people-per-company 1
exa-ai monitor-create WEBSET_ID --cron "0 9 * * 1" --timezone "America/New_York" \
  --query "New Series A AI infrastructure startups" --count 10
exa-ai monitor-update MONITOR_ID --status disabled
```

## Output Formats

### JSON Format

Default output format returns structured JSON:

```bash
exa-ai search "ruby" --output-format json
# Returns: {"results": [...], "cost_dollars": ...}
```

### Pretty Format

Human-readable format with formatted titles and URLs:

```bash
exa-ai search "ruby" --output-format pretty
# Returns nicely formatted output for terminal display
```

### Text Format

Plain text output (available for context command):

```bash
exa-ai context "React" --output-format text
# Returns plain text output
```
