# frozen_string_literal: true

# KTOM REVIEW 3.6.1 | Calculate results and points
module UserContestScope
  extend ActiveSupport::Concern
  included do
    # Show short marks on model objects. Short marks only
    # Usage: UserContest.short_marks
    scope(:short_marks, lambda {
      left_joins(short_submissions: :short_problem)
        .group(:id)
        .select('user_contests.id as id, coalesce(sum(case when ' \
        'short_submissions.answer = short_problems.answer then short_problems.correct_score ' \
        'when short_submissions.answer is null then short_problems.empty_score ' \
        "when short_submissions.answer = '' then short_problems.empty_score " \
        'else short_problems.wrong_score ' \
        'end), 0) ' \
        'as short_mark')
    })

    # Show long marks on model objects. Long marks only
    scope(:long_marks, lambda {
      left_joins(:long_submissions)
        .group(:id)
        .select('user_contests.id as id, ' \
        'sum(coalesce(long_submissions.score, 0)) as long_mark')
    })

    # Show both short marks and long marks. Short and long marks
    scope(:include_marks, lambda {
      sm = joins("JOIN (#{UserContest.unscoped.short_marks.to_sql}) short_marks ON short_marks.id = user_contests.id")
      short_and_long_marks = sm.joins("JOIN (#{UserContest.unscoped.long_marks.to_sql}) long_marks ON long_marks.id = user_contests.id")
      short_and_long_marks.select(
        ['user_contests.*', 'short_marks.short_mark',
         'long_marks.long_mark', '(short_marks.short_mark + ' \
                   'long_marks.long_mark) as total_mark']
      )
    })

    # Show marks + award (emas/perak/perunggu)
    scope(:processed, lambda {
      included = joins("JOIN (#{UserContest.unscoped.include_marks.to_sql}) marks ON marks.id = user_contests.id")
      included.joins(:contest)
              .select(
        ['user_contests.*',
         'marks.short_mark',
         'marks.long_mark',
         'marks.total_mark',
         "case when marks.total_mark >= gold_cutoff then 'Emas'
               when marks.total_mark >= silver_cutoff then 'Perak'
               when marks.total_mark >= bronze_cutoff then 'Perunggu'
               else '' end as award"]
      )
    })

    # Given a long problem ID, this shows table of user contest id
    # + long problem marks for that long problem.
    scope(:include_long_problem_marks, lambda { |long_problem_id|
      left_joins(:long_submissions)
        .where(long_submissions: { long_problem_id: long_problem_id })
        .select(
          ['user_contests.id as id', 'long_submissions.score as ' \
                     "problem_no_#{long_problem_id}"]
        )
    })

    # Given a feedback question ID, this shows table of user contest id
    # + feedback answer for that feedback question. (INNER JOIN)
    scope(:include_feedback_answers, lambda { |feedback_question_id|
      joins(:feedback_answers)
        .where(feedback_answers: { feedback_question_id: feedback_question_id })
        .select(
          ['user_contests.id as id', 'feedback_answers.answer as ' \
                     "feedback_question_no_#{feedback_question_id}"]
        )
    })

    # Add this scope to filter that has high enough score to get certificates
    scope(:eligible_score, lambda {
      where("total_mark >= #{UserContest::CUTOFF_CERTIFICATE}")
    })
  end
end
