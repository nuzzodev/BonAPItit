# test/controllers/payments_controller_test.rb
require "test_helper"

class PaymentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    Setting.find_or_create_by!(key: "tax_rate").update!(value: "0")
  end

  test "cajero can pay served order" do
    order = orders(:served)
    order.order_details.update_all(status: "served")
    order.recalculate_totals!
    sign_in users(:cajero)

    payment_type = payment_types(:efectivo_bs)
    assert_difference "Payment.count", 1 do
      post order_payments_path(order), params: {
        payment: {
          payment_details_attributes: {
            "0" => { payment_type_id: payment_type.id, amount: order.total, reference: "" }
          }
        }
      }
    end
    assert_redirected_to order_path(order)
    assert_equal "paid", order.reload.status
  end

  test "payment uses the order's frozen tax even if Setting changes" do
    order = orders(:served)
    order.order_details.update_all(status: "served")
    order.update!(tax_rate: 0.16) # subtotal 100 + IVA 16
    Setting.find_by(key: "tax_rate").update!(value: "0.20")
    sign_in users(:cajero)

    assert_difference "Payment.count", 1 do
      post order_payments_path(order), params: {
        payment: {
          payment_details_attributes: {
            "0" => { payment_type_id: payment_types(:efectivo_bs).id, amount: 116, reference: "" }
          }
        }
      }
    end

    assert_redirected_to order_path(order)
    order.reload
    assert_equal 16.0, order.tax.to_f
    assert_equal 116.0, order.total.to_f
    assert_equal 116.0, order.payments.first.total.to_f
  end

  test "paying does not auto-serve pending details" do
    order = orders(:served)
    order.order_details.update_all(status: "in_preparation")
    order.update_columns(total: 100)
    sign_in users(:cajero)

    assert_no_difference "Payment.count" do
      post order_payments_path(order), params: {
        payment: {
          payment_details_attributes: {
            "0" => { payment_type_id: payment_types(:efectivo_bs).id, amount: 100, reference: "" }
          }
        }
      }
    end

    assert_response :unprocessable_entity
    assert_equal "in_preparation", order.order_details.first.reload.status
  end

  test "cajero cannot pay non-served order" do
    order = orders(:open)
    sign_in users(:cajero)
    post order_payments_path(order), params: {
      payment: {
        payment_details_attributes: {
          "0" => { payment_type_id: payment_types(:efectivo_bs).id, amount: 100, reference: "" }
        }
      }
    }
    assert_response :unprocessable_entity
  end

  test "cocinero cannot create payment" do
    order = orders(:served)
    sign_in users(:cocinero)
    post order_payments_path(order), params: {
      payment: {
        payment_details_attributes: {
          "0" => { payment_type_id: payment_types(:efectivo_bs).id, amount: order.total, reference: "" }
        }
      }
    }
    assert_redirected_to root_path
  end
end