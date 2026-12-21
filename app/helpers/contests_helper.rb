module ContestsHelper
  def panitia_options(long_problem)
    users = User.with_role(:panitia)
                .where.not(id: User.with_role(:marker, long_problem).pluck(:id))
                .order(:username)
    options_for_select(users.pluck(:username, :fullname)
                            .map { |u| ["#{u[0]} (#{u[1]})", u[0]] })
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
end
