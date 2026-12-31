# frozen_string_literal: true

require "open3"
require_relative "version"

module Fullbleed
  module PDF
    class Error < StandardError; end
    class RenderTimeout < Error; end

    # HTML, CSS, images and font paths must all be trusted. The renderer
    # can read local files. base_dir resolves relative paths, it is no sandbox.
    def self.render(html, base_dir: Dir.pwd, stylesheets: [], fonts: [], max_pages: 1000, timeout: 30)
      unless html.is_a?(String) && !html.empty? && html.valid_encoding?
        raise ArgumentError, "expected a nonempty HTML string in a valid encoding"
      end
      unless max_pages.is_a?(Integer) && max_pages.positive?
        raise ArgumentError, "max_pages must be a positive integer"
      end
      unless timeout.is_a?(Numeric) && timeout.real? && timeout.positive? && timeout.to_f.finite?
        raise ArgumentError, "timeout must be a positive number of seconds"
      end

      directory = File.expand_path(base_dir)
      raise ArgumentError, "base_dir must be a directory" unless File.directory?(directory)

      args = ["-", "-", "--max-pages", max_pages.to_s]
      { "--css" => Array(stylesheets), "--font" => Array(fonts) }.each do |flag, paths|
        paths.each { |path| args.push(flag, File.absolute_path(path, directory)) }
      end
      run(html.encode(Encoding::UTF_8).b, args, directory, timeout.to_f)
    end

    def self.executable
      name = Gem.win_platform? ? "fullbleed-print.exe" : "fullbleed-print"
      File.expand_path("../../vendor/#{name}", __dir__)
    end

    def self.run(input, args, directory, timeout)
      Open3.popen3(executable, *args, chdir: directory) do |stdin, stdout, stderr, child|
        [stdin, stdout, stderr].each(&:binmode)
        # Drain both pipes while writing. A full pipe must never stop the timer.
        output = Thread.new { stdout.read }
        errors = Thread.new { stderr.read }
        writer = Thread.new do
          stdin.write(input)
        rescue Errno::EPIPE, Errno::EINVAL
          # The child can exit early with a more useful error on stderr.
        ensure
          stdin.close
        end

        begin
          unless child.join(timeout)
            raise RenderTimeout, "Fullbleed Print timed out after #{timeout} seconds"
          end
        ensure
          if child.alive?
            begin
              Process.kill("KILL", child.pid)
            rescue Errno::ESRCH
              # Process finished between alive? and kill.
            end
          end
          child.join
          [writer, output, errors].each(&:join)
        end

        details = errors.value.byteslice(0, 4096).force_encoding("UTF-8").scrub.strip
        unless child.value.success?
          raise Error, (details.empty? ? "Fullbleed Print exited with #{child.value}" : details)
        end
        pdf = output.value.b
        unless pdf.start_with?("%PDF-") && pdf.rstrip.end_with?("%%EOF")
          raise Error, "Fullbleed Print returned incomplete PDF data"
        end
        pdf
      end
    rescue SystemCallError => e
      raise Error, "Could not run Fullbleed Print (#{e.message})"
    end

    private_class_method :run, :executable
  end
end
