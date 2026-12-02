# test/services/orders/cancel_test.rb
require "test_helper"

class Orders::CancelTest < ActiveSupport::TestCase
  test "cannot cancel if not open" do
    order = orders(:in_preparation)
    assert_raises(Orders::Cancel::InvalidStatusError) do
      Orders::Cancel.call(order: order)
    end
  end

  test "cannot cancel if details prepared" do
    order = orders(:open)
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                        quantity: 1, unit_price: 20, subtotal: 20,
                        status: "ready")
    assert_raises(Orders::Cancel::InvalidStatusError) do
      Orders::Cancel.call(order: order)
    end
  end

  test "cancels order and all pending details" do
    order = orders(:open)
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                        quantity: 1, unit_price: 20, subtotal: 20,
                        status: "pending")

    Orders::Cancel.call(order: order)

    assert_equal "cancelled", order.reload.status
    assert order.order_details.all? { |d| d.reload.status == "cancelled" }
  end
end