# test/models/stock_movement_test.rb
require "test_helper"

class StockMovementTest < ActiveSupport::TestCase
  def build_movement(attrs = {})
    defaults = {
      type: "purchase",
      quantity: 10, base_quantity: 10,
      measure: measures(:gramo),
      date: Time.current,
      ingredient: ingredients(:harina_maiz)
    }
    StockMovement.new(defaults.merge(attrs))
  end

  # ---------- §16: type válido ----------

  test "type must be in TYPES" do
    m = build_movement(type: "invalid")
    assert_not m.valid?
    assert_includes m.errors[:type], "no está incluido en la lista"
  end

  # ---------- §16: type match item ----------

  test "ingredient only accepts INGREDIENT_TYPES" do
    m = build_movement(type: "resale_entry", ingredient: ingredients(:harina_maiz), dish: nil)
    assert_not m.valid?
    assert_includes m.errors[:type], "no es válido para un ingrediente"
  end

  test "dish resale only accepts DISH_TYPES" do
    m = build_movement(type: "purchase", ingredient: nil, dish: dishes(:refresco_resale),
                       measure: measures(:unidad))
    assert_not m.valid?
    assert_includes m.errors[:type], "no es válido para un platillo de reventa"
  end

  # ---------- §16: XOR ----------

  test "must have ingredient xor dish" do
    m = build_movement(ingredient: ingredients(:harina_maiz), dish: dishes(:refresco_resale))
    assert_not m.valid?
    assert_includes m.errors[:base], "debe indicar un ingrediente o un platillo de reventa, pero no ambos"
  end

  test "must have ingredient or dish (not neither)" do
    m = build_movement(ingredient: nil, dish: nil)
    assert_not m.valid?
    assert_includes m.errors[:base], "debe indicar un ingrediente o un platillo de reventa, pero no ambos"
  end

  # ---------- §16: dish resale ----------

  test "dish must be resale" do
    m = build_movement(ingredient: nil, dish: dishes(:arepa_recipe), measure: measures(:unidad))
    assert_not m.valid?
    assert_includes m.errors[:dish], "debe ser un platillo de reventa"
  end

  # ---------- §16: measure unit para dish ----------

  test "measure must be unit for dish" do
    m = build_movement(ingredient: nil, dish: dishes(:refresco_resale), type: "resale_entry",
                       measure: measures(:gramo))
    assert_not m.valid?
    assert_includes m.errors[:measure], "debe ser de tipo unidad para platillos de reventa"
  end

  # ---------- §16: quantity/base_quantity obligatorios ----------

  test "quantity and base_quantity must be present" do
    m = build_movement(quantity: nil, base_quantity: nil)
    assert_not m.valid?
    assert_includes m.errors[:quantity], "no puede estar en blanco"
    assert_includes m.errors[:base_quantity], "no puede estar en blanco"
  end

  # ---------- §16: date obligatorio ----------

  test "date must be present" do
    m = build_movement(date: nil)
    assert_not m.valid?
    assert_includes m.errors[:date], "no puede estar en blanco"
  end

  # ---------- §16: no discard ----------

  test "stock_movement does not respond to discard" do
    assert_not StockMovement.column_names.include?("discarded_at")
    assert_not StockMovement.new.respond_to?(:discard)
  end
end