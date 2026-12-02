# test/models/order_detail_test.rb
require "test_helper"

class OrderDetailTest < ActiveSupport::TestCase
  # ---------- §12: XOR dish / combo ----------

  test "must have dish xor combo" do
    od = OrderDetail.new(order: orders(:open),
                         dish: dishes(:refresco_resale),
                         combo: combos(:combo_almuerzo),
                         quantity: 1, unit_price: 10, subtotal: 10,
                         status: "pending")
    assert_not od.valid?
    assert_includes od.errors[:base], "debe indicar exactamente un platillo o un combo"
  end

  test "must have dish or combo (not neither)" do
    od = OrderDetail.new(order: orders(:open),
                         quantity: 1, unit_price: 10, subtotal: 10,
                         status: "pending")
    assert_not od.valid?
    assert_includes od.errors[:base], "debe indicar exactamente un platillo o un combo"
  end

  # ---------- §12: quantity > 0 entero ----------

  test "quantity must be positive integer" do
    od = OrderDetail.new(order: orders(:open),
                         dish: dishes(:refresco_resale),
                         quantity: 0, unit_price: 10, subtotal: 0,
                         status: "pending")
    assert_not od.valid?
    assert_includes od.errors[:quantity], "debe ser mayor que 0"
  end

  test "quantity must be integer" do
    od = OrderDetail.new(order: orders(:open),
                         dish: dishes(:refresco_resale),
                         quantity: 1.5, unit_price: 10, subtotal: 15,
                         status: "pending")
    assert_not od.valid?
    assert_includes od.errors[:quantity], "debe ser un número entero"
  end

  # ---------- §12: unit_price = source.sale_price ----------

  test "unit_price is set from dish.sale_price on create" do
    od = OrderDetail.new(order: orders(:open),
                         dish: dishes(:refresco_resale),
                         quantity: 1, status: "pending")
    od.valid?
    assert_equal dishes(:refresco_resale).sale_price.to_f, od.unit_price.to_f
  end

  # ---------- §12: subtotal = unit_price × quantity ----------

  test "subtotal equals unit_price × quantity" do
    od = OrderDetail.new(order: orders(:open),
                         dish: dishes(:refresco_resale),
                         quantity: 3, status: "pending")
    od.valid?
    assert_equal (dishes(:refresco_resale).sale_price * 3).to_f, od.subtotal.to_f
  end

  # ---------- §12: cancelled solo desde pending ----------

  test "cancelled only from pending" do
    od = order_details(:in_prep_dish)
    od.status = "cancelled"
    assert_not od.valid?
    assert_includes od.errors[:status], "solo se puede cancelar desde pendiente"
  end

  # ---------- §12: source_must_be_kept ----------

  test "dish must be kept" do
    od = OrderDetail.new(order: orders(:open),
                         dish: dishes(:descartado),
                         quantity: 1, status: "pending")
    assert_not od.valid?
    assert_includes od.errors[:dish], "está descartado"
  end

  # ---------- §12: order_must_accept_changes ----------

  test "cannot create detail in paid order" do
    od = OrderDetail.new(order: orders(:paid),
                         dish: dishes(:refresco_resale),
                         quantity: 1, status: "pending")
    assert_not od.valid?
    assert_includes od.errors[:base], "no se pueden modificar detalles de una orden pagada, cerrada o cancelada"
  end

  # ---------- §12: prevent_changes_on_locked_record ----------

  test "cannot destroy detail in paid order" do
    od = order_details(:paid_dish)
    assert_raises(ActiveRecord::RecordNotDestroyed) { od.destroy! }
  end

  test "cannot destroy detail in in_preparation" do
    od = order_details(:in_prep_dish)
    assert_raises(ActiveRecord::RecordNotDestroyed) { od.destroy! }
  end

  # ---------- §12: stock_consumed guard ----------

  test "in_preparation requires stock_consumed true" do
    od = order_details(:pending_dish)
    od.status = "in_preparation"
    assert_not od.valid?
    assert_includes od.errors[:status], "debe marcarse a través del servicio de preparación"
  end
end