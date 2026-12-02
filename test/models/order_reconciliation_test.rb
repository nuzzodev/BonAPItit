# test/models/order_reconciliation_test.rb
require "test_helper"

class OrderReconciliationTest < ActiveSupport::TestCase
  # Reproduce el bug: orden con un plato servido y otro pendiente; al eliminar
  # el pendiente la orden quedaba en in_preparation y no se podía cobrar.
  test "order becomes served when the last pending detail is deleted" do
    order = Order.create!(user: users(:mesonero), opened_at: Time.current)
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                        quantity: 1, status: "served")
    pending = OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                                  quantity: 1)
    order.update_column(:status, "in_preparation")

    pending.destroy!

    assert order.reload.served?
    assert order.may_pay?
  end

  test "order becomes ready when the last pending detail is deleted and a ready detail remains" do
    order = Order.create!(user: users(:mesonero), opened_at: Time.current)
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                        quantity: 1, status: "ready")
    pending = OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                                  quantity: 1)
    order.update_column(:status, "in_preparation")

    pending.destroy!

    assert order.reload.ready?
  end

  test "order reopens when every detail is deleted" do
    order = Order.create!(user: users(:mesonero), opened_at: Time.current)
    detail = OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                                 quantity: 1)
    order.update_column(:status, "in_preparation")

    detail.destroy!

    assert order.reload.open?
    assert order.may_cancel?
  end

  test "cancelling the last pending detail serves the order" do
    order = Order.create!(user: users(:mesonero), opened_at: Time.current)
    OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                        quantity: 1, status: "served")
    pending = OrderDetail.create!(order: order, dish: dishes(:refresco_resale),
                                  quantity: 1)
    order.update_column(:status, "in_preparation")

    OrderDetails::Cancel.call(order_detail: pending)

    assert order.reload.served?
    assert order.may_pay?
  end

  # Datos viejos: la orden pudo quedar `served` con detalles pendientes.
  # El KDS debe mostrarlos y, al iniciar producción, la orden se reabre.
  test "kds scope includes pending details of legacy served orders" do
    order = orders(:served)
    detail = OrderDetail.create!(order: order, dish: dishes(:refresco_resale), quantity: 1)
    order.update_column(:status, "served")

    visible = OrderDetail.joins(:order)
                         .where(orders: { status: Order::IN_PROGRESS_STATUSES })
    assert visible.exists?(id: detail.id)
  end

  test "legacy served order reopens when its pending detail starts preparation" do
    order = orders(:served)
    detail = OrderDetail.create!(order: order, dish: dishes(:refresco_resale), quantity: 1)
    order.update_column(:status, "served")

    OrderDetails::StartPreparation.call(order_detail: detail)

    assert order.reload.in_preparation?
  end
end
