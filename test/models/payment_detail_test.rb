# test/models/payment_detail_test.rb
require "test_helper"

class PaymentDetailTest < ActiveSupport::TestCase
  test "amount must be > 0" do
    pd = PaymentDetail.new(payment: payments(:paid_cash),
                           payment_type: payment_types(:efectivo_bs),
                           amount: 0)
    assert_not pd.valid?
    assert_includes pd.errors[:amount], "debe ser mayor que 0"
  end

  test "reference must be unique per payment_id and payment_type_id" do
    pd = PaymentDetail.new(payment: payments(:paid_cash),
                           payment_type: payment_types(:efectivo_bs),
                           amount: 10,
                           reference: "REF-UNIQUE-TEST")
    pd.save!(validate: false)

    dup = PaymentDetail.new(payment: payments(:paid_cash),
                            payment_type: payment_types(:efectivo_bs),
                            amount: 20,
                            reference: "REF-UNIQUE-TEST")
    assert_not dup.valid?
    assert_includes dup.errors[:reference], "ya está registrado"
  end
end