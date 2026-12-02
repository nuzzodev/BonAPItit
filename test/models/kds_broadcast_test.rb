# test/models/kds_broadcast_test.rb
require "test_helper"

class KdsBroadcastTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "creating an order detail notifies the kds" do
    order = orders(:open)

    assert_broadcast_on(KdsChannel::STREAM, { event: "refresh" }) do
      OrderDetail.create!(order: order, dish: dishes(:refresco_resale), quantity: 1)
    end
  end

  test "changing a detail status notifies the kds" do
    detail = order_details(:pending_dish)

    assert_broadcast_on(KdsChannel::STREAM, { event: "refresh" }) do
      detail.update!(status: "cancelled")
    end
  end

  test "editing a detail quantity notifies the kds" do
    detail = order_details(:pending_dish)

    assert_broadcast_on(KdsChannel::STREAM, { event: "refresh" }) do
      detail.update!(quantity: 3)
    end
  end

  test "deleting a detail notifies the kds" do
    detail = order_details(:pending_dish)

    assert_broadcast_on(KdsChannel::STREAM, { event: "refresh" }) do
      detail.destroy!
    end
  end

  test "changing the order status notifies the kds" do
    order = orders(:open)

    assert_broadcast_on(KdsChannel::STREAM, { event: "refresh" }) do
      order.start_preparation!
    end
  end

  test "updating an order without a status change does not notify the kds" do
    order = orders(:open)

    assert_no_broadcasts(KdsChannel::STREAM) do
      order.update!(notes: "sin cambio de estado")
    end
  end
end
