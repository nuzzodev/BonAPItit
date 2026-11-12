require "test_helper"

class DishesControllerTest < ActionDispatch::IntegrationTest
  test "gerente can list dishes" do
    sign_in users(:gerente)
    get dishes_path
    assert_response :success
  end

  test "gerente can create recipe dish with ingredients" do
    sign_in users(:gerente)
    before_ids = Dish.pluck(:id)
    assert_difference "Dish.count", 1 do
      post dishes_path, params: {
        dish: {
          name: "Nuevo Dish #{SecureRandom.hex(4)}",
          type: "recipe",
          sale_price: 100,
          dish_ingredients_attributes: {
            "0" => { ingredient_id: ingredients(:harina_maiz).id,
                     measure_id: measures(:gramo).id,
                     usable_quantity: 100, yield_pct: "1" }
          }
        }
      }
    end
    dish = Dish.where.not(id: before_ids).first
    assert_equal "recipe", dish.type
    assert_equal 1, dish.dish_ingredients.count
  end

  test "strong params: type cannot change on update" do
    dish = dishes(:arepa_recipe)
    sign_in users(:gerente)
    patch dish_path(dish), params: { dish: { type: "resale", stock: 10 } }
    assert_response :unprocessable_entity
    assert_equal "recipe", dish.reload.type
  end

  test "mesonero cannot create dish" do
    sign_in users(:mesonero)
    assert_no_difference "Dish.count" do
      post dishes_path, params: { dish: { name: "X", type: "recipe", sale_price: 10 } }
    end
    assert_redirected_to root_path
  end
end