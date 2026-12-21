module ContestsHelper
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
