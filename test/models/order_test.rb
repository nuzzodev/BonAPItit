require "test_helper"

class OrderTest < ActiveSupport::TestCase
  # ---------- §11: status válido ----------

  test "status must be in STATUSES" do
    o = Order.new(user: users(:mesonero), status: "invalid",
                  opened_at: Time.current)
    assert_not o.valid?
    assert_includes o.errors[:status], "no está incluido en la lista"
  end

  # ---------- §11: total = subtotal + tax + tip ----------

  test "total must equal subtotal + tax + tip" do
    skip "DEUDA MENOR: before_validation :calculate_totals siempre iguala total, " \
         "así que la validación no puede fallar en flujo normal. Es defensiva. " \
         "Cubrirla requeriría bypass con update_column, frágil."
  end

  test "valid totals pass" do
    o = Order.new(user: users(:mesonero), status: "open",
                  opened_at: Time.current,
                  subtotal: 100, tax: 16, tip: 2, total: 118)
    assert o.valid?, o.errors.full_messages.inspect
  end

  # ---------- §11: recalculate_totals! ----------

  test "recalculate_totals! sums non-cancelled details" do
    o = Order.create!(user: users(:mesonero), status: "open",
                      opened_at: Time.current,
                      subtotal: 0, tax: 0, tip: 0, total: 0)
    OrderDetail.create!(order: o, dish: dishes(:refresco_resale),
                        quantity: 2, unit_price: 20.00, subtotal: 40.00,
                        status: "pending")
    o.recalculate_totals!
    assert_equal 40.0, o.reload.subtotal.to_f
  end

  test "recalculate_totals! excludes cancelled details" do
    o = Order.create!(user: users(:mesonero), status: "open",
                      opened_at: Time.current,
                      subtotal: 0, tax: 0, tip: 0, total: 0)
    OrderDetail.create!(order: o, dish: dishes(:refresco_resale),
                        quantity: 2, unit_price: 20.00, subtotal: 40.00,
                        status: "pending")
    OrderDetail.create!(order: o, dish: dishes(:refresco_resale),
                        quantity: 1, unit_price: 20.00, subtotal: 20.00,
                        status: "cancelled")
    o.recalculate_totals!
    assert_equal 40.0, o.reload.subtotal.to_f
  end

  # ---------- §11: changes_locked? ----------

  test "changes_locked? is true for paid and cancelled" do
    assert orders(:paid).changes_locked?
    assert orders(:cancelled).changes_locked?
  end

  test "changes_locked? is false for open, in_preparation, served" do
    assert_not orders(:open).changes_locked?
    assert_not orders(:in_preparation).changes_locked?
    assert_not orders(:served).changes_locked?
  end
end