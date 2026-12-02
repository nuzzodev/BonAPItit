# test/models/purchase_test.rb
require "test_helper"

class PurchaseTest < ActiveSupport::TestCase
  # ---------- §9: invoice único por proveedor entre no descartados ----------

  test "invoice_number must be unique per supplier among kept" do
    dup = Purchase.new(supplier: purchases(:reciente).supplier,
                       payment_type: payment_types(:efectivo_bs),
                       date: Date.current, invoice_number: "FAC-001")
    assert_not dup.valid?
    assert_includes dup.errors[:invoice_number], "ya está registrado"
  end

  test "invoice_number can be nil" do
    p = Purchase.new(supplier: purchases(:sin_factura).supplier,
                     payment_type: payment_types(:efectivo_bs),
                     date: Date.current, invoice_number: nil)
    assert p.valid?, p.errors.full_messages.inspect
  end

  test "invoice_number can repeat if the other one is discarded" do
    p = Purchase.new(supplier: purchases(:descartada).supplier,
                     payment_type: payment_types(:efectivo_bs),
                     date: Date.current, invoice_number: "FAC-OLD")
    assert p.valid?, p.errors.full_messages.inspect
  end

  # ---------- §9: date obligatoria ----------

  test "date must be present" do
    p = Purchase.new(supplier: purchases(:reciente).supplier,
                     payment_type: payment_types(:efectivo_bs), date: nil)
    assert_not p.valid?
    assert_includes p.errors[:date], "no puede estar en blanco"
  end

  # ---------- §9: supplier obligatorio ----------

  test "supplier must be present" do
    p = Purchase.new(date: Date.current)  # sin supplier ni payment_type
    assert_not p.valid?
    assert_includes p.errors[:supplier], "es obligatorio"
  end

  # ---------- §9: annullable? ----------

  test "annullable? is true within window" do
    assert purchases(:reciente).annullable?
  end

  test "annullable? is false outside window" do
    p = purchases(:vieja)
    p.update_column(:created_at, 2.days.ago)
    p.purchase_details.update_all(created_at: 2.days.ago)
    assert_not p.reload.annullable?
  end

  # ---------- §9: soft delete ----------

  test "purchase supports discard" do
    p = purchases(:reciente)
    assert p.respond_to?(:discard)
    p.discard
    assert p.discarded?
  end

  test "kept scope excludes discarded" do
    assert_not_includes Purchase.kept, purchases(:descartada)
  end
end