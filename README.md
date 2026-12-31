# Fullbleed PDF for Ruby and Rails

Turn an ERB template into a PDF download or mail attachment. Each gem includes a local
[Fullbleed Print](https://github.com/fullbleed-engine/fullbleed-official/releases/tag/fullbleed-print-v0.3.1)
executable and fonts. HTML and CSS render offline without Chromium, a Rust compiler or an API key.

[View the PDF](https://github.com/fullbleed-engine/fullbleed-ruby/releases/download/v0.1.0/pass.pdf) ·
[Edit the ERB view](examples/views/orders/pass.html.erb) ·
[See the Rails tests](test/rails_test.rb) ·
[Check the builds](https://github.com/fullbleed-engine/fullbleed-ruby/actions/workflows/test.yml)

<a href="https://github.com/fullbleed-engine/fullbleed-ruby/releases/download/v0.1.0/pass.pdf"><img src="examples/pass.png" width="370" alt="A winter sky walk pass for two with a crescent moon above the observatory and a three-stop schedule"></a>

## Install with Bundler

Use Ruby 3.2 or newer and Bundler. Keep your existing default source. Add the
`fullbleed-pdf` line to your Gemfile, scoping the project-hosted source to this gem.

```ruby
source "https://rubygems.org"
gem "fullbleed-pdf", "0.1.0", source: "https://fullbleed-engine.github.io/fullbleed-ruby/"
```

Run `bundle install`. On another machine, use `bundle lock --add-platform x86_64-linux`
or the matching target before committing your lockfile.

| System | Gem platforms |
| --- | --- |
| Linux | `x86_64-linux`, `aarch64-linux` |
| macOS | `arm64-darwin`, `x86_64-darwin` |
| Windows | `x64-mingw-ucrt` |

You can also download an individual gem from the [release](https://github.com/fullbleed-engine/fullbleed-ruby/releases/tag/v0.1.0),
compare its SHA-256 with `SHA256SUMS` and use `gem install --local` with its filename.
The native executables are unsigned. This package is distributed directly by Fullbleed.

## Print a page

Save this as `print.rb` and run `bundle exec ruby print.rb`.

```ruby
require "fullbleed-pdf"

html = "<style>h1 { color: #356a69 }</style><h1>Winter sky walk</h1>"
pdf = Fullbleed::PDF.render(html, max_pages: 1)
File.binwrite("walk.pdf", pdf)
```

For a complete example, [download the editable pass](https://github.com/fullbleed-engine/fullbleed-ruby/releases/download/v0.1.0/observatory-pass.zip).
Extract it, run `bundle install` and `bundle exec ruby pass.rb`, then open `pass.pdf`.
Change the reservation in `pass.rb` or the CSS and inline SVG in `views/orders/pass.html.erb`.
Pass another filename to save your edits separately.

## Send a Rails download

Copy [the view](examples/views/orders/pass.html.erb) to `app/views/orders/pass.html.erb`.
In a controller action, load the order through your authorized scope. Explicitly
render HTML so Rails can serve the result from a PDF route.

```ruby
def pass
  order = current_user.orders.find(params[:id])
  html = render_to_string(
    template: "orders/pass", formats: [:html], layout: false,
    locals: {
      holder: order.name, guests: order.party_size, reference: order.reference,
      group: "Orion", date: "Saturday, January 23, 2027", time: "7:30 PM"
    }
  )
  send_data Fullbleed::PDF.render(html, max_pages: 1),
            filename: "pass.pdf", type: "application/pdf", disposition: "attachment"
end
```

Adapt the model fields and schedule to your event. In an Action Mailer method, use
the same HTML and set the attachment before calling `mail`.

```ruby
attachments["pass.pdf"] = {
  mime_type: "application/pdf",
  content: Fullbleed::PDF.render(html, max_pages: 1)
}
```

The [Rails example test](test/rails_test.rb) exercises both paths with fixture data
and reads the encoded message without sending email.

## Local assets and limits

```ruby
pdf = Fullbleed::PDF.render(
  html, base_dir: Rails.root.join("app", "print"),
  stylesheets: ["pass.css"], fonts: ["brand.ttf"],
  max_pages: 1, timeout: 10
)
```

- `render` returns a binary string. Each call starts one native process and buffers its output.
  Limit concurrent jobs and the size of your inputs. Rendering never downloads the executable.
- Use **trusted templates and assets**. Escape dynamic values. HTML can read local images.
  `base_dir` defaults to the current directory and resolves relative paths. It does not restrict file access.
- Use local CSS and TTF or OTF files. The renderer includes Inter, DM Serif Display and Bebas Neue.
  Use print CSS and static content. JavaScript does not run.
- `max_pages` defaults to 1000 and is checked after layout. `timeout` defaults to 30 seconds.
  Catch `Fullbleed::PDF::RenderTimeout` for timeouts and `Fullbleed::PDF::Error` for other render failures.
  Keep detailed errors in private logs because they can include local paths.
- The 0.1.0 gem packages Fullbleed Print 0.3.1 with engine 2.5.62. The independent
  [mitsuru/fullbleed-ruby](https://github.com/mitsuru/fullbleed-ruby) project explores
  an in-process Rust extension with its own API and build requirements.

## Development

Maintainers need Python 3.10+ and Ruby to package the pinned release archives.
`python script/build.py --platform x86_64-linux` verifies both archive and executable
hashes and builds a gem under `pkg/`. Substitute your platform, install that gem
locally and run `ruby test/pdf_test.rb`. Install `actionmailer` for the Rails tests.
See [the workflow](.github/workflows/test.yml) for exact commands and tested versions.

The package source is built from published gems whose checksums are tracked in
`releases/`. Keep earlier manifests to preserve locked installs.

MIT licensed. Each gem contains the native license and third-party notices in `vendor/`.
