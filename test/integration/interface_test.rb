# KTOM REVIEW 5.5.3 | Check shared interface behavior
require 'test_helper'
require_relative '../support/account_examples'

class InterfaceTest < ActionDispatch::IntegrationTest
  include AccountExamples

  test 'shared footer matches the original order, destinations and year' do
    travel_to Time.utc(2026, 12, 31, 17, 10)
    get root_path
    links = css_select('footer.app-footer #other-links a')
    assert_equal ['FAQ', 'Buku', 'Donasi', 'Tentang Kami', 'Kebijakan Privasi',
                  'Syarat dan Ketentuan', 'Kontak Kami'], links.map(&:text)
    assert_equal [faq_path, book_path, donate_path, about_path, privacy_path,
                  terms_path, contact_path], links.map { |a| a['href'] }
    assert_select '.footer-text', /2015–2027/
    links.each do |link|
      get link['href']
      assert_response :success
      assert_select 'footer.app-footer a', count: 7
    end
    [sign_users_path, maintenance_path].each do |path|
      get path
      assert_select 'footer.app-footer', count: 0
    end
  end

  test 'member navigation includes home, responsive control and POST form with DELETE override' do
    user = member
    post login_users_path, params: { username: user.username, password: 'test-password' }
    get home_path
    assert_select 'button.navbar-toggle[aria-controls=top-navbar][aria-expanded=false]'
    assert_equal ['Rumah', 'Kontes', 'Users', user.username], css_select('#top-navbar a').map(&:text)
    assert_select '#top-navbar form[action=?][method=post]', logout_users_path do
      assert_select 'input[name=_method][value=delete]'
    end
  end

  test 'dashboard links and owner actions preserve their destinations' do
    user = member
    post login_users_path, params: { username: user.username, password: 'test-password' }
    get home_path
    assert_select '#info-kontes h2', 'Baru?'
    assert_select '#info-kontes a[href=?]', faq_path
    assert_select '#info-kontes a[href=?] img', book_path
    assert_select '#prev-contests a[href=?]', contests_path
    assert_select '#fb-box a[href^="https://www.facebook.com/"]'
    assert_select 'iframe, script[src^="http"]', count: 0
    get user_path(user)
    assert_select '#profile a[href=?]', user_user_notifications_path(user), text: 'Edit Notifikasi'
    assert_select '#profile img.point-image'
    get edit_user_path(user)
    assert_select 'a[href=?]', change_password_user_path(user), text: 'Ganti Password'
    get user_path(member('Peer115'))
    assert_select '#profile img.point-image, #profile a[href*="user-notifications"]', count: 0
  end

  test 'preferences keep duplicate labels independent by ID and preserve non-script forms' do
    user = member
    original = Notification.find_by!(event: 'contest_ending', time_text: '3 jam')
    [original, Notification.find_by!(event: 'feedback_ending')].each { |row| row.dup.save! }
    copy = Notification.where(description: original.description).order(:id).last
    post login_users_path, params: { username: user.username, password: 'test-password' }
    path = user_user_notifications_path(user)
    get path
    assert_select 'input.notifications-checkbox', count: 9
    assert_select 'input.notifications-checkbox[checked]', count: 7
    assert_select '.preference-fallback form', count: 9
    assert_select 'label[for=?]', "notification_#{copy.id}", text: original.description
    2.times do
      post path, params: { notification_id: copy.id }, as: :json
      assert_response :no_content
    end
    delete delete_user_user_notifications_path(user), params: { notification_id: original.id }, as: :json
    assert_response :no_content
    get path
    assert_select '#notification_' + copy.id.to_s + '[checked]'
    assert_select '#notification_' + original.id.to_s + '[checked]', count: 0
    post path, params: { notification_id: original.id }
    assert_redirected_to path
    assert_equal 8, user.user_notifications.count
  end

  test 'preferences reject other identities and impersonation' do
    admin = member('Admin115')
    admin.add_role(:panitia)
    admin.add_role(:admin)
    target = member
    post login_users_path, params: { username: admin.username, password: 'test-password' }
    2.times do |index|
      post masq_path, params: { username: target.username } if index == 1
      get user_user_notifications_path(target)
      assert_response :forbidden
      delete delete_user_user_notifications_path(target), params: { notification_id: Notification.first.id }
      assert_response :forbidden
      assert_equal 7, target.notifications.count
    end
  end
end
