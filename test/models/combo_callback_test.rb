# test/models/combo_callback_test.rb
require "test_helper"

class ComboCallbackTest < ActiveSupport::TestCase
  # No paralelizar: use_transactional_tests = false comparte DB entre workers.
  parallelize(workers: 1)

  # Forzar commits reales para que after_update_commit dispare.
  self.use_transactional_tests = false

  # Limpieza manual entre tests, respetando FKs (hijos primero).
  teardown do
    combo_ids = Combo.where(name: "Combo Callback Test").pluck(:id)
    dish_ids  = Dish.where(name: "Dish Callback Test").pluck(:id)

    DishCombo.where(combo_id: combo_ids).delete_all
    DishCombo.where(dish_id: dish_ids).delete_all
    Combo.where(id: combo_ids).delete_all
    Dish.where(id: dish_ids).delete_all
  end

  test "changing dish cost triggers combo recalculation via callback" do
    combo = Combo.create!(name: "Combo Callback Test", sale_price: 100)
    dish  = Dish.create!(name: "Dish Callback Test", type: "resale",
                         sale_price: 50, cost: 10, stock: 10, stock_min: 1)
    DishCombo.create!(combo: combo, dish: dish, quantity: 2)

    combo.reload
    assert_equal 20.0, combo.total_cost.to_f, "setup: 10 * 2"

    dish.update!(cost: 15)
    combo.reload
    assert_equal 30.0, combo.total_cost.to_f,
      "after_update_commit :recalculate_combos_total_cost debe actualizar combo.total_cost"
  end

  test "discarding dish triggers combo recalculation via callback" do
    combo = Combo.create!(name: "Combo Callback Test", sale_price: 100)
    dish  = Dish.create!(name: "Dish Callback Test", type: "resale",
                         sale_price: 50, cost: 10, stock: 10, stock_min: 1)
    DishCombo.create!(combo: combo, dish: dish, quantity: 2)

    combo.reload
    assert_equal 20.0, combo.total_cost.to_f

    dish.discard
    combo.reload
    assert_equal 0.0, combo.total_cost.to_f,
      "Al descartar el dish, el combo debe recalcular total_cost excluyéndolo"
  end
end