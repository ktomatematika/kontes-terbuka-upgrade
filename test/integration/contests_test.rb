# KTOM REVIEW 5.4.1 | Test contest participation
require 'test_helper'
require_relative '../support/account_examples'

class ContestsTest < ActionDispatch::IntegrationTest
  include AccountExamples

  setup do
    travel_to Time.utc(2026, 12, 1, 2, 5)
    @data = { name: 'KTOM Desember', start_time: Time.current, end_time: 1.hour.from_now,
              result_time: 2.hours.from_now, feedback_time: 3.hours.from_now }
  end

  def sign_in(admin: false)
    @user = member
    if admin
      @user.add_role(:panitia)
      @user.add_role(:admin)
    end
    post login_users_path, params: { username: @user.username, password: 'test-password' }
  end

  test 'original order validations, default rule, timer round trip and blank timer' do
    c = Contest.create!(@data.merge(timer: '25:01:02'))
    assert_includes c.rule, '%name'
    assert_equal '25:01:02', c.reload.timer_text
    assert_equal "#{c.id}-ktom-desember", c.to_param
    @data.each_key { |key| assert_not Contest.new(@data.merge(key => nil)).valid? }
    %i[start_time end_time result_time].each do |key|
      assert_not Contest.new(@data.merge(key => 4.hours.from_now)).valid?
    end
    assert_not c.update(timer: '99:63:10')
    c.update!(timer: '')
    assert_nil c.reload.timer
  end

  test 'window boundaries match original predicate and inclusive database scopes' do
    c = Contest.create!(@data.merge(timer: '00:15:00')).reload
    entry = UserContest.create!(contest: c, user: member)
    assert_equal 15.minutes.from_now, entry.end_time
    [-1, 0, 1, 899, 900, 901, 3599, 3600, 3601].each do |seconds|
      travel_to c.start_time + seconds
      assert_equal seconds.between?(0, 3599), c.currently_in_contest?
      assert_equal seconds.between?(0, 3600), Contest.currently_in_contest.exists?(c.id)
      assert_equal seconds.between?(0, 900), entry.currently_in_contest?
      assert_equal seconds.between?(0, 900), UserContest.in_time.exists?(entry.id)
    end
  end

  test 'participant gets rules, joins once, cannot write contests or join for another person' do
    sign_in
    c = Contest.create!(@data.merge(timer: '00:10:00'))
    get contests_path
    assert_response :success
    get contest_path(c)
    assert_redirected_to new_contest_user_contest_path(c)
    follow_redirect!
    assert_select '#rules-text', /KTOM Desember/
    assert_select '#rules-agree-btn'
    assert_difference 'UserContest.count', 1 do
      2.times do
        post contest_user_contests_path(c), params: { user_id: -1 }
        assert_redirected_to contest_path(c)
        travel 1.minute
      end
    end
    assert_equal c.start_time + 10.minutes, @user.user_contests.sole.end_time
    get contest_path(c)
    assert_response :success
    patch contest_path(c), params: { contest: { name: 'No' } }
    assert_response :forbidden
    delete contest_path(c)
    assert_response :forbidden
    [c.start_time - 1.second, c.end_time].each do |instant|
      travel_to instant
      post contest_user_contests_path(c)
      assert_response :forbidden
    end
  end

  test 'admin management and enrollment cascade' do
    sign_in(admin: true)
    get new_contest_path
    assert_response :success
    post contests_path, params: { contest: @data.merge(name: '') }
    assert_response :unprocessable_entity
    assert_difference 'Contest.count' do
      post contests_path, params: { contest: @data.merge(result_released: true) }
    end
    c = Contest.last
    assert_not c.result_released
    get admin_contest_path(c)
    assert_response :success
    patch contest_path(c), params: { contest: { name: 'Changed', timer: '00:20:00' } }
    assert_equal 'Changed', c.reload.name
    @user.user_contests.create!(contest: c)
    assert_difference 'UserContest.count', -1 do
      delete contest_path(c)
      assert_redirected_to contests_path
    end
  end
end
