# test/services/wastes/approve_test.rb
require "test_helper"

class Wastes::ApproveTest < ActiveSupport::TestCase
  test "approves ingredient waste and decreases stock" do
    waste = wastes(:pending_ingredient)
    ing = waste.ingredient
    before = ing.stock

    Wastes::Approve.call(waste: waste, approved_by: users(:gerente))

    assert_equal "approved", waste.reload.status
    assert_equal users(:gerente), waste.approved_by
    assert_equal before - waste.base_quantity, ing.reload.stock
    assert StockMovement.exists?(type: "waste", reference: waste, ingredient: ing)
  end

  test "approves dish waste and decreases stock" do
    waste = wastes(:pending_dish)
    dish = waste.dish
    before = dish.stock

    Wastes::Approve.call(waste: waste, approved_by: users(:gerente))

    assert_equal "approved", waste.reload.status
    assert_equal before - waste.base_quantity, dish.reload.stock
  end

  test "raises if not pending" do
    waste = wastes(:approved_ingredient)
    assert_raises(Wastes::Approve::InvalidStatusError) do
      Wastes::Approve.call(waste: waste, approved_by: users(:gerente))
    end
  end

  test "raises if insufficient stock" do
    waste = wastes(:pending_ingredient)
    waste.ingredient.update_column(:stock, 0)

    assert_raises(Wastes::Approve::InsufficientStockError) do
      Wastes::Approve.call(waste: waste, approved_by: users(:gerente))
    end
  end
end