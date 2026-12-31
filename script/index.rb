# frozen_string_literal: true

require "compact_index"
require "digest"
require "fileutils"
require "rubygems/package"

# Run in an empty directory containing gems/*.gem, after gem generate_index.
name = "fullbleed-pdf"
versions = Dir.glob("gems/*.gem").sort.map do |path|
  spec = Gem::Package.new(path).spec
  abort "unexpected package #{path}" unless spec.name == name && spec.runtime_dependencies.empty?
  CompactIndex::GemVersion.new(
    spec.version.to_s, spec.platform.to_s, Digest::SHA256.file(path).hexdigest,
    nil, nil, spec.required_ruby_version.to_s, spec.required_rubygems_version.to_s
  )
end
abort "missing gems" if versions.empty?
versions.sort_by! { |version| [Gem::Version.new(version.number), version.platform] }

FileUtils.mkdir_p("info")
File.binwrite("names", CompactIndex.names([name]))
info = CompactIndex.info(versions)
File.binwrite("info/#{name}", info)
versions.last.info_checksum = Digest::MD5.hexdigest(info)
CompactIndex::VersionsFile.new("versions").create([CompactIndex::Gem.new(name, versions)])
File.binwrite("index.html", File.binread(File.join(__dir__, "index.html")))
