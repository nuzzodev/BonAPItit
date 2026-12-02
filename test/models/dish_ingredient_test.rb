# test/models/dish_ingredient_test.rb
require "test_helper"

class DishIngredientTest < ActiveSupport::TestCase
  # ---------- §4: unicidad por dish ----------

  test "ingredient must be unique per dish" do
    dup = DishIngredient.new(dish: dishes(:arepa_recipe),
                             ingredient: ingredients(:harina_maiz),
                             measure: measures(:gramo),
                             usable_quantity: 50, yield_pct: 1.0)
    assert_not dup.valid?
    assert_includes dup.errors[:ingredient_id], "ya está registrado"
  end

  # ---------- §4: usable_quantity > 0 ----------

  test "usable_quantity must be > 0" do
    di = DishIngredient.new(dish: dishes(:arepa_recipe),
                            ingredient: ingredients(:aceite_vegetal),
                            measure: measures(:mililitro),
                            usable_quantity: 0, yield_pct: 1.0)
    assert_not di.valid?
    assert_includes di.errors[:usable_quantity], "debe ser mayor que 0"
  end

  test "usable_quantity must be > 0 (DB check constraint)" do
    di = dish_ingredients(:arepa_harina)
    assert_raises(ActiveRecord::StatementInvalid) do
      di.update_column(:usable_quantity, 0)
    end
  end

  # ---------- §4: yield_pct ∈ (0, 1] ----------

  test "yield_pct must be > 0" do
    di = DishIngredient.new(dish: dishes(:arepa_recipe),
                            ingredient: ingredients(:aceite_vegetal),
                            measure: measures(:mililitro),
                            usable_quantity: 10, yield_pct: 0)
    assert_not di.valid?
    assert_includes di.errors[:yield_pct], "debe ser mayor que 0"
  end

  test "yield_pct must be <= 1" do
    di = DishIngredient.new(dish: dishes(:arepa_recipe),
                            ingredient: ingredients(:aceite_vegetal),
                            measure: measures(:mililitro),
                            usable_quantity: 10, yield_pct: 1.5)
    assert_not di.valid?
    assert_includes di.errors[:yield_pct], "debe ser menor o igual que 1"
  end

  test "yield_pct default is 1.0" do
    di = DishIngredient.new(dish: dishes(:arepa_recipe),
                            ingredient: ingredients(:aceite_vegetal),
                            measure: measures(:mililitro),
                            usable_quantity: 10)
    assert_equal 1.0, di.yield_pct.to_f
  end

  # ---------- §4: measure type match ----------

  test "measure must match ingredient base_measure type" do
    di = DishIngredient.new(dish: dishes(:arepa_recipe),
                            ingredient: ingredients(:harina_maiz),
                            measure: measures(:mililitro),
                            usable_quantity: 10, yield_pct: 1.0)
    assert_not di.valid?
    assert_includes di.errors[:measure], "debe ser del mismo tipo que la medida base del ingrediente"
  end

  # ---------- §4: ingredient must be kept ----------

  test "ingredient must be kept (new record)" do
    di = DishIngredient.new(dish: dishes(:arepa_recipe),
                            ingredient: ingredients(:descartado),
                            measure: measures(:gramo),
                            usable_quantity: 10, yield_pct: 1.0)
    assert_not di.valid?
    assert_includes di.errors[:ingredient], "está descartado"
  end

  test "changing usable_quantity does not re-check ingredient discarded" do
    di = dish_ingredients(:arepa_harina)
    di.ingredient.discard
    di.usable_quantity = 300
    assert di.valid?, di.errors.full_messages.inspect
  end

  # ---------- §4: base_quantity_required ----------

  test "base_quantity_required uses measure factor and yield_pct" do
    di = dish_ingredients(:arepa_harina)
    assert_equal 200.0, di.base_quantity_required.to_f
  end

  test "base_quantity_required with 100% yield and same type is identity" do
    di = dish_ingredients(:arepa_queso)
    assert_equal 100.0, di.base_quantity_required.to_f
  end

  test "base_quantity_required returns 0 with mismatched types (guard)" do
    di = dish_ingredients(:arepa_harina)
    di.measure = measures(:mililitro)
    assert_equal 0.0, di.base_quantity_required.to_f
  end

  # ---------- §4: calculated_cost ----------

  test "calculated_cost uses current_base_price" do
    di = dish_ingredients(:arepa_harina)
    di.ingredient.ingredient_price_histories.create!(
      base_price: 2, effective_date: 1.day.ago, origin: "manual_adjustment"
    )
    assert_equal 400.0, di.reload.calculated_cost.to_f
  end

  test "calculated_cost is 0 if ingredient is discarded" do
    di = dish_ingredients(:arepa_harina)
    di.ingredient.discard
    assert_equal 0.0, di.reload.calculated_cost.to_f
  end

  # ---------- §4: recálculo de cost del dish (callbacks corren en tests) ----------

  test "saving dish_ingredient recalculates dish cost" do
    dish = Dish.create!(
      name: "Test save DI #{SecureRandom.hex(4)}",
      type: "recipe", sale_price: 100, cost: 0
    )
    ing = Ingredient.create!(
      name: "Ing save DI #{SecureRandom.hex(4)}",
      base_measure: measures(:gramo), stock: 0, perishable: false
    )
    ing.ingredient_price_histories.create!(base_price: 3, effective_date: 1.day.ago, origin: "manual_adjustment")

    DishIngredient.create!(dish: dish, ingredient: ing,
                           measure: measures(:gramo), usable_quantity: 100, yield_pct: 1.0)

    # 100 * 3 = 300
    assert_equal 300.0, dish.reload.cost.to_f,
      "Al crear DishIngredient, el dish debe recalcular cost"
  end

  test "destroying dish_ingredient recalculates dish cost" do
    dish = Dish.create!(
      name: "Test destroy DI #{SecureRandom.hex(4)}",
      type: "recipe", sale_price: 100, cost: 0
    )
    ing = Ingredient.create!(
      name: "Ing destroy DI #{SecureRandom.hex(4)}",
      base_measure: measures(:gramo), stock: 0, perishable: false
    )
    ing.ingredient_price_histories.create!(base_price: 3, effective_date: 1.day.ago, origin: "manual_adjustment")

    di = DishIngredient.create!(dish: dish, ingredient: ing,
                                measure: measures(:gramo), usable_quantity: 100, yield_pct: 1.0)
    assert_equal 300.0, dish.reload.cost.to_f

    di.destroy!
    assert_equal 0.0, dish.reload.cost.to_f,
      "Al eliminar DishIngredient, el dish debe recalcular cost a 0"
  end

  # ---------- §4: no discard ----------

  test "dish_ingredient does not respond to discard" do
    assert_not DishIngredient.column_names.include?("discarded_at")
    assert_not dish_ingredients(:arepa_harina).respond_to?(:discard)
  end

  # ---------- §25 #5: no descartar de orden pagada ----------

  test "cannot remove dish_ingredient from paid order" do
    skip "DEUDA §25 #5: no bloqueado en modelo. Receta histórica no protegida."
  end
end