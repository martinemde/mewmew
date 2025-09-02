#!/usr/bin/env ruby
# frozen_string_literal: true

begin
  require "thor"
rescue LoadError
  warn "This example requires the 'thor' gem. Install with: gem install thor"
  exit 1
end

require "net/http"
require "json"
require "uri"

# Load mewmew for MCP integration
$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))
require "mewmew"

class McuCli < Thor
  include Mewmew

  # MCP command is automatically added when Mewmew is included!
  # You can optionally customize it: add_mcp_command(name: "mcu_cli", version: "1.0.0")
  desc "lookup [QUERY]", "Lookup a movie/comic item on Wikipedia and print a summary"
  method_option :lang, type: :string, default: "en", desc: "Wikipedia language code"
  def lookup(query = nil)
    lang = options[:lang]
    normalized_query = normalize_query(query)
    title = find_best_title(normalized_query, lang) || normalized_query
    summary = fetch_summary(title, lang)

    if summary && !summary.strip.empty?
      say "Title: #{title}", :green
      say summary
    else
      say "No summary found for '#{query}'.", :red
    end
  end

  desc "hammer", "Show info about Thor's hammer (Mjolnir) a.k.a. 'Mew Mew'"
  method_option :lang, type: :string, default: "en", desc: "Wikipedia language code"
  def hammer
    lookup("Mjolnir")
  end

  no_commands do
    def normalize_query(q)
      return "Mjolnir" if q.nil? || q.strip.empty?
      key = q.to_s.strip.downcase
      case key
      when "mew mew", "meow meow", "mewmew", "meowmeow", "thor's hammer", "thors hammer"
        "Mjolnir"
      when "mjolnir", "mjölner", "mjöllnir", "mjolnir (comics)", "mjölnir"
        "Mjolnir"
      else
        q
      end
    end

    def find_best_title(query, lang)
      # Use MediaWiki opensearch to find the closest matching title
      uri = URI("https://#{lang}.wikipedia.org/w/api.php")
      uri.query = URI.encode_www_form(
        action: "opensearch",
        format: "json",
        search: query,
        limit: 5,
        namespace: 0
      )
      data = fetch_json(uri)
      return nil unless data.is_a?(Array) && data[1].is_a?(Array) && data[1].any?

      titles = data[1]
      descriptions = data[2] || []

      ranked = titles.each_with_index.sort_by do |title, i|
        desc = descriptions[i].to_s.downcase
        score = 0
        score -= i # earlier results get higher priority
        score += 3 if title.downcase.include?("mjolnir") || title.downcase.include?("mjölnir")
        score += 2 if desc.include?("marvel")
        score += 1 if desc.include?("thor")
        -score
      end

      ranked.first&.first
    rescue StandardError
      nil
    end

    def fetch_summary(title, lang)
      # Use REST summary endpoint which follows redirects and returns plaintext extract
      # IMPORTANT: Title is a PATH segment, not a query param. Spaces should be underscores, not '+'.
      slug = title.to_s.strip.tr(" ", "_")
      uri = URI("https://#{lang}.wikipedia.org/api/rest_v1/page/summary/#{slug}")
      data = fetch_json(uri)
      data && (data["extract"] || data["description"])
    rescue StandardError
      nil
    end

    def fetch_json(uri)
      response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https") do |http|
        req = Net::HTTP::Get.new(uri)
        req["User-Agent"] = "mewmew-example-cli/1.0 (https://github.com/martinemde/mewmew)"
        http.request(req)
      end
      return nil unless response.is_a?(Net::HTTPSuccess)
      JSON.parse(response.body)
    end
  end

  def self.exit_on_failure?
    true
  end
end

McuCli.start(ARGV)
