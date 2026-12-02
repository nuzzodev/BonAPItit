# test/models/ingredient_price_history_test.rb
require "test_helper"

class IngredientPriceHistoryTest < ActiveSupport::TestCase
  test "base_price must be >= 0" do
    h = IngredientPriceHistory.new(ingredient: ingredients(:harina_maiz),
                                   base_price: -1, effective_date: Date.current,
                                   origin: "manual_adjustment")
    assert_not h.valid?
    assert_includes h.errors[:base_price], "debe ser mayor o igual que 0"
  end

  test "origin must be in ORIGINS" do
    h = IngredientPriceHistory.new(ingredient: ingredients(:harina_maiz),
                                   base_price: 1, effective_date: Date.current,
                                   origin: "invalid")
    assert_not h.valid?
    assert_includes h.errors[:origin], "no está incluido en la lista"
  end

  test "effective_date must be present" do
    h = IngredientPriceHistory.new(ingredient: ingredients(:harina_maiz),
                                   base_price: 1, effective_date: nil,
                                   origin: "manual_adjustment")
    assert_not h.valid?
    assert_includes h.errors[:effective_date], "no puede estar en blanco"
  end

  test "reference_id is optional" do
    h = IngredientPriceHistory.new(ingredient: ingredients(:harina_maiz),
                                   base_price: 1, effective_date: Date.current,
                                   origin: "manual_adjustment", reference_id: nil)
    assert h.valid?, h.errors.full_messages.inspect
  end

  test "ingredient_price_history does not respond to discard" do
    assert_not IngredientPriceHistory.column_names.include?("discarded_at")
    assert_not IngredientPriceHistory.new.respond_to?(:discard)
  end
end