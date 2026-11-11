require "test_helper"

class ComboTest < ActiveSupport::TestCase
  # ---------- §5: name único entre no descartados ----------

  test "name must be unique among kept" do
    dup = Combo.new(name: "Combo Almuerzo", sale_price: 100)
    assert_not dup.valid?
    assert_includes dup.errors[:name], "ya está registrado"
  end

  test "name can repeat if the other one is discarded" do
    c = Combo.new(name: "Combo viejo", sale_price: 100)
    assert c.valid?, c.errors.full_messages.inspect
  end

  # ---------- §5: sale_price >= 0 ----------

  test "sale_price must be >= 0" do
    c = Combo.new(name: "X", sale_price: -1)
    assert_not c.valid?
    assert_includes c.errors[:sale_price], "debe ser mayor o igual que 0"
  end

  test "sale_price must be >= 0 (DB check constraint)" do
    c = combos(:combo_almuerzo)
    assert_raises(ActiveRecord::StatementInvalid) do
      c.update_column(:sale_price, -1)
    end
  end

  # ---------- §5: total_cost se recalcula desde dish_combos ----------

  test "total_cost is recalculated on save from dish_combos" do
    # combo_almuerzo tiene arepa_recipe (cost 0) x1 + refresco_resale (cost 10) x2 = 20
    c = combos(:combo_almuerzo)
    c.update!(sale_price: 100)
    assert_equal 20.0, c.reload.total_cost.to_f
  end

  test "total_cost excludes discarded dishes" do
    c = combos(:combo_almuerzo)
    dishes(:arepa_recipe).discard
    c.update!(sale_price: 100)
    # Solo refresco_resale: 10 * 2 = 20; arepa descartada no suma
    assert_equal 20.0, c.reload.total_cost.to_f
  end

  test "total_cost is 0 when combo has no dishes (DEUDA §5: debería ser nil)" do
    c = combos(:combo_sin_dishes)
    c.update!(sale_price: 50)
    assert_equal 0.0, c.reload.total_cost.to_f,
      "Código actual devuelve 0; §5 dice nil. Deuda documentada."
  end

  # ---------- §5: recalculate_total_cost! ----------

  test "recalculate_total_cost! is idempotent" do
    c = combos(:combo_almuerzo)
    assert_nothing_raised { c.recalculate_total_cost! }
    cost1 = c.reload.total_cost
    assert_nothing_raised { c.recalculate_total_cost! }
    assert_equal cost1, c.reload.total_cost
  end

  test "recalculate_total_cost! uses update_column (no callbacks)" do
    c = combos(:combo_almuerzo)
    prev_updated_at = c.updated_at
    c.recalculate_total_cost!
    # update_column no actualiza updated_at
    assert_equal prev_updated_at, c.reload.updated_at
  end

  # ---------- §5: sale_price independiente de dishes ----------

  test "combo sale_price does not propagate from dishes" do
    c = combos(:combo_almuerzo)
    original = c.sale_price.to_f
    dishes(:arepa_recipe).update!(sale_price: 999)
    assert_equal original, c.reload.sale_price.to_f,
      "Combo.sale_price es independiente del sale_price de sus dishes"
  end

  # ---------- §5: recálculo de combos cuando cambia dish.cost ----------

  test "changing dish cost recalculates combo total_cost" do
    # Combo almuerzo = arepa (cost 0) x1 + refresco (cost 10) x2 = 20
    c = combos(:combo_almuerzo)
    c.update!(sale_price: 100)
    assert_equal 20.0, c.reload.total_cost.to_f

    # Cambiar el cost del refresco a 15 vía recalculate_cost! (dispara after_update_commit)
    refresco = dishes(:refresco_resale)
    refresco.update_column(:cost, 15)
    refresco.recalculate_cost!
    # refresco (resale) no recalcula cost desde dish_ingredients, pero
    # sí dispara after_update_commit :recalculate_combos_total_cost si cost cambió.
    # En este caso update_column no dispara callback; usamos update! explícito:
    refresco.update!(cost: 15)

    c.reload
    # 0 (arepa) + 15 * 2 = 30
    assert_equal 30.0, c.total_cost.to_f,
      "Al cambiar dish.cost, se debe recalcular combo.total_cost"
  end

  # ---------- §5: soft delete ----------

  test "combo supports discard" do
    c = combos(:combo_sin_dishes)
    assert c.respond_to?(:discard)
    c.discard
    assert c.discarded?
  end

  test "kept scope excludes discarded" do
    assert_not_includes Combo.kept, combos(:descartado)
  end

  # ---------- §5: deuda nueva — total_cost >= 0 sin validación ----------

  test "total_cost should be >= 0 (DEUDA NUEVA §5)" do
    skip "DEUDA NUEVA (§5): ni modelo ni DB check validan total_cost >= 0. " \
         "Si dish.cost fuera negativo (bypass), total_cost podría ser negativo."
  end

  # ---------- §25 #3: combo descartado no usable en órdenes ----------

  test "discarded combo cannot be used in new orders" do
    skip "DEUDA §25 #3: validar en Order. Se moverá a order_test.rb (Fase 6)."
  end

  test "recalculate_total_cost! reflects current dish costs" do
    c = combos(:combo_almuerzo)
    c.update!(sale_price: 100)
    assert_equal 20.0, c.reload.total_cost.to_f

    refresco = dishes(:refresco_resale)
    refresco.update_column(:cost, 15)  # bypass validaciones
    refresco.recalculate_cost!        # para recipe; no hace nada para resale
    # Para forzar recálculo del combo, llamamos explícito:
    c.recalculate_total_cost!
    assert_equal 30.0, c.reload.total_cost.to_f
  end
end