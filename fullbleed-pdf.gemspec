# frozen_string_literal: true

require_relative "lib/fullbleed/version"

Gem::Specification.new do |spec|
  spec.name = "fullbleed-pdf"
  spec.version = Fullbleed::PDF::VERSION
  spec.authors = ["Fullbleed contributors"]
  spec.summary = "Render HTML and CSS to PDF in Ruby and Rails with a bundled print engine"
  spec.description = "Send an ERB or Rails view to a local Fullbleed Print process and get PDF bytes for a download, background job or email attachment."
  spec.homepage = "https://github.com/fullbleed-engine/fullbleed-ruby"
  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "bug_tracker_uri" => "#{spec.homepage}/issues",
    "documentation_uri" => "#{spec.homepage}#readme"
  }
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2"
  spec.platform = Gem::Platform.new(ENV.fetch("FULLBLEED_GEM_PLATFORM"))
  spec.files = Dir["lib/**/*.rb", "vendor/fullbleed-print*", "vendor/THIRD_PARTY_LICENSES.md", "vendor/LICENSE", "LICENSE", "README.md"]
  spec.require_paths = ["lib"]
end
