# frozen_string_literal: true

require "digest"
require "json"

spec = Gem.loaded_specs.fetch("fullbleed-pdf")
name = "#{spec.full_name}.gem"
manifest = File.readlines("../releases/v#{spec.version}.sha256").to_h do |line|
  checksum, filename = line.split
  [filename, checksum]
end
abort "package checksum mismatch" unless Digest::SHA256.file(spec.cache_file).hexdigest == manifest.fetch(name)

renderer = JSON.parse(File.read("../script/renderer.json"))
binary = Gem.win_platform? ? "fullbleed-print.exe" : "fullbleed-print"
executable = File.join(spec.full_gem_path, "vendor", binary)
expected = renderer.fetch("platforms").fetch(spec.platform.to_s).fetch("executable")
abort "renderer checksum mismatch" unless Digest::SHA256.file(executable).hexdigest == expected

load File.expand_path("pass.rb")
pdf = File.binread("pass.pdf")
abort "invalid PDF" unless pdf.start_with?("%PDF-") && pdf.rstrip.end_with?("%%EOF")
puts "#{name} on #{RUBY_DESCRIPTION}, pass.pdf SHA256 #{Digest::SHA256.hexdigest(pdf)}"
