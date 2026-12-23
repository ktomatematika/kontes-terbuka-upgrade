# KTOM REVIEW 5.5.1 | Check service and maintenance pages
require "test_helper"

class MaintenanceTest < ActionDispatch::IntegrationTest
  test "guest sees the original Indonesian maintenance page on the preview route" do
    zone = Time.zone
    # December in UTC, January in Jakarta. January selects Hijau in the original formula.
    travel_to Time.utc(2026, 12, 31, 17, 10) do
      get maintenance_path
      assert_response :ok
      assert_select "html[lang=id] title", "Kontes Terbuka Olimpiade Matematika"
      assert_select "body[nav-logo-only][no-footer]"
      assert_select "#essential-data[data-color=Hijau][data-timezone=WIB]"
      assert_select "#top-navbar-logo a[href=?] img[alt=?]", root_path, "Logo KTOM"
      assert_select "h1", "Maintenance"
      assert_select "h3", "Kami sedang melakukan beberapa perbaikan. Mohon bersabar!"
      assert_select "img.ganti-soal[alt=Maintenance]"
      assert_select ".random-soal-container p.random-soal"
      assert_select ".random-soal-container small.random-soal-sumber"
      assert_select "a", count: 1
      assert_select "form, iframe, #top-navbar, .app-footer", count: 0
      assert_select "script[src]", count: 1
      assert_select 'link[rel="stylesheet"]', count: 2
      assert_equal zone, Time.zone
    end
  end

  test "maintenance is read-only and unknown routes stay absent" do
    assert_raises(ActionController::RoutingError) do
      Rails.application.routes.recognize_path("/not-a-ktom-route", method: :get)
    end
    assert_raises(ActionController::RoutingError) do
      Rails.application.routes.recognize_path("/maintenance", method: :post)
    end
    get "/up"
    assert_response :ok
  end

  test "preview loads local styles, scripts, icons, images and KaTeX fonts" do
    get maintenance_path
    assert_response :ok
    paths = css_select("script[src],link[href],img[src],meta[name='msapplication-config']").map do |tag|
      tag["src"] || tag["href"] || tag["content"]
    end
    assert_operator paths.length, :>=, 10
    paths.uniq.each do |path|
      assert_match %r{\A/assets/}, path
      get path
      assert_response :ok, path
      assert_not_empty response.body
      if path.include?("katex.min")
        fonts = response.body.scan(/url\(['"]?([^'")]+\.woff2)/).flatten.uniq
        assert_operator fonts.length, :>=, 10
        fonts.each do |font|
          url = URI.join("http://localhost#{path}", font)
          assert_equal "localhost", url.host
          get url.request_uri
          assert_response :ok, font
        end
      end
    end
  end
end
