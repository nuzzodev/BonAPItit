# test/services/order_details/serve_all_test.rb
require "test_helper"

class OrderDetails::ServeAllTest < ActiveSupport::TestCase
  test "serves all servable details" do
    order = orders(:in_preparation)
    order.order_details.update_all(status: "ready")

    OrderDetails::ServeAll.call(order: order)
    assert_equal "served", order.reload.status
    assert order.order_details.all? { |d| d.reload.status == "served" }
  end

  test "raises if no servable details" do
    order = orders(:open)
    assert_raises(OrderDetails::ServeAll::NoServableDetailsError) do
      OrderDetails::ServeAll.call(order: order)
    end
  end
end