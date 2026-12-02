# test/controllers/dashboard_controller_test.rb
require "test_helper"

class DashboardControllerTest < ActionDispatch::IntegrationTest
  test "any logged user can access dashboard" do
    sign_in users(:mesonero)
    get dashboard_path
    assert_response :success
  end

  test "anonymous user is redirected to login" do
    get dashboard_path
    assert_redirected_to new_user_session_path
  end
end
