# test/models/dish_test.rb
require "test_helper"

class DishTest < ActiveSupport::TestCase
  # ---------- §3: name único entre no descartados ----------

  test "name must be unique among kept" do
    dup = Dish.new(name: "Arepa rellena", type: "recipe", sale_price: 10, cost: 0)
    assert_not dup.valid?
    assert_includes dup.errors[:name], "ya está registrado"
  end

  test "name can repeat if the other one is discarded" do
    d = Dish.new(name: "Plato viejo", type: "recipe", sale_price: 10, cost: 0)
    assert d.valid?, d.errors.full_messages.inspect
  end

  # ---------- §3: type inmutable ----------

  test "type cannot change after create" do
    d = dishes(:arepa_recipe)
    d.type = "resale"
    d.stock = 1
    assert_not d.valid?
    assert_includes d.errors[:type], "no puede cambiarse después de crear el platillo"
  end

  test "type can be set on create" do
    d = Dish.new(name: "Nuevo", type: "resale", sale_price: 10, cost: 5, stock: 1)
    assert d.valid?, d.errors.full_messages.inspect
  end

  # ---------- §3: sale_price >= 0 ----------

  test "sale_price must be >= 0" do
    d = Dish.new(name: "X", type: "recipe", sale_price: -1, cost: 0)
    assert_not d.valid?
    assert_includes d.errors[:sale_price], "debe ser mayor o igual que 0"
  end

  test "sale_price must be >= 0 (DB check constraint)" do
    d = dishes(:arepa_recipe)
    assert_raises(ActiveRecord::StatementInvalid) do
      d.update_column(:sale_price, -1)
    end
  end

  # ---------- §3: cost >= 0 ----------

  test "cost must be >= 0" do
    d = Dish.new(name: "X", type: "resale", sale_price: 10, cost: -1, stock: 1)
    assert_not d.valid?
    assert_includes d.errors[:cost], "debe ser mayor o igual que 0"
  end

  # ---------- §3: profitability ----------

  test "profitability is 0 when sale_price is 0" do
    d = Dish.new(name: "X", type: "resale", sale_price: 0, cost: 5, stock: 1)
    d.valid?
    assert_equal 0, d.profitability.to_f
  end

  test "profitability is calculated with 4 decimals" do
    d = Dish.new(name: "X", type: "resale", sale_price: 100, cost: 30, stock: 1)
    d.valid?
    assert_equal 0.7, d.profitability.to_f
  end

  # ---------- §3: recipe vs resale (stock) ----------

  test "recipe must not have stock" do
    d = Dish.new(name: "X", type: "recipe", sale_price: 10, cost: 0, stock: 1)
    assert_not d.valid?
    assert_includes d.errors[:stock], "debe ser nulo para platillos de receta"
  end

  test "recipe must not have stock_min" do
    d = Dish.new(name: "X", type: "recipe", sale_price: 10, cost: 0, stock_min: 1)
    assert_not d.valid?
    assert_includes d.errors[:stock_min], "debe ser nulo para platillos de receta"
  end

  test "resale must have stock" do
    d = Dish.new(name: "X", type: "resale", sale_price: 10, cost: 0, stock: nil)
    assert_not d.valid?
    assert_includes d.errors[:stock], "no puede ser nulo para platillos de reventa"
  end

  test "DB check constraint enforces stock rules" do
    d = dishes(:arepa_recipe)
    assert_raises(ActiveRecord::StatementInvalid) do
      d.update_column(:stock, 1)
    end
  end

  # ---------- §3: recálculo de cost desde dish_ingredients ----------

  test "recipe cost is recalculated from dish_ingredients" do
    # Crear dish recipe con 2 dish_ingredients
    dish = Dish.create!(
      name: "Test receta #{SecureRandom.hex(4)}",
      type: "recipe", sale_price: 100, cost: 0
    )
    ing1 = ingredients(:harina_maiz)
    ing2 = ingredients(:queso_blanco)
    ing1.ingredient_price_histories.create!(base_price: 2, effective_date: 1.day.ago, origin: "manual_adjustment")
    ing2.ingredient_price_histories.create!(base_price: 5, effective_date: 1.day.ago, origin: "manual_adjustment")

    DishIngredient.create!(dish: dish, ingredient: ing1,
                           measure: measures(:gramo), usable_quantity: 200, yield_pct: 1.0)
    DishIngredient.create!(dish: dish, ingredient: ing2,
                           measure: measures(:gramo), usable_quantity: 100, yield_pct: 1.0)

    dish.reload.recalculate_cost!
    # 200*2 + 100*5 = 400 + 500 = 900
    assert_equal 900.0, dish.reload.cost.to_f
  end

  test "recalculate_cost! is idempotent" do
    d = dishes(:arepa_recipe)
    assert_nothing_raised { d.recalculate_cost! }
    cost1 = d.reload.cost
    assert_nothing_raised { d.recalculate_cost! }
    assert_equal cost1, d.reload.cost
  end

  # ---------- §3: recálculo de combos (Fase 4) ----------

  test "changing cost recalculates combos total_cost" do
    c = combos(:combo_almuerzo)
    c.update!(sale_price: 100)
    assert_equal 20.0, c.reload.total_cost.to_f

    refresco = dishes(:refresco_resale)
    refresco.update!(cost: 15)

    assert_equal 30.0, c.reload.total_cost.to_f,
      "Al cambiar dish.cost, se debe recalcular combo.total_cost"
  end

  # ---------- §3: soft delete ----------

  test "dish supports discard" do
    d = dishes(:refresco_resale)
    d.discard
    assert d.discarded?
  end

  test "kept scope excludes discarded" do
    assert_not_includes Dish.kept, dishes(:descartado)
  end

  # ---------- §3 (deuda nueva): sale_price fuera de SalePriceHistories::Create ----------

  test "sale_price should not change outside SalePriceHistories::Create" do
    skip "DEUDA NUEVA (§3): modelo no enforce. SalePriceHistory::Create se testea en Fase 7."
  end
end