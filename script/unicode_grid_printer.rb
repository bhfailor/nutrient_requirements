#!/usr/bin/env ruby
# frozen_string_literal: true

require "cgi"
require "net/http"
require "uri"

Row = Struct.new(:x, :y, :character, keyword_init: true)

def print_usage
  warn "Usage: ruby script/unicode_grid_printer.rb GOOGLE_DOC_URL"
end

def published_doc_uri(url)
  uri = URI.parse(url)
  return uri unless uri.host&.include?("docs.google.com")

  uri.path = uri.path.sub(%r{/edit\z}, "/pub")
  params = URI.decode_www_form(uri.query.to_s)
  params.reject! { |key, _value| key == "output" }
  params << ["output", "html"]
  uri.query = URI.encode_www_form(params)
  uri
end

def get_response(uri, redirect_limit: 5)
  response = Net::HTTP.get_response(uri)
  return response unless response.is_a?(Net::HTTPRedirection) && redirect_limit.positive?

  get_response(URI.parse(response.fetch("location")), redirect_limit: redirect_limit - 1)
end

def fetch_document(url)
  response = get_response(published_doc_uri(url))
  raise "Could not retrieve document: HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

  utf8_document(response.body)
end

def utf8_document(document)
  document.to_s.dup.force_encoding(Encoding::UTF_8).encode(
    Encoding::UTF_8,
    invalid: :replace,
    undef: :replace,
    replace: ""
  )
end

def html_to_text(html)
  text = html.gsub(%r{</(?:p|div|tr|li|br)\b[^>]*>}i, "\n")
  text = text.gsub(%r{<[^>]+>}, " ")
  CGI.unescapeHTML(text).gsub(/\u00a0/, " ").squeeze(" \t").strip
end

def html_table_rows(document)
  document.scan(%r{<tr\b[^>]*>(.*?)</tr>}im).map do |row_html|
    row_html.first.scan(%r{<t[dh]\b[^>]*>(.*?)</t[dh]>}im).map do |cell_html|
      html_to_text(cell_html.first)
    end
  end
end

def plain_text_rows(document)
  html_to_text(document).lines.map do |line|
    line.strip.split(/\s+/)
  end
end

def table_rows(document)
  rows = html_table_rows(document)
  return rows if rows.any?

  plain_text_rows(document)
end

def integer_string?(value)
  /\A\d+\z/.match?(value.to_s)
end

def integer_cell_index(cells, ordinal)
  cells.each_with_index.select { |cell, _index| integer_string?(cell) }.dig(ordinal, 1)
end

def row_data(cells)
  normalized_cells = cells.map { |cell| cell.to_s.strip }.reject(&:empty?)
  return if normalized_cells.length < 3
  return if normalized_cells.any? { |cell| cell.downcase.include?("coordinate") }

  x_index = integer_cell_index(normalized_cells, 0)
  y_index = integer_cell_index(normalized_cells, 1)
  return unless x_index && y_index

  character = normalized_cells.each_with_index.find { |_cell, index| index != x_index && index != y_index }&.first
  return if character.nil? || character.empty?

  {
    x: Integer(normalized_cells[x_index], 10),
    y: Integer(normalized_cells[y_index], 10),
    character: character
  }
end

def parse_document(document)
  table_rows(utf8_document(document)).filter_map do |cells|
    data = row_data(cells)
    Row.new(x: data.fetch(:x), y: data.fetch(:y), character: data.fetch(:character)) if data
  end
end

def render_grid(rows)
  return "" if rows.empty?

  max_x = rows.map(&:x).max
  max_y = rows.map(&:y).max
  grid = Array.new(max_y + 1) { Array.new(max_x + 1, " ") }

  rows.each do |row|
    grid[row.y][row.x] = row.character
  end

  grid.reverse.map(&:join).join("\n") + "\n"
end

def print_google_doc_grid(url)
  print render_grid(parse_document(fetch_document(url)))
end

url = ARGV.first

if url.nil? || url.strip.empty?
  print_usage
  exit 1
end

begin
  print_google_doc_grid(url)
rescue URI::InvalidURIError => error
  warn "Invalid URL: #{error.message}"
  exit 1
rescue StandardError => error
  warn error.message
  exit 1
end
