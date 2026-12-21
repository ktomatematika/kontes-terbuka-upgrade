module ContestsHelper
  def panitia_options(long_problem)
    users = User.with_role(:panitia)
                .where.not(id: User.with_role(:marker, long_problem).pluck(:id))
                .order(:username)
    options_for_select(users.pluck(:username, :fullname)
                            .map { |u| ["#{u[0]} (#{u[1]})", u[0]] })
  end

  def show_award
    award = @result.award
    return if award.empty?

    content_tag :h3, "Anda mendapatkan penghargaan #{award.downcase}!"
  end

  def score(user_contest, long_problem)
    user_contest.long_submissions.find { |ls| ls.long_problem_id == long_problem.id }&.score_text || '-'
  end

  def mask_score?(long_problem)
    !@contest.result_released && current_user.has_role?(:marker, long_problem)
  end

  def score_out_of_total(lpr)
    "#{score(@result, lpr)}/#{lpr.max_score} poin"
  end

  def status(short_sub, short_prob)
    return '' if short_sub.nil?
    return 'text-success' if short_sub.answer == short_prob.answer

    'text-danger'
  end

  def contest_rules(contest)
    replacements = { '%name' => contest.name }
    %i[start_time end_time result_time feedback_time].each do |key|
      replacements["%#{key}"] = contest.public_send(key).to_indo
    end
    text = contest.rule.to_s.gsub(Regexp.union(replacements.keys), replacements)
    safe_join(text.split('%1hal1soal', -1).map { |part| markdown_render(part) },
              image_tag('1hal1soal.png', alt: 'Penjelasan 1 soal di 1 halaman', class: 'img-responsive'))
  end

  def create_data_row(data, cell)
    tag.tr { safe_join(data.map { |value| content_tag(cell, value.to_s) }) }
  end

  def percentage(num)
    number_to_percentage(num * 100, precision: 2)
  end

  def average(n)
    n.to_f / @count
  end

  def can_see_summary?
    @long_problems.none? { |problem| mask_score?(problem) }
  end

  def average_mark(submissions)
    submissions.average(:score)&.round(2) || 0
  end
end
