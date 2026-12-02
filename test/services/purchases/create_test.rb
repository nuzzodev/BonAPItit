# test/services/purchases/create_test.rb
require "test_helper"

class Purchases::CreateTest < ActiveSupport::TestCase
  def build_details_harina
    [{
      ingredient: ingredients(:harina_maiz),
      measure: measures(:gramo),
      quantity: 100,
      unit_cost_purchase: 2,
      line_subtotal: 200
    }]
  end

  test "creates purchase with details in single transaction" do
    purchase = Purchases::Create.call(
      supplier: suppliers(:proveedor_nacional),
      payment_type: payment_types(:efectivo_bs),
      date: Date.current,
      details: build_details_harina,
      invoice_number: "FAC-NEW-1",
      tax: 16
    )
    assert purchase.persisted?
    assert_equal 1, purchase.purchase_details.count
    assert_equal 200.0, purchase.subtotal.to_f
    assert_equal 16.0, purchase.tax.to_f
    assert_equal 216.0, purchase.total.to_f
  end

  test "rolls back if any detail fails" do
    details = [
      { ingredient: ingredients(:harina_maiz), measure: measures(:gramo),
        quantity: 100, unit_cost_purchase: 2 },
      { ingredient: nil, dish: nil, measure: measures(:gramo),
        quantity: 10, unit_cost_purchase: 1 }  # XOR falla
    ]
    assert_raises(StandardError) do
      Purchases::Create.call(
        supplier: suppliers(:proveedor_nacional), date: Date.current,
        payment_type: payment_types(:efectivo_bs),
        details: details, invoice_number: "FAC-NEW-FAIL"
      )
    end
    assert_not Purchase.exists?(invoice_number: "FAC-NEW-FAIL")
  end

  test "creates StockMovement purchase for ingredient" do
    purchase = Purchases::Create.call(
      supplier: suppliers(:proveedor_nacional), date: Date.current,
      payment_type: payment_types(:efectivo_bs),
      details: build_details_harina, invoice_number: "FAC-NEW-2"
    )
    detail = purchase.purchase_details.first
    movement = StockMovement.find_by(reference: detail, type: "purchase")
    assert movement.present?
    assert_equal 100.0, movement.base_quantity.to_f
  end

  test "increments Ingredient#stock" do
    ing = ingredients(:harina_maiz)
    before = ing.stock
    Purchases::Create.call(
      supplier: suppliers(:proveedor_nacional), date: Date.current,
      payment_type: payment_types(:efectivo_bs),
      details: build_details_harina, invoice_number: "FAC-NEW-3"
    )
    assert_equal before + 100, ing.reload.stock
  end

  test "does not allow adding details to existing purchase via PurchaseDetails::Create" do
    purchase = Purchases::Create.call(
      supplier: suppliers(:proveedor_nacional), date: Date.current,
      payment_type: payment_types(:efectivo_bs),
      details: build_details_harina, invoice_number: "FAC-NEW-4"
    )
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
end