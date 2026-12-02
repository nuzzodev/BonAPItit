# test/services/wastes/reject_test.rb
require "test_helper"

class Wastes::RejectTest < ActiveSupport::TestCase
  test "rejects pending waste" do
    waste = wastes(:pending_ingredient)
    Wastes::Reject.call(waste: waste, approved_by: users(:gerente))
    assert_equal "rejected", waste.reload.status
    assert_equal users(:gerente), waste.approved_by
  end

  test "does not change stock on reject" do
    waste = wastes(:pending_ingredient)
    before = waste.ingredient.stock
    Wastes::Reject.call(waste: waste, approved_by: users(:gerente))
    assert_equal before, waste.ingredient.reload.stock
  end

  test "raises if not pending" do
    waste = wastes(:approved_ingredient)
    assert_raises(Wastes::Reject::InvalidStatusError) do
      Wastes::Reject.call(waste: waste, approved_by: users(:gerente))
    end
  end
end