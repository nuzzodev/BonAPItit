# test/services/purchase_details/create_test.rb
require "test_helper"

class PurchaseDetails::CreateTest < ActiveSupport::TestCase
  test "cannot be called externally without internal flag" do
    purchase = purchases(:reciente)
    assert_raises(PurchaseDetails::Create::InvalidPurchaseError) do
      PurchaseDetails::Create.call(
        purchase: purchase,
        ingredient: ingredients(:harina_maiz),
        measure: measures(:gramo),
        quantity: 10,
        unit_cost_purchase: 1
      )
    end
  end

  test "creates price history via callback when price differs" do
    skip "after_create es transaccional. Se testea en purchase_callback_test con use_transactional_tests = false."
  end

  test "does not create price history if price equals current" do
    skip "Idem. Fase 8."
  end
end