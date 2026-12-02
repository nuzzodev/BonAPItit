# test/controllers/kds_controller_test.rb
require "test_helper"

class KdsControllerTest < ActionDispatch::IntegrationTest
  test "cocinero can access kds" do
    sign_in users(:cocinero)
    get kds_path
    assert_response :success
  end

  test "cajero cannot access kds" do
    sign_in users(:cajero)
    get kds_path
    assert_redirected_to root_path
  end

  test "gerente can access kds (can :manage, :kds)" do
    sign_in users(:gerente)
    get kds_path
    assert_response :success
  end
end