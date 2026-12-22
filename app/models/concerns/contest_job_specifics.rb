# frozen_string_literal: true

module ContestJobSpecifics
  extend ActiveSupport::Concern

  # KTOM REVIEW 3.8.1 | Schedule contest work
  def award_points
    with_lock do
      user_contests.processed.each do |uc|
        records = PointTransaction.where(user_id: uc.user_id)
        next if records.exists?(description: to_s) || records.where('description LIKE ?', "% [#{id}]").exists?

        # KTOM REVIEW 3.8.1
        records.create!(description: "#{self} [#{id}]", point: uc.contest_points)
      end
    end
  end

  def purge_panitia
    panitia_roles = %i[panitia admin]

    # KTOM REVIEW 3.8.1
    user_contests.where(user_id: User.joins(:roles)
                                     .merge(Role.global.where(name: panitia_roles)).select(:id))
                 .destroy_all
  end

  def send_most_answers
    answers = short_problems.order(:problem_no).map do |sp|
      "No. #{sp.problem_no}: #{sp.most_answer.map(&:answer)}"
    end.join("\n")

    # KTOM REVIEW 3.8.1
    User.joins(:roles).merge(Role.global.where(name: 'problem_admin')).where(enabled: true).each do |user|
      Mailgun.send_message(self, user, 'answers',
                           { 'subject' => 'Jawaban Terbanyak',
                             'text' => 'Berikut ini jawaban terbanyak di kontes ' \
                                       'ini, mohon dibandingkan dan dicek ulang ' \
                                       "bila jawaban aslinya beda.\n" + '#{answers}' },
                           { 'answers' => answers })
    end
  end

  def check_submissions
    # KTOM REVIEW 3.8.1
    long_submissions.joins(:submission_pages).distinct.find_each do |ls|
      next if ls.submission_pages.all? { |sp| sp.path.file? }

      data = Social.contest_job_specifics.check_submissions
      Mailgun.send_message(self, ls.user_contest.user, "missing-#{ls.id}", data,
                                        { 'ls.long_problem.problem_no' => ls.long_problem.problem_no,
                                          '(end_time + 1.day).to_indo' => (end_time + 1.day).to_indo })
    end
  end

  # TODO
  def check_veteran
    user_contests.each do |uc|
      u = uc.user
      # KTOM REVIEW 3.8.1
      next if u.global_role? :veteran

      # TODO: use `#count`
      gold = u.user_contests.include_marks.joins(:contest).where(contests: { result_released: true }).select do |user_contest|
        user_contest.total_mark >= user_contest.contest.gold_cutoff
      end.length
      next unless gold >= 3

      u.add_role :veteran
      data = Social.contest_job_specifics.check_veteran
      # KTOM REVIEW 3.8.1
      Mailgun.send_message(self, u, 'veteran', data)
    end
  end

  def send_certificates
    return unless feedback_questions.exists?

    full_feedback_user_contests.eligible_score.includes(:user).each do |uc|
      next if uc.certificate_sent? || !uc.user.enabled? || uc.user.verification.present?

      CertificateManager.new(uc).run
      # KTOM REVIEW 3.8.1
      uc.update!(certificate_sent: true)
    end
  end
end
