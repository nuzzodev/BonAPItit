# test/integration/stock_consistency_test.rb
require "test_helper"

class StockConsistencyTest < ActiveSupport::TestCase
  parallelize(workers: 1)

  setup do
    # Resetear stock a 0 para que stock == suma de movements.
    # Con use_transactional_tests = true (default), se revierte al final.
    # Importante: solo dishes resale tienen stock (los recipe no).
    Ingredient.update_all(stock: 0)
    Dish.where(type: "resale").update_all(stock: 0)
  end

  def assert_stock_consistent(item, label)
    movements_sum = StockMovement.where(
      item.is_a?(Ingredient) ? { ingredient_id: item.id } : { dish_id: item.id }
    ).sum(:base_quantity).to_d
    assert_equal item.reload.stock.to_d, movements_sum,
      "#{label}: stock (#{item.stock}) != suma de movements (#{movements_sum})"
  end

  test "purchase increases stock and creates purchase movement" do
    ing = ingredients(:harina_maiz)
    assert_equal 0, ing.reload.stock

    Purchases::Create.call(
      supplier: suppliers(:proveedor_nacional),
      payment_type: payment_types(:efectivo_bs),
      date: Date.current,
      details: [{ ingredient: ing, measure: measures(:gramo),
                  quantity: 100, unit_cost_purchase: 2 }],
      invoice_number: "SC-#{SecureRandom.hex(4)}"
    )

    assert_equal 100, ing.reload.stock
    assert_stock_consistent(ing, "post-purchase")
  end

  test "start_preparation decreases stock and creates sale_consumption" do
    dish = dishes(:refresco_resale)
    dish.update_column(:stock, 10)

    order = Order.create!(user: users(:mesonero), status: "open",
                          opened_at: Time.current,
                          subtotal: 0, tax: 0, tip: 0, total: 0)
    detail = OrderDetail.create!(order: order, dish: dish,
                                 quantity: 2, unit_price: 20, subtotal: 40,
                                 status: "pending")

    OrderDetails::StartPreparation.call(order_detail: detail)

    assert_equal 8, dish.reload.stock
    movements_delta = StockMovement.where(dish_id: dish.id).sum(:base_quantity).to_d
    assert_equal(-2, movements_delta.to_f,
      "sale_consumption debe crear un movement de -2")
  end

  test "approve waste decreases stock and creates waste movement" do
    waste = wastes(:pending_ingredient)
    ing = waste.ingredient

    Purchases::Create.call(
      supplier: suppliers(:proveedor_nacional),
      payment_type: payment_types(:efectivo_bs),
      date: Date.current,
      details: [{ ingredient: ing, measure: measures(:gramo),
                  quantity: 100, unit_cost_purchase: 1 }],
      invoice_number: "SC-W-#{SecureRandom.hex(4)}"
    )
    before = ing.reload.stock

    Wastes::Approve.call(waste: waste, approved_by: users(:gerente))

    assert_equal before - waste.base_quantity, ing.reload.stock
    assert_stock_consistent(ing, "post-waste-approve")
  end

  test "positive adjustment increases stock and creates movement" do
    ing = ingredients(:harina_maiz)
    StockMovements::Adjust.call(
      ingredient: ing, measure: measures(:gramo),
      quantity: 50, reason: "Test", created_by: users(:gerente)
    )
    assert_equal 50, ing.reload.stock
    assert_stock_consistent(ing, "post-positive-adjust")
  end

  test "negative adjustment decreases stock and creates movement" do
    ing = ingredients(:harina_maiz)
    StockMovements::Adjust.call(
      ingredient: ing, measure: measures(:gramo),
      quantity: 50, reason: "Test", created_by: users(:gerente)
    )
    StockMovements::Adjust.call(
      ingredient: ing, measure: measures(:gramo),
      quantity: -30, reason: "Test", created_by: users(:gerente)
    )
    assert_equal 20, ing.reload.stock
    assert_stock_consistent(ing, "post-negative-adjust")
  end
end