# test/controllers/stock_adjustments_controller_test.rb
require "test_helper"

class StockAdjustmentsControllerTest < ActionDispatch::IntegrationTest
  test "gerente can create adjustment" do
    ing = ingredients(:harina_maiz)
    ing.update_column(:stock, 100)
    sign_in users(:gerente)
    assert_difference "StockMovement.count", 1 do
      post stock_adjustments_path, params: {
        item_type: "ingredient",
        ingredient_id: ing.id,
        measure_id: measures(:gramo).id,
        quantity: 10,
        reason: "Test"
      }
    end
    assert_redirected_to stock_movements_path
  end

  test "cajero cannot create adjustment" do
    sign_in users(:cajero)
    assert_no_difference "StockMovement.count" do
      post stock_adjustments_path, params: {
        item_type: "ingredient",
        ingredient_id: ingredients(:harina_maiz).id,
        measure_id: measures(:gramo).id,
        quantity: 10,
        reason: "Test"
      }
    end
    assert_redirected_to root_path
  end
end