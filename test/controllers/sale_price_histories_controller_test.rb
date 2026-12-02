# test/controllers/sale_price_histories_controller_test.rb
require "test_helper"

class SalePriceHistoriesControllerTest < ActionDispatch::IntegrationTest
  test "gerente can create price history for dish" do
    dish = dishes(:refresco_resale)
    before = dish.sale_price
    sign_in users(:gerente)
    assert_difference "SalePriceHistory.count", 1 do
      post sale_price_histories_path, params: {
        dish_id: dish.id,
        new_price: 25,
        reason: "Ajuste"
      }
    end
    assert_equal 25.0, dish.reload.sale_price.to_f
    assert_not_equal before, dish.sale_price
  end

  test "cocinero cannot create price history" do
    dish = dishes(:refresco_resale)
    sign_in users(:cocinero)
    post sale_price_histories_path, params: {
      dish_id: dish.id, new_price: 25
    }
    assert_redirected_to root_path
  end
end