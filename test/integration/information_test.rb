# KTOM REVIEW 5.5.2 | Check guest pages
require 'test_helper'
require_relative '../support/account_examples'

class InformationTest < ActionDispatch::IntegrationTest
  include AccountExamples

  test 'guest information pages, aliases and local assets' do
    %w[faq faqs pertanyaan book books buku donate donasi sumbang about tentang].each do |path|
      get "/#{path}"
      assert_response :success
      assert_select '.app-footer a', count: 7
      assert_select 'iframe, script[src^="http"], img[src^="http"]', count: 0
    end
    get book_path
    assert_select 'img.img-buku-ktom', count: 4
  end

  test 'directory renders escaped descriptions and keeps originals private' do
    person = member
    person.create_about_user!(name: 'Alumni', is_alumni: true, description: '<script>test()</script>')
    get about_path
    # KTOM REVIEW 5.5.2 | Scope checks to the original directory card
    assert_select 'div.about-us-person h3', 'Alumni'
    assert_select 'div.about-us-person script', count: 0
    assert_select 'div.about-us-person img[src*="about-user"]', count: 0
  end
end
