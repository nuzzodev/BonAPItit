# test/integration/xor_consistency_test.rb
require "test_helper"

class XorConsistencyTest < ActiveSupport::TestCase
  test "PurchaseDetail XOR ingredient/dish" do
    pd = PurchaseDetail.new(purchase: purchases(:reciente),
                            ingredient: ingredients(:harina_maiz),
                            dish: dishes(:refresco_resale),
                            measure: measures(:gramo),
                            quantity: 10, base_quantity: 10,
                            unit_cost_purchase: 1, unit_cost_base: 1)
    assert_not pd.valid?
    assert_includes pd.errors[:base], "debe indicar un ingrediente o un platillo de reventa, pero no ambos"
  end

  test "StockMovement XOR ingredient/dish" do
    m = StockMovement.new(ingredient: ingredients(:harina_maiz),
                          dish: dishes(:refresco_resale),
                          measure: measures(:gramo),
                          quantity: 10, base_quantity: 10,
                          type: "purchase", date: Time.current)
    assert_not m.valid?
    assert_includes m.errors[:base], "debe indicar un ingrediente o un platillo de reventa, pero no ambos"
  end

  test "Waste XOR ingredient/dish" do
    w = Waste.new(ingredient: ingredients(:harina_maiz),
                  dish: dishes(:refresco_resale),
                  measure: measures(:gramo),
                  quantity: 10, base_quantity: 10,
                  unit_cost_base: 1, value: 10,
                  type: "expiration", status: "pending", date: Date.current)
    assert_not w.valid?
    assert_includes w.errors[:base], "debe indicar un ingrediente o un platillo de reventa, pero no ambos"
  end

  test "OrderDetail XOR dish/combo" do
    od = OrderDetail.new(order: orders(:open),
                         dish: dishes(:refresco_resale),
                         combo: combos(:combo_almuerzo),
                         quantity: 1, unit_price: 10, subtotal: 10,
                         status: "pending")
    assert_not od.valid?
    assert_includes od.errors[:base], "debe indicar exactamente un platillo o un combo"
  end

  test "SalePriceHistory XOR dish/combo" do
    h = SalePriceHistory.new(dish: dishes(:refresco_resale),
                             combo: combos(:combo_almuerzo),
                             new_price: 100, date: Date.current)
    assert_not h.valid?
    assert_includes h.errors[:base], "debe indicar exactamente un platillo o un combo"
  end
end