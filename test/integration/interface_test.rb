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
end
