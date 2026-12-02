# test/models/payment_type_test.rb
require "test_helper"

class PaymentTypeTest < ActiveSupport::TestCase
  # §15: name único entre no descartados
  test "name must be unique among kept" do
    dup = PaymentType.new(name: "Zelle")
    assert_not dup.valid?
    assert_includes dup.errors[:name], "ya está registrado"
  end

  test "name can repeat if the other one is discarded" do
    pt = PaymentType.new(name: "Efectivo viejo") # existe pero discarded
    assert pt.valid?, pt.errors.full_messages.inspect
  end

  # §15: soft delete
  test "payment type supports discard" do
    pt = payment_types(:zelle)
    assert pt.respond_to?(:discard)
    pt.discard
    assert pt.discarded?
    assert pt.discarded_at.present?
  end

  test "kept scope excludes discarded" do
    assert_not_includes PaymentType.kept, payment_types(:descartado)
  end

  # §25 #3: deuda
  test "discarded payment type cannot be used in new purchases/orders" do
    skip "DEUDA §25 #3: validar PaymentType descartado en Purchase/Order. " \
         "Se moverá a purchase_test.rb / order_test.rb en Fase 5/6."
  end
end