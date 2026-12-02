# test/services/order_details/start_preparation_test.rb
require "test_helper"

class OrderDetails::StartPreparationTest < ActiveSupport::TestCase
  test "cannot start if not pending" do
    detail = order_details(:in_prep_dish)
    assert_raises(OrderDetails::StartPreparation::InvalidStatusError) do
      OrderDetails::StartPreparation.call(order_detail: detail)
    end
  end

  test "cannot start if order locked" do
    detail = order_details(:paid_dish)
    assert_raises(OrderDetails::StartPreparation::InvalidStatusError) do
      OrderDetails::StartPreparation.call(order_detail: detail)
    end
  end

  test "consumes resale dish stock and creates resale_exit movement" do
    detail = order_details(:pending_dish)
    dish = detail.dish
    stock_before = dish.reload.stock

    OrderDetails::StartPreparation.call(order_detail: detail)

    detail.reload
    assert_equal "in_preparation", detail.status
    assert_equal stock_before - detail.quantity, dish.reload.stock
    movement = StockMovement.find_by(reference: detail, type: "resale_exit")
    assert movement.present?
    assert_equal(-detail.quantity.to_d, movement.base_quantity.to_d)
  end

  test "raises if insufficient resale stock" do
    detail = order_details(:pending_dish)
    detail.dish.update_column(:stock, 0)

    assert_raises(OrderDetails::StartPreparation::InsufficientStockError) do
      OrderDetails::StartPreparation.call(order_detail: detail)
    end
  end

  test "transitions order from open to in_preparation" do
    detail = order_details(:pending_dish)
    assert_equal "open", detail.order.status

    OrderDetails::StartPreparation.call(order_detail: detail)

    assert_equal "in_preparation", detail.order.reload.status
  end
end