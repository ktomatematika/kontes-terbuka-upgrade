# frozen_string_literal: true

module UsersHelper
  # Four of the methods below are helpers for users#show_history.
  def public_header_contents
    create_data_row %w[Kontes Penghargaan], 'th'
  end

  def public_data_contents
    safe_join(@user_contests.map do |user_cont|
      create_data_row([user_cont.contest, user_cont.award], 'td',
                      { class: 'clickable-row',
                        'data-link' => contest_path(user_cont.contest) },
                      { class: user_cont.award.downcase })
    end)
  end

  def full_header_contents
    create_data_row %w[Kontes Nilai Penghargaan], 'th'
  end

  def full_data_contents
    safe_join(@user_contests.map do |uc|
      create_data_row([uc.contest,
                       "#{uc.total_mark}/#{uc.contest.max_score}",
                       uc.award], 'td',
                      { class: 'clickable-row',
                        'data-link' => contest_path(uc.contest) },
                      { class: uc.award.downcase })
    end)
  end
end
