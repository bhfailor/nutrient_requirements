require "test_helper"

class UnicodeGridPrinterTest < ActiveSupport::TestCase
  test "parses published google doc table html" do
    html = <<~HTML
      <table>
        <tr><td>x-coordinate</td><td>Character</td><td>y-coordinate</td></tr>
        <tr><td>0</td><td>A</td><td>0</td></tr>
        <tr><td>2</td><td>&#9608;</td><td>1</td></tr>
        <tr><td>1</td><td>B</td><td>0</td></tr>
      </table>
    HTML

    rows = UnicodeGridPrinter.parse(html)

    assert_equal [
      UnicodeGridPrinter::Row.new(x: 0, y: 0, character: "A"),
      UnicodeGridPrinter::Row.new(x: 2, y: 1, character: "█"),
      UnicodeGridPrinter::Row.new(x: 1, y: 0, character: "B")
    ], rows
  end

  test "renders sparse grid with spaces" do
    rows = [
      UnicodeGridPrinter::Row.new(x: 0, y: 0, character: "A"),
      UnicodeGridPrinter::Row.new(x: 2, y: 0, character: "C"),
      UnicodeGridPrinter::Row.new(x: 1, y: 1, character: "B")
    ]

    assert_equal " B \nA C\n", UnicodeGridPrinter.render(rows)
  end

  test "parses plain text export with y coordinate zero on the bottom" do
    text = <<~TEXT
      x-coordinate Character y-coordinate
      0 X 0
      1 Y 0
      0 Z 1
    TEXT

    assert_equal "Z \nXY\n", UnicodeGridPrinter.render(UnicodeGridPrinter.parse(text))
  end

  test "parses binary encoded document bodies" do
    html = +"<table><tr><td>x-coordinate</td><td>Character</td><td>y-coordinate</td></tr><tr><td>0</td><td>&#9608;</td><td>0</td></tr></table>"
    html.force_encoding(Encoding::ASCII_8BIT)

    assert_equal "█\n", UnicodeGridPrinter.render(UnicodeGridPrinter.parse(html))
  end
end
