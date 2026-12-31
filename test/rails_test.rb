# frozen_string_literal: true

require "minitest/autorun"
require "action_controller"
require "action_mailer"
require "rack/mock"
require "fullbleed-pdf"

class OrdersController < ActionController::Base
  self.view_paths = [File.expand_path("../examples/views", __dir__)]

  def pass
    html = render_to_string(template: "orders/pass", formats: [:html], layout: false,
                            locals: PassMailer::ORDER)
    send_data Fullbleed::PDF.render(html, max_pages: 1),
              filename: "pass.pdf", type: "application/pdf", disposition: "attachment"
  end
end

class PassMailer < ActionMailer::Base
  self.view_paths = OrdersController.view_paths
  ORDER = { holder: "Rowan & Ellis", group: "Orion", guests: 2,
            date: "Saturday, January 23, 2027", time: "7:30 PM", reference: "MO-2718" }.freeze

  def confirmation
    html = render_to_string(template: "orders/pass", formats: [:html], layout: false, locals: ORDER)
    attachments["pass.pdf"] = { mime_type: "application/pdf", content: Fullbleed::PDF.render(html, max_pages: 1) }
    mail(to: "guest@example.org", from: "lodge@example.org", subject: "Your pass", body: "See attached pass.")
  end
end

class RailsTest < Minitest::Test
  def test_pdf_response_matches_encoded_mail_attachment
    request = Rack::MockRequest.new(OrdersController.action(:pass))
    response = request.get("/orders/pass.pdf", "HTTP_ACCEPT" => "application/pdf")
    assert_equal 200, response.status
    assert_equal "application/pdf", response.media_type
    assert_match(/attachment.*pass\.pdf/, response["Content-Disposition"])
    assert response.body.start_with?("%PDF-")

    # Exercise the actual wire encoding, without delivering a message.
    mail = Mail.read_from_string(PassMailer.confirmation.message.encoded)
    attachment = mail.attachments.fetch(0)
    assert_equal "application/pdf", attachment.mime_type
    assert_equal "pass.pdf", attachment.filename
    assert_equal response.body.b, attachment.decoded.b
    assert_equal File.binread(ENV.fetch("PASS_PDF")), response.body.b if ENV["PASS_PDF"]
  end

  def test_html_escaping
    html = OrdersController.new.render_to_string(
      template: "orders/pass", formats: [:html], layout: false,
      locals: PassMailer::ORDER.merge(holder: "<tag> & Pat")
    )
    assert_includes html, "&lt;tag&gt; &amp; Pat"
    refute_includes html, "<tag>"
  end
end
