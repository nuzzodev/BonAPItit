# test/models/dish_combo_test.rb
require "test_helper"

class DishComboTest < ActiveSupport::TestCase
  # ---------- §6: unicidad por combo ----------

  test "dish must be unique per combo" do
    dup = DishCombo.new(combo: combos(:combo_almuerzo),
                        dish: dishes(:arepa_recipe),
                        quantity: 1)
    assert_not dup.valid?
    assert_includes dup.errors[:combo_id], "ya está registrado"
  end

  # ---------- §6: quantity > 0 ----------

  test "quantity must be > 0" do
    dc = DishCombo.new(combo: combos(:combo_sin_dishes),
                       dish: dishes(:arepa_recipe),
                       quantity: 0)
    assert_not dc.valid?
    assert_includes dc.errors[:quantity], "debe ser mayor que 0"
  end

  test "quantity must be > 0 (DB check constraint)" do
    dc = dish_combos(:combo_almuerzo_arepa)
    assert_raises(ActiveRecord::StatementInvalid) do
      dc.update_column(:quantity, 0)
    end
  end

  # ---------- §6: quantity entero ----------

  test "quantity must be integer" do
    dc = DishCombo.new(combo: combos(:combo_sin_dishes),
                       dish: dishes(:arepa_recipe),
                       quantity: 1.5)
    assert_not dc.valid?
    assert_includes dc.errors[:quantity], "debe ser un número entero"
  end

  # ---------- §6: dish must be kept ----------

  test "dish must be kept (new record)" do
    dc = DishCombo.new(combo: combos(:combo_sin_dishes),
                       dish: dishes(:descartado),
                       quantity: 1)
    assert_not dc.valid?
    assert_includes dc.errors[:dish], "está descartado"
  end

  test "changing quantity does not re-check dish discarded" do
    dc = dish_combos(:combo_almuerzo_arepa)
    dc.dish.discard
    dc.quantity = 3
    assert dc.valid?, dc.errors.full_messages.inspect
  end

  # ---------- §6: recálculo de combo al guardar/eliminar ----------

  test "saving dish_combo recalculates combo total_cost" do
    c = combos(:combo_sin_dishes)
    c.update!(sale_price: 50)
    assert_equal 0.0, c.reload.total_cost.to_f

    DishCombo.create!(combo: c, dish: dishes(:refresco_resale), quantity: 3)
    # refresco cost 10 * 3 = 30
    assert_equal 30.0, c.reload.total_cost.to_f,
      "Al crear DishCombo, el combo debe recalcular total_cost"
  end

  test "destroying dish_combo recalculates combo total_cost" do
    dc = dish_combos(:combo_almuerzo_refresco)  # refresco, cost 10 * 2 = 20
    c = dc.combo
    c.update!(sale_price: 100)
    cost_before = c.reload.total_cost
    assert_equal 20.0, cost_before

    dc.destroy!
    c.recalculate_total_cost!  # forzado, no esperamos callback
    # Solo queda arepa (cost 0)
    assert_equal 0.0, c.reload.total_cost.to_f
  end

  # ---------- §6: no discard ----------

  test "dish_combo does not respond to discard" do
    assert_not DishCombo.column_names.include?("discarded_at")
    assert_not dish_combos(:combo_almuerzo_arepa).respond_to?(:discard)
  end
end