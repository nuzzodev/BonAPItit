# test/models/payment_test.rb
require "test_helper"

class PaymentTest < ActiveSupport::TestCase
  test "details must sum to total" do
    p = Payment.new(order: orders(:served), total: 100, date: Time.current)
    p.payment_details.build(payment_type: payment_types(:efectivo_bs), amount: 50)
    assert_not p.valid?
    assert_includes p.errors[:total], "debe ser igual a la suma de los detalles de pago"
  end

  test "total must equal order total" do
    p = Payment.new(order: orders(:paid), total: 100, date: Time.current)
    p.payment_details.build(payment_type: payment_types(:efectivo_bs), amount: 100)
    # order.paid.total = 60, payment 100 != 60
    assert_not p.valid?
    assert_includes p.errors[:total], "debe ser igual al total de la orden"
  end

  test "payment cannot be modified after creation" do
    order = orders(:served)
    payment = Payment.create!(
      order: order,
      total: order.total,
      date: Time.current,
      payment_details_attributes: [
        { payment_type_id: payment_types(:efectivo_bs).id, amount: order.total }
      ]
    )

    assert_not payment.update(date: 1.minute.ago)
    assert_includes payment.errors[:base], "un pago registrado no puede modificarse"
  end

  test "payment cannot be destroyed" do
    payment = payments(:paid_cash)

    assert_not payment.destroy
    assert_includes payment.errors[:base], "un pago registrado no puede eliminarse"
  end
end
