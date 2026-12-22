# frozen_string_literal: true

class TexReader
  SP_START_SEPARATOR = '%%% START Bagian A'
  SP_END_SEPARATOR = '%%% END Bagian A'
  LP_START_SEPARATOR = '%%% START Bagian B'
  LP_END_SEPARATOR = '%%% END Bagian B'

  def initialize(ctst, answers, tex)
    @contest = ctst
    @answers = answers
    # KTOM REVIEW 3.7.2 | Read and compile problem sources
    raise PrivateFiles::Invalid unless tex.is_a?(ActionDispatch::Http::UploadedFile) &&
                                      tex.size.between?(1, 2.megabytes)

    @source = tex.read.force_encoding('UTF-8')
    raise PrivateFiles::Invalid unless @source.valid_encoding? && !@source.include?("\0")
  end

  # KTOM REVIEW 3.7.2
  def run(compile_only: false)
    pdf = compile_tex
    @contest.with_lock do
      insert_problems unless compile_only
      @contest.write_file(:problem_tex, 'soal.tex', 'text/x-tex', @source)
      @contest.write_file(:problem_pdf, 'soal.pdf', 'application/pdf', pdf)
    end
  end

  def insert_problems
    # KTOM REVIEW 3.7.2
    raise PrivateFiles::Invalid unless sp_process.present? || lp_process.present?

    sp_process&.each_with_index do |sp, index|
      ans = @answers[index]
      ans = 0 if ans.nil?
      ShortProblem.create!(contest: @contest, problem_no: (index + 1),
                          statement: sp, answer: ans)
    end

    lp_process&.each_with_index do |lp, index|
      # KTOM REVIEW 3.7.2
      LongProblem.create!(contest: @contest, problem_no: (index + 1),
                         statement: lp)
    end
  end

  def compile_tex
    # KTOM REVIEW 3.7.2
    Dir.mktmpdir do |dir|
      File.binwrite(File.join(dir, 'soal.tex'), @source)
      # Copy logo to be included in the PDF file
      FileUtils.cp(Rails.root.join('app/assets/images/logo-hires.png'), File.join(dir, 'logo.png'))
      env = { 'HOME' => Dir.home, 'PATH' => '/usr/bin:/bin', 'KTOM_TOOLS' => ENV['KTOM_TOOLS'] }
      ok = system(env, '/usr/bin/timeout', '75', '/bin/bash', Rails.root.join('bin/compile-tex').to_s,
                  chdir: dir, unsetenv_others: true, out: File::NULL, err: File::NULL)
      raise PrivateFiles::Invalid unless ok && File.file?(File.join(dir, 'soal.pdf'))

      # KTOM REVIEW 3.7.2
      File.binread(File.join(dir, 'soal.pdf'))
    end
  end

  private def sp_process
    tex_file_process SP_START_SEPARATOR, SP_END_SEPARATOR
  end

  private def lp_process
    tex_file_process LP_START_SEPARATOR, LP_END_SEPARATOR
  end

  private def get_boundaries_from_separator(start_separator, end_separator)
    # KTOM REVIEW 3.7.2
    tex_file = @source
    start_index = tex_file.index(start_separator)
    end_index = tex_file.index(end_separator)

    return nil if start_index.nil? || end_index.nil?

    { start: start_index, end: end_index }
  end

  private def tex_file_process(start_separator, end_separator)
    boundaries = get_boundaries_from_separator(start_separator, end_separator)
    return if boundaries.nil?

    start_index = boundaries[:start]
    end_index = boundaries[:end]

    # KTOM REVIEW 3.7.2
    tex_file = @source
    raise PrivateFiles::Invalid if end_index <= start_index

    tex_string = tex_file[(start_index + start_separator.length)...end_index]
    preprocessed = tex_string.delete("\n").delete("\t").split('\item')

    nest_level = 0
    preprocessed.each_with_object([]) do |item, memo|
      # KTOM REVIEW 3.7.2
      next memo if item.blank?

      nest_level.zero? ? memo << item : memo[-1] += item

      nest_level += 1 if item.include? '\\begin'
      nest_level -= 1 if item.include? '\\end'
      memo
    end
  end

# KTOM REVIEW 3.7.2
end
