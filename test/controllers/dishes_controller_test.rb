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
                     usable_quantity: 100, yield_pct: "100" }
          }
        }
      }
    end
    dish = Dish.where.not(id: before_ids).first
    assert_equal "recipe", dish.type
    assert_equal 1, dish.dish_ingredients.count
    assert_equal 1.0, dish.dish_ingredients.first.yield_pct.to_f,
      "yield_pct '100' debe convertirse a 1.0"
  end

  test "gerente can create resale dish with initial stock" do
    sign_in users(:gerente)
    assert_difference "Dish.count", 1 do
      post dishes_path, params: {
        dish: {
          name: "Resale #{SecureRandom.hex(4)}",
          type: "resale",
          sale_price: 50,
          cost: 20,
          stock: 10,
          stock_min: 2
        }
      }
    end
    dish = Dish.order(created_at: :desc).first
    assert_equal 10, dish.stock.to_i
    assert_equal 2, dish.stock_min.to_i
  end

  test "strong params: type cannot change on update" do
    dish = dishes(:arepa_recipe)
    sign_in users(:gerente)
    patch dish_path(dish), params: { dish: { type: "resale", stock: 10 } }
    assert_response :unprocessable_entity
    assert_equal "recipe", dish.reload.type
  end

  test "update cannot change stock (kardex integrity, §24)" do
    dish = dishes(:refresco_resale)
    original_stock = dish.stock
    sign_in users(:gerente)

    patch dish_path(dish), params: {
      dish: { name: "Refresco modificado", stock: 9999, stock_min: 0 }
    }

    dish.reload
    assert_equal "Refresco modificado", dish.name
    assert_equal original_stock, dish.stock,
      "§24: stock no se modifica vía update. Debe ir por StockMovement " \
      "(Purchases::Create, Orders::StartPreparation, Wastes::Approve, " \
      "StockMovements::Adjust)."
  end

  test "mesonero cannot create dish" do
    sign_in users(:mesonero)
    assert_no_difference "Dish.count" do
      post dishes_path, params: { dish: { name: "X", type: "recipe", sale_price: 10 } }
    end
    assert_redirected_to root_path
  end
end