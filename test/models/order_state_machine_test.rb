# test/models/order_state_machine_test.rb
require "test_helper"

class OrderStateMachineTest < ActiveSupport::TestCase
  test "new order starts in open" do
    order = Order.new(user: users(:mesonero))
    assert_equal "open", order.status
    assert order.open?
  end

  test "open order can start preparation" do
    order = orders(:open)
    assert order.may_start_preparation?

    order.start_preparation!

    assert_equal "in_preparation", order.reload.status
  end

  test "order cannot be paid before being served" do
    order = orders(:open)
    assert_not order.may_pay?
    assert_raises(AASM::InvalidTransition) { order.pay! }
  end

  test "served order can be paid and gets closed_at" do
    order = orders(:served)
    assert order.may_pay?

    travel_to Time.current do
      order.pay!
      assert order.reload.paid?
      assert_not_nil order.closed_at
    end
  end

  test "open order can be cancelled and gets closed_at" do
    order = orders(:open)
    assert order.may_cancel?

    order.cancel!

    assert order.reload.cancelled?
    assert_not_nil order.closed_at
  end

  test "order with prepared details cannot be cancelled" do
    order = orders(:open)
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                        quantity: 1, status: "ready")

    assert_not order.may_cancel?
    assert_raises(AASM::InvalidTransition) { order.cancel! }
  end

  test "order becomes ready only when every detail is ready or served" do
    order = Order.create!(user: users(:mesonero), opened_at: Time.current)
    first = OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                                quantity: 1, status: "ready")
    second = OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                                 quantity: 1, status: "pending")

    assert_not order.may_mark_ready?

    second.update_column(:status, "ready")

    assert order.may_mark_ready?
    order.mark_ready!
    assert order.reload.ready?
    assert first.reload.ready?
  end

  test "order becomes served only when every detail is served or cancelled" do
    order = Order.create!(user: users(:mesonero), opened_at: Time.current)
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                        quantity: 1, status: "served")
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                        quantity: 1, status: "cancelled")

    assert order.may_serve?
    order.serve!
    assert order.reload.served?
  end

  test "order with pending details cannot be served" do
    order = orders(:open)
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                        quantity: 1, status: "served")
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                        quantity: 1, status: "pending")

    assert_not order.may_serve?
  end

  test "paid and cancelled orders are locked" do
    assert orders(:paid).paid?
    assert orders(:paid).changes_locked?
    assert orders(:cancelled).cancelled?
    assert orders(:cancelled).changes_locked?
    assert_not orders(:served).changes_locked?
  end

  # ---------- Reapertura por nuevos platillos ----------

  test "adding a pending detail reopens a served order" do
    order = orders(:served)
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale), quantity: 1)

    assert order.reload.open?
    assert_not order.may_pay?
  end

  test "adding a pending detail reopens a ready order" do
    order = Order.create!(user: users(:mesonero), opened_at: Time.current, status: "ready")
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale), quantity: 1)

    assert order.reload.open?
  end

  test "new details of a reopened order are visible to the kds" do
    order = orders(:served)
    detail = OrderDetail.create!(order: order, dish: dishes(:refresco_resale), quantity: 1)

    visible = OrderDetail.joins(:order)
                         .where(orders: { status: Order::IN_PROGRESS_STATUSES })
    assert visible.exists?(id: detail.id)
  end

  test "served order with pending details cannot be paid" do
    order = orders(:served)
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale), quantity: 1)
    # Simula datos viejos: la orden quedó servida con un detalle pendiente.
    order.update_column(:status, "served")

    assert_not order.reload.may_pay?
    assert_raises(AASM::InvalidTransition) { order.pay! }
  end
end
