# test/models/ingredient_test.rb
require "test_helper"

class IngredientTest < ActiveSupport::TestCase
  # ---------- §1: name único entre no descartados ----------

  test "name must be unique among kept" do
    dup = Ingredient.new(name: "Harina de maíz", base_measure: measures(:gramo),
                         stock: 0, perishable: false)
    assert_not dup.valid?
    assert_includes dup.errors[:name], "ya está registrado"
  end

  test "name can repeat if the other one is discarded" do
    ing = Ingredient.new(name: "Ingrediente viejo", base_measure: measures(:gramo),
                         stock: 0, perishable: false)
    assert ing.valid?, ing.errors.full_messages.inspect
  end

  # ---------- §1: stock >= 0 ----------

  test "stock must be >= 0 (model)" do
    ing = Ingredient.new(name: "X", base_measure: measures(:gramo),
                         stock: -1, perishable: false)
    assert_not ing.valid?
    assert_includes ing.errors[:stock], "debe ser mayor o igual que 0"
  end

  test "stock must be >= 0 (DB check constraint)" do
    ing = Ingredient.new(name: "Y", base_measure: measures(:gramo),
                         stock: 0, perishable: false)
    ing.save!
    assert_raises(ActiveRecord::StatementInvalid) do
      ing.update_column(:stock, -1)
    end
  end

  test "stock default is 0" do
    ing = Ingredient.new(name: "Z", base_measure: measures(:gramo), perishable: false)
    assert_equal 0, ing.stock.to_i
  end

  # ---------- §1: base_measure obligatorio ----------

  test "base_measure must be present" do
    ing = Ingredient.new(name: "W", stock: 0, perishable: false)
    assert_not ing.valid?
    assert_includes ing.errors[:base_measure], "es obligatorio"
  end

  # ---------- §1: perishable booleano obligatorio ----------

  test "perishable must be boolean" do
    ing = Ingredient.new(name: "V", base_measure: measures(:gramo),
                         stock: 0, perishable: nil)
    assert_not ing.valid?
    assert_includes ing.errors[:perishable], "no está incluido en la lista"
  end

  test "perishable defaults to false" do
    ing = Ingredient.new(name: "U", base_measure: measures(:gramo), stock: 0)
    assert_equal false, ing.perishable
  end

  # ---------- §1: current_base_price ----------

  test "current_base_price is nil without history" do
    assert_nil ingredients(:harina_maiz).current_base_price
  end

  test "current_base_price returns latest by effective_date, then created_at" do
    ing = ingredients(:harina_maiz)
    ing.ingredient_price_histories.create!(base_price: 10, effective_date: 2.days.ago, origin: "manual_adjustment")
    ing.ingredient_price_histories.create!(base_price: 20, effective_date: 1.day.ago,  origin: "manual_adjustment")
    ing.ingredient_price_histories.create!(base_price: 15, effective_date: 1.day.ago,  origin: "manual_adjustment")

    assert_equal 15, ing.reload.current_base_price.to_f
  end

  # ---------- §1: soft delete ----------

  test "ingredient supports discard" do
    ing = ingredients(:queso_blanco)
    assert ing.respond_to?(:discard)
    ing.discard
    assert ing.discarded?
  end

  test "kept scope excludes discarded" do
    assert_not_includes Ingredient.kept, ingredients(:descartado)
  end

  # ---------- §1: recálculo de costos (after_update_commit corre en tests) ----------

  test "discarding ingredient recalculates recipe dishes costs" do
    # Crear un dish recipe que use harina_maiz, con dish_ingredient asociado
    dish = Dish.create!(
      name: "Test receta discard #{SecureRandom.hex(4)}",
      type: "recipe", sale_price: 50, cost: 0
    )
    DishIngredient.create!(
      dish: dish, ingredient: ingredients(:harina_maiz),
      measure: measures(:gramo), usable_quantity: 100, yield_pct: 1.0
    )
    # Precio para que el costo no sea 0
    ingredients(:harina_maiz).ingredient_price_histories.create!(
      base_price: 2, effective_date: 1.day.ago, origin: "manual_adjustment"
    )
    dish.reload.recalculate_cost!
    cost_before = dish.reload.cost
    assert cost_before > 0

    # Descartar el ingrediente debe recalcular costos de dishes recipe.
    # Como el ingredient discarded hace calculated_cost = 0, el dish.cost debe bajar a 0.
    ingredients(:harina_maiz).discard
    dish.reload
    assert_equal 0, dish.cost.to_f,
      "Al descartar el ingrediente, el dish recipe debe recalcular cost a 0"
  end

  test "changing base_measure recalculates recipe dishes costs" do
    dish = Dish.create!(
      name: "Test receta base_measure #{SecureRandom.hex(4)}",
      type: "recipe", sale_price: 50, cost: 0
    )
    ing = Ingredient.create!(
      name: "Ing base_measure test #{SecureRandom.hex(4)}",
      base_measure: measures(:gramo), stock: 0, perishable: false
    )
    DishIngredient.create!(
      dish: dish, ingredient: ing,
      measure: measures(:gramo), usable_quantity: 100, yield_pct: 1.0
    )
    ing.ingredient_price_histories.create!(base_price: 1, effective_date: 1.day.ago, origin: "manual_adjustment")
    dish.reload.recalculate_cost!
    cost_before = dish.reload.cost

    # Cambiar base_measure a kilogramo dispara recálculo.
    ing.update!(base_measure: measures(:kilogramo))
    dish.reload
    # 100 g / 1000 (kg factor) = 0.1 kg * 1 = 0.1 -> round(2) = 0.1
    assert_equal 0.1, dish.cost.to_f,
      "Al cambiar base_measure, el dish recipe debe recalcular cost"
    assert_not_equal cost_before, dish.cost.to_f
  end

  # ---------- §25 #4: FK / dependent ----------

  test "cannot destroy ingredient with references" do
    skip "FK existe en schema. Habilitar con assert_raises(ActiveRecord::InvalidForeignKey) " \
         "cuando se confirme dependent: en asociaciones (§25 #4)."
  end
end