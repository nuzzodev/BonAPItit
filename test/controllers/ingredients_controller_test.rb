# test/controllers/ingredients_controller_test.rb
require "test_helper"

class IngredientsControllerTest < ActionDispatch::IntegrationTest
  test "gerente can list ingredients" do
    sign_in users(:gerente)
    get ingredients_path
    assert_response :success
  end

  test "gerente can create ingredient with initial stock" do
    sign_in users(:gerente)
    assert_difference "Ingredient.count", 1 do
      post ingredients_path, params: {
        ingredient: {
          name: "Ing Nuevo #{SecureRandom.hex(4)}",
          base_measure_id: measures(:gramo).id,
          stock: 500,
          perishable: false
        }
      }
    end
    ing = Ingredient.order(created_at: :desc).first
    assert_equal 500, ing.stock.to_i
  end

  test "update cannot change stock (kardex integrity, §24)" do
    ing = ingredients(:harina_maiz)
    original_stock = ing.stock
    sign_in users(:gerente)

    patch ingredient_path(ing), params: {
      ingredient: { name: "Harina modificada", stock: 9999 }
    }

    ing.reload
    assert_equal "Harina modificada", ing.name
    assert_equal original_stock, ing.stock,
      "§24: stock no se modifica vía update. Debe ir por StockMovement " \
      "(Purchases::Create, StockMovements::Adjust, Wastes::Approve, " \
      "Orders::StartPreparation)."
  end

  test "mesonero cannot create ingredient" do
    sign_in users(:mesonero)
    assert_no_difference "Ingredient.count" do
      post ingredients_path, params: {
        ingredient: {
          name: "X", base_measure_id: measures(:gramo).id,
          stock: 0, perishable: false
        }
      }
    end
    assert_redirected_to root_path
  end
end