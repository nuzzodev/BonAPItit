# test/models/waste_test.rb
require "test_helper"

class WasteTest < ActiveSupport::TestCase
  # ---------- §19: type válido ----------

  test "type must be in TYPES" do
    w = Waste.new(ingredient: ingredients(:harina_maiz), measure: measures(:gramo),
                  quantity: 10, base_quantity: 10, unit_cost_base: 1, value: 10,
                  type: "invalid", status: "pending", date: Date.current)
    assert_not w.valid?
    assert_includes w.errors[:type], "no está incluido en la lista"
  end

  # ---------- §19: status válido ----------

  test "status must be in STATUSES" do
    w = Waste.new(ingredient: ingredients(:harina_maiz), measure: measures(:gramo),
                  quantity: 10, base_quantity: 10, unit_cost_base: 1, value: 10,
                  type: "expiration", status: "invalid", date: Date.current)
    assert_not w.valid?
    assert_includes w.errors[:status], "no está incluido en la lista"
  end

  # ---------- §19: XOR ----------

  test "must have ingredient xor dish" do
    w = Waste.new(ingredient: ingredients(:harina_maiz), dish: dishes(:refresco_resale),
                  measure: measures(:gramo),
                  quantity: 10, base_quantity: 10, unit_cost_base: 1, value: 10,
                  type: "expiration", status: "pending", date: Date.current)
    assert_not w.valid?
    assert_includes w.errors[:base], "debe indicar un ingrediente o un platillo de reventa, pero no ambos"
  end

  # ---------- §19: dish resale ----------

  test "dish must be resale" do
    w = Waste.new(dish: dishes(:arepa_recipe), measure: measures(:unidad),
                  quantity: 1, base_quantity: 1, unit_cost_base: 1, value: 1,
                  type: "expiration", status: "pending", date: Date.current)
    assert_not w.valid?
    assert_includes w.errors[:dish], "debe ser un platillo de reventa"
  end

  # ---------- §19: measure unit para dish ----------

  test "measure must be unit for dish" do
    w = Waste.new(dish: dishes(:refresco_resale), measure: measures(:gramo),
                  quantity: 1, base_quantity: 1, unit_cost_base: 1, value: 1,
                  type: "expiration", status: "pending", date: Date.current)
    assert_not w.valid?
    assert_includes w.errors[:measure], "debe ser de tipo unidad para platillos de reventa"
  end

  # ---------- §19: quantity > 0 ----------

  test "quantity and base_quantity must be > 0" do
    w = Waste.new(ingredient: ingredients(:harina_maiz), measure: measures(:gramo),
                  quantity: 0, base_quantity: 0, unit_cost_base: 1, value: 0,
                  type: "expiration", status: "pending", date: Date.current)
    assert_not w.valid?
    assert_includes w.errors[:quantity], "debe ser mayor que 0"
    assert_includes w.errors[:base_quantity], "debe ser mayor que 0"
  end

  # ---------- §19: value >= 0 ----------

  test "value must be >= 0" do
    w = Waste.new(ingredient: ingredients(:harina_maiz), measure: measures(:gramo),
                  quantity: 1, base_quantity: 1, unit_cost_base: 1, value: -1,
                  type: "expiration", status: "pending", date: Date.current)
    assert_not w.valid?
    assert_includes w.errors[:value], "debe ser mayor o igual que 0"
  end

  # ---------- §19: soft delete ----------

  test "waste supports discard" do
    w = wastes(:pending_ingredient)
    assert w.respond_to?(:discard)
    w.discard
    assert w.discarded?
  end

  test "kept scope excludes discarded" do
    assert_not_includes Waste.kept, wastes(:descartada)
  end
end