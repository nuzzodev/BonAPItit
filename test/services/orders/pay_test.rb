# test/services/orders/pay_test.rb
require "test_helper"

class Orders::PayTest < ActiveSupport::TestCase
  def build_payment_details(amount)
    [{ payment_type_id: payment_types(:efectivo_bs).id, amount: amount }]
  end

  test "cannot pay if not served" do
    order = orders(:open)
    assert_raises(Orders::Pay::InvalidStatusError) do
      Orders::Pay.call(order: order, details: build_payment_details(order.total))
    end
  end

  test "cannot pay if already paid (status)" do
    order = orders(:paid)
    assert_raises(Orders::Pay::InvalidStatusError) do
      Orders::Pay.call(order: order, details: build_payment_details(order.total))
    end
  end

  test "cannot pay if order already has a payment (edge case)" do
    order = orders(:served)
    order.payments.new(total: order.total, date: Time.current).save!(validate: false)

    assert_raises(Orders::Pay::InvalidPaymentError) do
      Orders::Pay.call(order: order, details: build_payment_details(order.total))
    end
  end

  test "cannot pay while details are not served" do
    order = orders(:served)
    order.order_details.update_all(status: "in_preparation")

    assert_raises(Orders::Pay::InvalidStatusError) do
      Orders::Pay.call(order: order, details: build_payment_details(order.total))
    end
  end

  test "uses the order's frozen tax_rate, not the current Setting" do
    Setting.find_or_create_by!(key: "tax_rate").update!(value: "0.16")
    order = orders(:served) # subtotal 100
    order.update!(tax_rate: 0.16)

    # La tasa global cambia después de crear la orden.
    Setting.find_by(key: "tax_rate").update!(value: "0.20")

    Orders::Pay.call(order: order, details: build_payment_details(116.0))

    assert_equal 16.0, order.reload.tax.to_f
    assert_equal 116.0, order.reload.total.to_f
  end

  test "uses the order's frozen tax_rate when Setting is missing" do
    Setting.find_by(key: "tax_rate")&.destroy
    order = orders(:served)
    order.update!(tax_rate: 0.16)

    Orders::Pay.call(order: order, details: build_payment_details(116.0))

    assert_equal 16.0, order.reload.tax.to_f
    assert_equal 116.0, order.reload.total.to_f
  end

  test "creates Payment and PaymentDetails with the frozen order total" do
    order = orders(:served)
    order.update!(tax_rate: 0.16)

    Orders::Pay.call(order: order, details: build_payment_details(116.0))

    assert_equal 1, order.reload.payments.count
    payment = order.payments.first
    assert_equal order.total, payment.total
    assert_equal 1, payment.payment_details.count
  end

  test "payment does not recalculate subtotal, tax, tip or total" do
    order = orders(:served)
    order.update!(tax_rate: 0.16, tip: 5)
    expected_total = order.total

    Orders::Pay.call(order: order, details: build_payment_details(expected_total))

    order.reload
    assert_equal 100.0, order.subtotal.to_f
    assert_equal 16.0, order.tax.to_f
    assert_equal 5.0, order.tip.to_f
    assert_equal 121.0, order.total.to_f
  end

  test "raises if details total doesn't match order total" do
    order = orders(:served)
    order.update!(tax_rate: 0.16)

    assert_raises(Orders::Pay::InvalidPaymentError) do
      Orders::Pay.call(order: order, details: build_payment_details(50.0))
    end
  end

  test "marks order paid" do
    order = orders(:served)
    order.update!(tax_rate: 0.16)

    Orders::Pay.call(order: order, details: build_payment_details(116.0))

    assert_equal "paid", order.reload.status
  end
end
