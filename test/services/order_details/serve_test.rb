# test/services/order_details/serve_test.rb
require "test_helper"

class OrderDetails::ServeTest < ActiveSupport::TestCase
  test "cannot serve if pending" do
    detail = order_details(:pending_dish)
    assert_raises(OrderDetails::Serve::InvalidStatusError) do
      OrderDetails::Serve.call(order_detail: detail)
    end
  end

  test "serves detail from ready" do
    detail = order_details(:in_prep_dish)
    detail.update_column(:status, "ready")

    OrderDetails::Serve.call(order_detail: detail)
    assert_equal "served", detail.reload.status
  end

  test "can serve from in_preparation (relaxed)" do
    detail = order_details(:in_prep_dish)
    OrderDetails::Serve.call(order_detail: detail)
    assert_equal "served", detail.reload.status
  end

  test "transitions order to served when all details served" do
    order = orders(:in_preparation)
    detail = order.order_details.first
    detail.update_column(:status, "ready")

    OrderDetails::Serve.call(order_detail: detail)
    assert_equal "served", order.reload.status
  end
end