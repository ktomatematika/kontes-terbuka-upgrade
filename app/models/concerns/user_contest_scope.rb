module UserContestScope
  extend ActiveSupport::Concern

  included do
    scope :short_marks, lambda {
      left_joins(short_submissions: :short_problem).group('user_contests.id')
        .select(<<~SQL.squish)
          user_contests.id, coalesce(sum(case
            when short_submissions.answer = short_problems.answer then short_problems.correct_score
            when short_submissions.answer is null or short_submissions.answer = '' then short_problems.empty_score
            else short_problems.wrong_score end), 0) as short_mark
        SQL
    }

    scope :long_marks, lambda {
      left_joins(:long_submissions).group('user_contests.id')
        .select('user_contests.id, sum(coalesce(long_submissions.score, 0)) as long_mark')
    }

    scope :processed, lambda {
      joins("JOIN (#{UserContest.unscoped.include_marks.to_sql}) marks ON marks.id = user_contests.id")
        .joins(:contest).select(<<~SQL.squish)
          user_contests.*, marks.short_mark, marks.long_mark, marks.total_mark,
          case when marks.total_mark >= gold_cutoff then 'Emas'
               when marks.total_mark >= silver_cutoff then 'Perak'
               when marks.total_mark >= bronze_cutoff then 'Perunggu'
               else '' end as award
        SQL
    }

    scope :include_marks, lambda {
      joins("JOIN (#{UserContest.unscoped.short_marks.to_sql}) short_marks ON short_marks.id = user_contests.id")
        .joins("JOIN (#{UserContest.unscoped.long_marks.to_sql}) long_marks ON long_marks.id = user_contests.id")
        .select('user_contests.*, short_marks.short_mark, long_marks.long_mark, (short_mark + long_mark) as total_mark')
    }
  end
end
