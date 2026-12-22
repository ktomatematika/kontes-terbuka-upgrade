# frozen_string_literal: true

class CertificateManager
  attr_reader :user_contest

  def initialize(user_cont)
    @user_contest = user_cont
    @contest = user_cont.contest
    @user = user_cont.user
  end

  def ==(other)
    other.class == CertificateManager && @user_contest == other.user_contest
  end

  def run
    html = ApplicationController.render(template: 'contests/certificate', layout: false,
                                        locals: { entry: @user_contest, contest: @contest })
    send_certificate(@contest.render_pdf(html))
  end

  def send_certificate(pdf_file)
    Mailgun.send_message(@contest, @user, 'certificate', Social.certificate_manager.send_certificate, {}, pdf: pdf_file)
  end
end
