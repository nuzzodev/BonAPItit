# test/services/stock_movements/adjust_test.rb
require "test_helper"

class StockMovements::AdjustTest < ActiveSupport::TestCase
  test "positive adjustment increases stock" do
    ing = ingredients(:harina_maiz)
    before = ing.stock

    StockMovements::Adjust.call(
      ingredient: ing, measure: measures(:gramo),
      quantity: 100, reason: "Test", created_by: users(:gerente)
    )

    assert_equal before + 100, ing.reload.stock
    assert StockMovement.exists?(reference: nil, type: "adjustment_positive",
                                 ingredient: ing, notes: "Ajuste manual: Test")
  end

  test "negative adjustment decreases stock" do
    ing = ingredients(:harina_maiz)
    before = ing.stock

    StockMovements::Adjust.call(
      ingredient: ing, measure: measures(:gramo),
      quantity: -50, reason: "Test", created_by: users(:gerente)
    )

    assert_equal before - 50, ing.reload.stock
    assert StockMovement.exists?(reference: nil, type: "adjustment_negative",
                                 ingredient: ing, notes: "Ajuste manual: Test")
  end

  test "raises if insufficient stock for negative adjustment" do
    ing = ingredients(:harina_maiz)
    ing.update_column(:stock, 10)

    assert_raises(StockMovements::Adjust::InsufficientStockError) do
      StockMovements::Adjust.call(
        ingredient: ing, measure: measures(:gramo),
        quantity: -100, reason: "Test", created_by: users(:gerente)
      )
    end
  end

  test "raises if quantity is zero" do
    assert_raises(StockMovements::Adjust::InvalidAdjustmentError) do
      StockMovements::Adjust.call(
        ingredient: ingredients(:harina_maiz), measure: measures(:gramo),
        quantity: 0, reason: "Test", created_by: users(:gerente)
      )
    end
  end

  test "raises if reason is blank" do
    assert_raises(StockMovements::Adjust::InvalidAdjustmentError) do
      StockMovements::Adjust.call(
        ingredient: ingredients(:harina_maiz), measure: measures(:gramo),
        quantity: 10, reason: "", created_by: users(:gerente)
      )
    end
  end

  test "cannot adjust date in the past without justification (DEUDA §25 #10)" do
    skip "DEUDA §25 #10: StockMovements::Adjust no valida date pasada."
  end
end