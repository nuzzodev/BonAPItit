require "test_helper"

class CombosControllerTest < ActionDispatch::IntegrationTest
  test "gerente can create combo" do
    sign_in users(:gerente)
    before_ids = Combo.pluck(:id)
    assert_difference "Combo.count", 1 do
      post combos_path, params: {
        combo: {
          name: "Combo #{SecureRandom.hex(4)}",
          sale_price: 200
        }
      }
    end
    assert_redirected_to combos_path
    combo = Combo.where.not(id: before_ids).first
    assert_equal 200.0, combo.sale_price.to_f
  end

  test "gerente can create combo with nested dish_combos" do
    sign_in users(:gerente)
    before_ids = Combo.pluck(:id)
    assert_difference "Combo.count", 1 do
      post combos_path, params: {
        combo: {
          name: "Combo #{SecureRandom.hex(4)}",
          sale_price: 200,
          dish_combos_attributes: {
            "0" => { dish_id: dishes(:refresco_resale).id, quantity: 2 }
          }
        }
      }
    end
    assert_redirected_to combos_path
    combo = Combo.where.not(id: before_ids).first
    assert_equal 1, combo.dish_combos.count,
      "accepts_nested_attributes_for :dish_combos debe construir 1 DishCombo"
  end

  test "mesonero cannot manage combos" do
    sign_in users(:mesonero)
    get combos_path
    assert_redirected_to root_path
  end

  test "gerente can discard combo" do
    combo = combos(:combo_almuerzo)
    sign_in users(:gerente)
    delete combo_path(combo)
    assert combo.reload.discarded?
  end
end