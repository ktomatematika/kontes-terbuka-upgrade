# frozen_string_literal: true

class CertificateManager
  # KTOM REVIEW 3.8.3 | Prepare certificates and backups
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
    # KTOM REVIEW 3.8.3
    html = ApplicationController.render(template: 'contests/certificate', layout: false,
                                        locals: { entry: @user_contest, contest: @contest })
    send_certificate(@contest.render_pdf(html))
  end

  def send_certificate(pdf_file)
    # KTOM REVIEW 3.8.3
    Mailgun.send_message(@contest, @user, 'certificate', Social.certificate_manager.send_certificate, {}, pdf: pdf_file)
  end
end
