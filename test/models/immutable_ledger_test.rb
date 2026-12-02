# test/models/immutable_ledger_test.rb
require "test_helper"

class ImmutableLedgerTest < ActiveSupport::TestCase
  test "stock movements cannot be updated or destroyed" do
    movement = StockMovement.create!(
      type: "purchase",
      quantity: 10,
      base_quantity: 10,
      measure: measures(:gramo),
      date: Time.current,
      ingredient: ingredients(:harina_maiz)
    )

    assert_not movement.update(quantity: 99)
    assert_includes movement.errors[:base], "un registro de historial no puede modificarse"

    movement.reload
    assert_not movement.destroy
    assert_includes movement.errors[:base], "un registro de historial no puede eliminarse"
    assert StockMovement.exists?(movement.id)
  end

  test "ingredient price histories cannot be updated or destroyed" do
    history = IngredientPriceHistory.create!(
      ingredient: ingredients(:harina_maiz),
      base_price: 1,
      effective_date: Date.current,
      origin: "manual_adjustment"
    )

    assert_not history.update(base_price: 2)
    assert_includes history.errors[:base], "un registro de historial no puede modificarse"

    history.reload
    assert_not history.destroy
    assert_includes history.errors[:base], "un registro de historial no puede eliminarse"
    assert IngredientPriceHistory.exists?(history.id)
  end

  test "sale price histories cannot be updated or destroyed" do
    history = sale_price_histories(:dish_history)

    assert_not history.update(new_price: 999)
    assert_includes history.errors[:base], "un registro de historial no puede modificarse"

    history.reload
    assert_not history.destroy
    assert_includes history.errors[:base], "un registro de historial no puede eliminarse"
    assert SalePriceHistory.exists?(history.id)
  end
end
