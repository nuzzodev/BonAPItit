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

  test "applies tax from Setting tax_rate" do
    Setting.find_or_create_by!(key: "tax_rate").update!(value: "0.16")
    order = orders(:served)  # subtotal 100

    Orders::Pay.call(order: order, details: build_payment_details(116.0))

    assert_equal 16.0, order.reload.tax.to_f
    assert_equal 116.0, order.reload.total.to_f
  end

  test "tax is 0 when Setting tax_rate is missing" do
    Setting.find_by(key: "tax_rate")&.destroy
    order = orders(:served)  # subtotal 100

    Orders::Pay.call(order: order, details: build_payment_details(100.0))

    assert_equal 0.0, order.reload.tax.to_f
    assert_equal 100.0, order.reload.total.to_f
  end

  test "creates Payment and PaymentDetails" do
    Setting.find_or_create_by!(key: "tax_rate").update!(value: "0.16")
    order = orders(:served)

    Orders::Pay.call(order: order, details: build_payment_details(116.0))

    assert_equal 1, order.reload.payments.count
    payment = order.payments.first
    assert_equal order.total, payment.total
    assert_equal 1, payment.payment_details.count
  end

  test "raises if details total doesn't match order total" do
    Setting.find_or_create_by!(key: "tax_rate").update!(value: "0.16")
    order = orders(:served)

    assert_raises(Orders::Pay::InvalidPaymentError) do
      Orders::Pay.call(order: order, details: build_payment_details(50.0))
    end
  end

  test "marks order paid" do
    Setting.find_or_create_by!(key: "tax_rate").update!(value: "0.16")
    order = orders(:served)

    Orders::Pay.call(order: order, details: build_payment_details(116.0))

    assert_equal "paid", order.reload.status
  end
end