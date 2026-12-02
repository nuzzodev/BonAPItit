# test/services/order_details/ready_test.rb
require "test_helper"

class OrderDetails::ReadyTest < ActiveSupport::TestCase
  test "cannot ready if not in_preparation" do
    detail = order_details(:pending_dish)
    assert_raises(OrderDetails::Ready::InvalidStatusError) do
      OrderDetails::Ready.call(order_detail: detail)
    end
  end

  test "marks detail ready" do
    detail = order_details(:in_prep_dish)
    OrderDetails::Ready.call(order_detail: detail)
    assert_equal "ready", detail.reload.status
  end

  test "transitions order to ready when all details are ready or served" do
    order = orders(:in_preparation)
    detail = order.order_details.first
    OrderDetails::Ready.call(order_detail: detail)
    assert_equal "ready", order.reload.status
  end
end