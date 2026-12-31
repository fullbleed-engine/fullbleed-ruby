# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require "pathname"
require "fullbleed-pdf"

class PDFTest < Minitest::Test
  PDF = Fullbleed::PDF
  HTML = "<h1>Crème brûlée &amp; café</h1>"
  TWO = "<p>One</p><p style='page-break-before: always'>Two</p>"

  def test_binary_output
    doc = PDF.render(HTML)
    assert_equal Encoding::BINARY, doc.encoding
    assert doc.start_with?("%PDF-")
    assert doc.rstrip.end_with?("%%EOF")
    assert_equal doc, PDF.render(HTML)
  end

  def test_parallel_large_input
    text = "<!--#{"x" * 200_000}-->" + HTML
    outputs = Array.new(3) { Thread.new { PDF.render(text) } }.map(&:value)
    assert_equal 1, outputs.uniq.size
  end

  def test_page_limits
    error = assert_raises(PDF::Error) { PDF.render(TWO, max_pages: 1) }
    assert_match(/2 pages/, error.message)
    assert PDF.render(TWO, max_pages: 2).start_with?("%PDF-")
  end

  def test_asset_paths_and_cwd
    original = Dir.pwd
    Dir.mktmpdir do |dir|
      path = Pathname("body & cover.css")
      File.write(File.join(dir, path), "h1 {color: red}")
      refute_equal PDF.render(HTML), PDF.render(HTML, base_dir: Pathname(dir), stylesheets: [path])
      assert_raises(PDF::Error) { PDF.render(HTML, base_dir: dir, fonts: ["missing.ttf"]) }
      assert_raises(PDF::Error) { PDF.render(HTML, base_dir: dir, stylesheets: ["missing.css"]) }
      assert_equal [path.to_s], Dir.children(dir)
    end
    assert_equal original, Dir.pwd
  end

  def test_timeout_and_recovery
    assert_raises(PDF::RenderTimeout) { PDF.render(HTML * 500, timeout: 0.000001) }
    assert PDF.render(HTML).start_with?("%PDF-")
  end

  def test_validation
    [nil, "", "\xFF".dup.force_encoding("UTF-8")].each do |input|
      assert_raises(ArgumentError) { PDF.render(input) }
    end
    [0, -1, 1.5, "2"].each { |n| assert_raises(ArgumentError) { PDF.render(HTML, max_pages: n) } }
    [0, nil, Float::INFINITY].each { |t| assert_raises(ArgumentError) { PDF.render(HTML, timeout: t) } }
    assert_raises(ArgumentError) { PDF.render(HTML, base_dir: "no-such-directory") }
  end
end
