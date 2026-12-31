# frozen_string_literal: true

require "erb"
require "fullbleed-pdf"

class Pass
  include ERB::Util

  def html
    template = File.read(File.join(__dir__, "views/orders/pass.html.erb"), encoding: "UTF-8")
    holder = "Rowan & Ellis"
    group = "Orion"
    guests = 2
    date = "Saturday, January 23, 2027"
    time = "7:30 PM"
    reference = "MO-2718"
    ERB.new(template).result(binding)
  end
end

pdf = Fullbleed::PDF.render(Pass.new.html, max_pages: 1)
File.open(ARGV.fetch(0, "pass.pdf"), File::WRONLY | File::CREAT | File::EXCL | File::BINARY) { |file| file.write(pdf) }
