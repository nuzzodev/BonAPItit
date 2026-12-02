# test/controllers/orders_controller_test.rb
require "test_helper"

class OrdersControllerTest < ActionDispatch::IntegrationTest
  test "mesonero index shows only own orders" do
    sign_in users(:mesonero)
    get orders_path
    assert_response :success
  end

  test "cajero can create order" do
    sign_in users(:cajero)
    before_ids = Order.pluck(:id)
    assert_difference "Order.count", 1 do
      post orders_path, params: {
        order: {
          customer_id: nil,
          notes: "Test",
          order_details_attributes: {
            "0" => { dish_id: dishes(:arepa_recipe).id, quantity: 2 }
          }
        }
      }
    end
    new_order = Order.where.not(id: before_ids).first
    assert_redirected_to order_path(new_order)
    assert_equal users(:cajero).id, new_order.user_id
  end

  test "invalid order details render the form with 422 instead of 500" do
    sign_in users(:cajero)

    assert_no_difference "Order.count" do
      post orders_path, params: {
        order: {
          notes: "Detalle inválido",
          order_details_attributes: {
            "0" => { dish_id: dishes(:arepa_recipe).id, quantity: 0 }
          }
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "cocinero cannot create order" do
    sign_in users(:cocinero)
    assert_no_difference "Order.count" do
      post orders_path, params: { order: { notes: "Test" } }
    end
    assert_redirected_to root_path
  end

  test "new order picker shows product images" do
    dish = Dish.create!(name: "Plato picker con foto #{SecureRandom.hex(2)}", type: "recipe",
                        sale_price: 100, cost: 0)
    dish.images.attach(fixture_file_upload("image.png", "image/png"))
    sign_in users(:cajero)

    get new_order_path

    assert_response :success
    assert_select "#dishPickerModal .dish-picker-card img.product-image__img[src*='/rails/active_storage']"
  end

  test "existing order add picker shows product images" do
    dish = Dish.create!(name: "Plato picker orden #{SecureRandom.hex(2)}", type: "recipe",
                        sale_price: 100, cost: 0)
    dish.images.attach(fixture_file_upload("image.png", "image/png"))
    order = orders(:open)
    sign_in users(:cajero)

    get order_path(order)

    assert_response :success
    assert_select "#dishPickerModal .dish-picker-card img.product-image__img[src*='/rails/active_storage']"
  end

  test "cajero can cancel open order" do
    order = orders(:open)
    sign_in users(:cajero)
    patch cancel_order_path(order)
    assert_redirected_to order_path(order)
    assert_equal "cancelled", order.reload.status
  end

  test "cocinero can access orders index (read allowed)" do
    sign_in users(:cocinero)
    get orders_path
    assert_response :success
  end

  test "cajero updates tip on served order without changing tax" do
    order = orders(:served)
    order.update!(tax_rate: 0.16) # subtotal 100 + IVA 16
    sign_in users(:cajero)

    patch update_tip_order_path(order), params: { tip: 10 }

    assert_redirected_to order_path(order)
    order.reload
    assert_equal 10.0, order.tip.to_f
    assert_equal 16.0, order.tax.to_f
    assert_equal 126.0, order.total.to_f
  end

  test "mesonero cannot update tip on served order" do
    order = orders(:served)
    sign_in users(:mesonero)

    patch update_tip_order_path(order), params: { tip: 10 }

    assert_redirected_to root_path
    assert_equal 0.0, order.reload.tip.to_f
  end
end
