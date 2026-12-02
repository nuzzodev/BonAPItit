# test/models/order_detail_state_machine_test.rb
require "test_helper"

class OrderDetailStateMachineTest < ActiveSupport::TestCase
  test "new detail starts in pending" do
    detail = OrderDetail.new(order: orders(:open), dish: dishes(:refresco_resale), quantity: 1)
    assert_equal "pending", detail.status
    assert detail.pending?
  end

  test "start preparation requires stock consumption" do
    detail = order_details(:pending_dish)
    assert_not detail.may_start_preparation?
    assert_raises(AASM::InvalidTransition) { detail.start_preparation! }
  end

  test "start preparation works when stock was consumed" do
    detail = order_details(:pending_dish)
    detail.stock_consumed = true

    assert detail.may_start_preparation?
    detail.start_preparation!

    assert detail.reload.in_preparation?
  end

  test "pending detail cannot be marked ready" do
    detail = order_details(:pending_dish)
    assert_not detail.may_mark_ready?
    assert_raises(AASM::InvalidTransition) { detail.mark_ready! }
  end

  test "in preparation detail becomes ready" do
    detail = order_details(:in_prep_dish)
    assert detail.may_mark_ready?

    detail.mark_ready!
    assert detail.reload.ready?
  end

  test "ready detail can be served" do
    detail = order_details(:in_prep_dish)
    detail.update_column(:status, "ready")

    assert detail.may_serve?
    detail.serve!
    assert detail.reload.served?
  end

  test "pending detail cannot be served" do
    detail = order_details(:pending_dish)
    assert_not detail.may_serve?
    assert_raises(AASM::InvalidTransition) { detail.serve! }
  end

  test "pending detail can be cancelled" do
    detail = order_details(:pending_dish)
    assert detail.may_cancel?

    detail.cancel!
    assert detail.reload.cancelled?
  end

  test "detail in preparation cannot be cancelled" do
    detail = order_details(:in_prep_dish)
    assert_not detail.may_cancel?
    assert_raises(AASM::InvalidTransition) { detail.cancel! }
  end

  test "state lists come from the state machine" do
    assert_equal %w[pending in_preparation ready served cancelled], OrderDetail::STATUSES
  end
end
