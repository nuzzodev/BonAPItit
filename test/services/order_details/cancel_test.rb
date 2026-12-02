# test/services/order_details/cancel_test.rb
require "test_helper"

class OrderDetails::CancelTest < ActiveSupport::TestCase
  test "cannot cancel non-pending detail" do
    detail = order_details(:in_prep_dish)
    assert_raises(OrderDetails::Cancel::InvalidStatusError) do
      OrderDetails::Cancel.call(order_detail: detail)
    end
  end

  test "cancels pending detail" do
    detail = order_details(:pending_dish)
    OrderDetails::Cancel.call(order_detail: detail)
    assert_equal "cancelled", detail.reload.status
  end

  test "cannot cancel in locked order" do
    detail = order_details(:paid_dish)
    assert_raises(OrderDetails::Cancel::InvalidStatusError) do
      OrderDetails::Cancel.call(order_detail: detail)
    end
  end
end