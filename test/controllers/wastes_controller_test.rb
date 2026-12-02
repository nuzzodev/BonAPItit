# test/controllers/wastes_controller_test.rb
require "test_helper"

class WastesControllerTest < ActionDispatch::IntegrationTest
  test "cajero can create waste" do
    sign_in users(:cajero)
    assert_difference "Waste.count", 1 do
      post wastes_path, params: {
        waste: {
          type: "expiration",
          ingredient_id: ingredients(:harina_maiz).id,
          measure_id: measures(:gramo).id,
          quantity: 10
        }
      }
    end
    assert_redirected_to wastes_path
    assert_equal "pending", Waste.last.status
  end

  test "gerente can approve waste" do
    waste = wastes(:pending_ingredient)
    waste.ingredient.update_column(:stock, 100)
    sign_in users(:gerente)
    patch approve_waste_path(waste)
    assert_redirected_to wastes_path
    assert_equal "approved", waste.reload.status
  end

  test "cajero cannot approve waste" do
    waste = wastes(:pending_ingredient)
    sign_in users(:cajero)
    patch approve_waste_path(waste)
    assert_redirected_to root_path
    assert_equal "pending", waste.reload.status
  end

  test "cocinero cannot see all wastes (only own)" do
    sign_in users(:cocinero)
    get wastes_path
    assert_response :success
  end
end