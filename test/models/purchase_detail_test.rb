# test/models/purchase_detail_test.rb
require "test_helper"

class PurchaseDetailTest < ActiveSupport::TestCase
  # ---------- §10: XOR ingrediente / dish resale ----------

  test "must have ingredient xor dish" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            ingredient: ingredients(:harina_maiz),
                            dish: dishes(:refresco_resale),
                            measure: measures(:gramo),
                            quantity: 10, base_quantity: 10,
                            unit_cost_purchase: 1, unit_cost_base: 1)
    assert_not pd.valid?
    assert_includes pd.errors[:base], "debe indicar un ingrediente o un platillo de reventa, pero no ambos"
  end

  test "must have ingredient or dish (not neither)" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            measure: measures(:gramo),
                            quantity: 10, base_quantity: 10,
                            unit_cost_purchase: 1, unit_cost_base: 1)
    assert_not pd.valid?
    assert_includes pd.errors[:base], "debe indicar un ingrediente o un platillo de reventa, pero no ambos"
  end

  # ---------- §10: dish debe ser resale ----------

  test "dish must be resale" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            dish: dishes(:arepa_recipe),
                            measure: measures(:unidad),
                            quantity: 1, base_quantity: 1,
                            unit_cost_purchase: 1, unit_cost_base: 1)
    assert_not pd.valid?
    assert_includes pd.errors[:dish], "debe ser un platillo de reventa"
  end

  # ---------- §10: measure unit para dish ----------

  test "measure must be unit for dish" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            dish: dishes(:refresco_resale),
                            measure: measures(:gramo),
                            quantity: 1, base_quantity: 1,
                            unit_cost_purchase: 1, unit_cost_base: 1)
    assert_not pd.valid?
    assert_includes pd.errors[:measure], "debe ser de tipo unidad para platillos de reventa"
  end

  # ---------- §10: measure match type para ingrediente ----------

  test "measure must match ingredient base_measure type" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            ingredient: ingredients(:harina_maiz),  # mass
                            measure: measures(:mililitro),          # volume
                            quantity: 10, base_quantity: 10,
                            unit_cost_purchase: 1, unit_cost_base: 1)
    assert_not pd.valid?
    assert_includes pd.errors[:measure], "debe ser del mismo tipo que la medida base del ingrediente"
  end

  # ---------- §10: cantidades > 0 ----------

  test "quantity and base_quantity must be > 0" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            ingredient: ingredients(:harina_maiz),
                            measure: measures(:gramo),
                            quantity: 0, base_quantity: 0,
                            unit_cost_purchase: 1, unit_cost_base: 1)
    assert_not pd.valid?
    assert_includes pd.errors[:quantity], "debe ser mayor que 0"
    assert_includes pd.errors[:base_quantity], "debe ser mayor que 0"
  end

  # ---------- §10: costos >= 0 ----------

  test "unit_cost_purchase and unit_cost_base must be >= 0" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            ingredient: ingredients(:harina_maiz),
                            measure: measures(:gramo),
                            quantity: 10, base_quantity: 10,
                            unit_cost_purchase: -1, unit_cost_base: -1)
    assert_not pd.valid?
    assert_includes pd.errors[:unit_cost_purchase], "debe ser mayor o igual que 0"
    assert_includes pd.errors[:unit_cost_base], "debe ser mayor o igual que 0"
  end

  # ---------- §10: fórmulas exactas ----------

  test "base_quantity must equal quantity * measure.factor_base (6 decimals)" do
    # 2.5 kg = 2500 g
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            ingredient: ingredients(:harina_maiz),
                            measure: measures(:kilogramo),  # factor 1000
                            quantity: 2.5, base_quantity: 2500.0,
                            unit_cost_purchase: 1, unit_cost_base: 0.001)
    assert pd.valid?, pd.errors.full_messages.inspect
  end

  test "base_quantity mismatch fails" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            ingredient: ingredients(:harina_maiz),
                            measure: measures(:kilogramo),  # factor 1000
                            quantity: 2.5, base_quantity: 1000.0,  # incorrecto
                            unit_cost_purchase: 1, unit_cost_base: 0.001)
    assert_not pd.valid?
    assert_includes pd.errors[:base_quantity], "debe ser igual a la cantidad por el factor de la medida"
  end

  test "unit_cost_base must equal unit_cost_purchase / factor (6 decimals)" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            ingredient: ingredients(:harina_maiz),
                            measure: measures(:kilogramo),  # factor 1000
                            quantity: 2.5, base_quantity: 2500.0,
                            unit_cost_purchase: 1000.0, unit_cost_base: 1.0)
    assert pd.valid?, pd.errors.full_messages.inspect
  end

  test "unit_cost_base mismatch fails" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            ingredient: ingredients(:harina_maiz),
                            measure: measures(:kilogramo),
                            quantity: 2.5, base_quantity: 2500.0,
                            unit_cost_purchase: 1000.0, unit_cost_base: 2.0)  # incorrecto
    assert_not pd.valid?
    assert_includes pd.errors[:unit_cost_base], "debe ser igual al costo unitario de compra dividido por el factor"
  end

  # ---------- §10: inmutabilidad ----------

  test "cannot update" do
    pd = purchase_details(:reciente_harina)
    pd.quantity = 999
    assert_not pd.valid?
    assert_includes pd.errors[:base], "los detalles de compra no se pueden editar; anule la compra y regístrela nuevamente"
  end

  test "cannot destroy" do
    pd = purchase_details(:reciente_harina)
    assert_raises(ActiveRecord::RecordNotDestroyed) { pd.destroy! }
  end

  # ---------- §10: purchase must be kept ----------

  test "cannot create detail on discarded purchase" do
    pd = PurchaseDetail.new(purchase: purchases(:descartada),
                            ingredient: ingredients(:harina_maiz),
                            measure: measures(:gramo),
                            quantity: 10, base_quantity: 10,
                            unit_cost_purchase: 1, unit_cost_base: 1)
    assert_not pd.valid?
    assert_includes pd.errors[:purchase], "está anulada"
  end

  # ---------- §10: price history al crear ----------

  test "creates IngredientPriceHistory on create if price differs" do
    skip "after_create es callback transaccional; se testea en purchase_callback_test con use_transactional_tests = false"
  end

  test "does not create IngredientPriceHistory if price equals current" do
    skip "Idem: callback transaccional. Fase 8."
  end
end