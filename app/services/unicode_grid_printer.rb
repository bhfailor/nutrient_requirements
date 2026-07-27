require "cgi"
require "net/http"
require "uri"

class UnicodeGridPrinter
  Row = Data.define(:x, :y, :character)

  class << self
    def print_from_google_doc(url, output: $stdout)
      new(url).print(output: output)
    end
  end

  def initialize(url)
    @url = url
  end

  def print(output: $stdout)
    output.print(render)
  end

  def render
    self.class.render(self.class.parse(fetch))
  end

  def self.render(rows)
    return "" if rows.empty?

    max_x = rows.map(&:x).max
    max_y = rows.map(&:y).max
    grid = Array.new(max_y + 1) { Array.new(max_x + 1, " ") }

    rows.each do |row|
      grid[row.y][row.x] = row.character
    end

    grid.reverse.map(&:join).join("\n") + "\n"
  end

  def self.parse(document)
    table_rows(utf8_document(document)).filter_map do |cells|
      data = row_data(cells)
      Row.new(x: data.fetch(:x), y: data.fetch(:y), character: data.fetch(:character)) if data
    end
  end

  def self.table_rows(document)
    rows = html_table_rows(document)
    return rows if rows.any?

    plain_text_rows(document)
  end

  def self.html_table_rows(document)
    document.scan(%r{<tr\b[^>]*>(.*?)</tr>}im).map do |row_html|
      row_html.first.scan(%r{<t[dh]\b[^>]*>(.*?)</t[dh]>}im).map do |cell_html|
        html_to_text(cell_html.first)
      end
    end
  end

  def self.plain_text_rows(document)
    html_to_text(document).lines.map do |line|
      line.strip.split(/\s+/)
    end
  end

  def self.row_data(cells)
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

  def self.integer_cell_index(cells, ordinal)
    cells.each_with_index.select { |cell, _index| integer_string?(cell) }.dig(ordinal, 1)
  end

  def self.integer_string?(value)
    /\A\d+\z/.match?(value.to_s)
  end

  def self.html_to_text(html)
    text = html.gsub(%r{</(?:p|div|tr|li|br)\b[^>]*>}i, "\n")
    text = text.gsub(%r{<[^>]+>}, " ")
    CGI.unescapeHTML(text).gsub(/\u00a0/, " ").squeeze(" \t").strip
  end

  def self.utf8_document(document)
    document.to_s.dup.force_encoding(Encoding::UTF_8)
  end

  private

  attr_reader :url

  def fetch
    response = get_response(published_doc_uri)
    raise ArgumentError, "Could not retrieve document: HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    self.class.utf8_document(response.body)
  end

  def get_response(uri, redirect_limit: 5)
    response = Net::HTTP.get_response(uri)
    return response unless response.is_a?(Net::HTTPRedirection) && redirect_limit.positive?

    get_response(URI.parse(response.fetch("location")), redirect_limit: redirect_limit - 1)
  end

  def published_doc_uri
    uri = URI.parse(url)
    return uri unless uri.host&.include?("docs.google.com")

    uri.path = uri.path.sub(%r{/edit\z}, "/pub")
    params = URI.decode_www_form(uri.query.to_s)
    params.reject! { |key, _value| key == "output" }
    params << ["output", "html"]
    uri.query = URI.encode_www_form(params)
    uri
  end
end
