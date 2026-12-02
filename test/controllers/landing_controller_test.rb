# test/controllers/landing_controller_test.rb
require "test_helper"

class LandingControllerTest < ActionDispatch::IntegrationTest
  test "anonymous visitor sees the landing page" do
    get root_path

    assert_response :success
    assert_select "header.landing-nav"
    assert_select "section.landing-hero"
    assert_select "#benefitsCarousel .carousel-item", count: 5
    assert_select ".landing-module", count: 8
    assert_select ".landing-steps .landing-step", count: 3
    assert_select "a[href='#{new_user_session_path}']", minimum: 1
  end

  test "signed in user is sent to the dashboard" do
    sign_in users(:gerente)

    get root_path

    assert_redirected_to dashboard_path
  end
end
