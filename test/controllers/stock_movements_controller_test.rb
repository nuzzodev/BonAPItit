# test/controllers/stock_movements_controller_test.rb
require "test_helper"

class StockMovementsControllerTest < ActionDispatch::IntegrationTest
  test "gerente can list movements" do
    sign_in users(:gerente)
    get stock_movements_path
    assert_response :success
  end

  test "cocinero cannot list movements" do
    sign_in users(:cocinero)
    get stock_movements_path
    assert_redirected_to root_path
  end
end