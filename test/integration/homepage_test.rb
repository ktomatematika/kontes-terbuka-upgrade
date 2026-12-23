# KTOM REVIEW 5.5.2 | Check guest pages
require 'test_helper'
require_relative '../support/account_examples'

class HomepageTest < ActionDispatch::IntegrationTest
  include AccountExamples

  setup do
    host! 'localhost'
    travel_to Time.utc(2026, 12, 1, 2, 5)
  end

  def contest(name, start, finish, feedback = finish + 2.hours)
    Contest.create!(name: name, start_time: start, end_time: finish,
                    result_time: finish + 1.hour, feedback_time: feedback)
  end

  def login(user = member, redirect = nil)
    post login_users_path, params: { username: user.username, password: 'test-password', redirect: redirect }
    assert_redirected_to redirect || root_path
  end

  test 'welcome keeps the original content and both account entry points without contests' do
    get root_path
    assert_response :ok
    assert_select 'body[no-nav]'
    assert_select 'header.teaser h1', text: 'KTO Matematika'
    assert_select '#features h3', count: 6
    assert_select '#testimonies blockquote', count: 3
    assert_select 'a[href=?]', register_users_path, count: 2
    assert_select 'a[href=?]', login_users_path, count: 2
    assert_select '#welcome-next-contest', count: 0
    assert_select 'script[src^="http"]', count: 0
  end

  test 'announcement uses earliest end and Jakarta local dates and escapes names' do
    contest('Later', Time.current, 6.hours.from_now)
    first = contest('<b>KTOM</b>', 1.hour.from_now, 2.hours.from_now)
    get root_path
    assert_select '#welcome-next-contest', /10:05 WIB/
    assert_select '#welcome-next-contest b', count: 0
    assert_equal first, Contest.next_contest
    travel_to first.start_time
    get root_path
    assert_select '#welcome-next-contest', /KONTES SUDAH DIMULAI/
    travel_to first.end_time
    assert_equal 'Later', Contest.next_contest.name
  end

  test 'home aliases require authentication and root sends members to their dashboard' do
    paths = %w[/home /rumah /utama]
    paths.each do |path|
      get path
      assert_redirected_to login_users_path(redirect: path)
    end
    user = member
    login(user)
    # KTOM REVIEW 5.5.2 | Only the original index action redirects members
    get root_path
    assert_redirected_to home_path
    get sign_users_path
    assert_response :ok
    assert_select '#login form'
    assert_select '#register form'
    paths.each do |path|
      get path
      assert_response :ok
      assert_select '#greeting h1', text: "Halo, #{user}"
      assert_select '#next-contest-name', /Tunggu kontes/
      assert_select '#home-btn-daftar', count: 0
      assert_select 'a[href=?]', user_path(user)
    end
    delete logout_users_path
    follow_redirect!
    assert_select 'header.teaser'
  end

  test 'feedback wins only when earlier, exact deadlines are excluded and recent history stops at eight' do
    old = contest('Previous', 5.hours.ago, 2.hours.ago, 1.hour.from_now)
    fresh = contest('Next', Time.current, 2.hours.from_now)
    assert_equal old, Contest.next_important_contest
    old.update!(feedback_time: fresh.end_time)
    assert_equal fresh, Contest.next_important_contest
    login
    travel_to fresh.end_time
    assert_nil Contest.next_contest
    assert_equal fresh, Contest.next_important_contest
    get home_path
    assert_select '#prev-contests h5', count: 1
    travel_to fresh.feedback_time
    assert_nil Contest.next_important_contest
    9.times { |i| contest("Old #{i}", (i+3).days.ago, (i+2).days.ago) }
    get home_path
    assert_select '#prev-contests h5 a', count: 8
    assert_equal ['Next', 'Previous'] + (0..5).map { |i| "Old #{i}" }, css_select('#prev-contests h5 a').map(&:text)
  end

  test 'personal deadline is private and capped by global end in the account zone' do
    user = member
    c = contest('Practice', Time.current, 1.hour.from_now)
    entry = user.user_contests.create!(contest: c, end_time: 15.minutes.from_now)
    member('Second01').user_contests.create!(contest: c, end_time: 1.minute.from_now)
    login(user)
    { 'WIB' => '09:20', 'WITA' => '10:20', 'WIT' => '11:20' }.each do |zone, time|
      user.update!(timezone: zone)
      get home_path
      assert_select '#next-contest-time', /#{time} #{zone}/
      assert_select '#home-btn-daftar[href=?]', contest_path(c)
    end
    entry.update!(end_time: 2.hours.from_now)
    get home_path
    assert_select '#next-contest-time', /12:05 WIT/
  end

  test 'login preserves a protected contest destination and rules still gate entry' do
    c = contest('Practice', Time.current, 1.hour.from_now)
    get contest_path(c)
    follow_redirect!
    follow_redirect!
    assert_select '#login input[name=redirect][value=?]', contest_path(c)
    login(member, contest_path(c))
    follow_redirect!
    assert_redirected_to new_contest_user_contest_path(c)
    assert_empty UserContest.all
  end

  test 'published results take precedence over the countdown for a later contest' do
    ended = contest('Desember', 2.hours.ago, 1.minute.ago, 3.hours.from_now)
    contest('Mendatang', 10.hours.from_now, 11.hours.from_now)
    login
    get home_path
    assert_select '#home-contest-data', count: 1
    ended.feedback_questions.create!(question: 'Bagaimana?')
    ended.update!(result_released: true)
    get home_path
    assert_response :success
    assert_select '#home-contest-data', count: 0
    assert_select '#home-btn-daftar[href=?]', contest_path(ended), text: 'Hasil sudah diumumkan!'
    assert_select '#prev-contests h5 a[href=?]', contest_path(ended)
  end
end
