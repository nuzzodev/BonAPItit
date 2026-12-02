# test/controllers/order_details_controller_test.rb
require "test_helper"

class OrderDetailsControllerTest < ActionDispatch::IntegrationTest
  test "mesonero can create detail on own order" do
    order = orders(:open)
    order.update!(user: users(:mesonero))
    sign_in users(:mesonero)
    assert_difference "OrderDetail.count", 1 do
      post order_order_details_path(order), params: {
        order_detail: { dish_id: dishes(:refresco_resale).id, quantity: 1 }
      }
    end
    assert_redirected_to order_path(order)
  end

  test "cocinero can start preparation" do
    detail = order_details(:pending_dish)
    sign_in users(:cocinero)
    patch start_preparation_order_order_detail_path(detail.order, detail)
    assert_redirected_to order_path(detail.order)
    assert_equal "in_preparation", detail.reload.status
  end

  test "cocinero returns to kds after starting preparation" do
    detail = order_details(:pending_dish)
    sign_in users(:cocinero)
    patch start_preparation_order_order_detail_path(detail.order, detail, return_to: "kds")
    assert_redirected_to kds_path
    assert_equal "in_preparation", detail.reload.status
  end

  test "cocinero returns to kds after marking a detail ready" do
    detail = order_details(:in_prep_dish)
    sign_in users(:cocinero)
    patch ready_order_order_detail_path(detail.order, detail, return_to: "kds")
    assert_redirected_to kds_path
    assert_equal "ready", detail.reload.status
  end

  test "cajero cannot start preparation" do
    detail = order_details(:pending_dish)
    sign_in users(:cajero)
    patch start_preparation_order_order_detail_path(detail.order, detail)
    assert_redirected_to root_path
    assert_equal "No tienes permiso para acceder a esta sección.", flash[:alert]
  end

  test "mesonero can cancel own pending detail" do
    detail = order_details(:pending_dish)
    detail.order.update!(user: users(:mesonero))
    sign_in users(:mesonero)
    patch cancel_order_order_detail_path(detail.order, detail)
    assert_redirected_to order_path(detail.order)
    assert_equal "cancelled", detail.reload.status
  end
end
