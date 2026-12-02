# test/models/sale_price_history_test.rb
require "test_helper"

class SalePriceHistoryTest < ActiveSupport::TestCase
  test "XOR dish / combo" do
    h = SalePriceHistory.new(dish: dishes(:refresco_resale), combo: combos(:combo_almuerzo),
                             new_price: 100, date: Date.current)
    assert_not h.valid?
    assert_includes h.errors[:base], "debe indicar exactamente un platillo o un combo"
  end

  test "new_price must be >= 0" do
    h = SalePriceHistory.new(dish: dishes(:refresco_resale),
                             new_price: -1, date: Date.current)
    assert_not h.valid?
    assert_includes h.errors[:new_price], "debe ser mayor o igual que 0"
  end

  test "date must be present" do
    h = SalePriceHistory.new(dish: dishes(:refresco_resale),
                             new_price: 10, date: nil)
    assert_not h.valid?
    assert_includes h.errors[:date], "no puede estar en blanco"
  end

  test "previous_price can be nil" do
    h = SalePriceHistory.new(dish: dishes(:refresco_resale),
                             previous_price: nil, new_price: 10, date: Date.current)
    assert h.valid?, h.errors.full_messages.inspect
  end

  test "sale_price_history does not respond to discard" do
    assert_not SalePriceHistory.column_names.include?("discarded_at")
    assert_not SalePriceHistory.new.respond_to?(:discard)
  end
end