# test/controllers/purchases_controller_test.rb
require "test_helper"

class PurchasesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:gerente)
  end

  test "gerente can create a purchase" do
    assert_difference "Purchase.count", 1 do
      post purchases_path, params: { purchase: purchase_params }
    end

    purchase = Purchase.order(:created_at).last
    assert_redirected_to purchase_path(purchase)
  end

  test "gerente can create a purchase without invoice number" do
    assert_difference "Purchase.count", 1 do
      post purchases_path, params: { purchase: purchase_params(invoice_number: nil) }
    end

    assert_redirected_to purchase_path(Purchase.order(:created_at).last)
  end

  test "create with invalid date renders the form with 422" do
    assert_no_difference "Purchase.count" do
      post purchases_path, params: { purchase: purchase_params(date: "no-es-una-fecha") }
    end

    assert_response :unprocessable_entity
    assert_match "La fecha de la compra no es válida", response.body
  end

  test "create with a missing supplier renders the form with 422" do
    assert_no_difference "Purchase.count" do
      post purchases_path, params: { purchase: purchase_params(supplier_id: 0) }
    end

    assert_response :unprocessable_entity
    assert_match "No se encontró el proveedor o el método de pago", response.body
  end

  test "create with a discarded supplier renders the form with 422" do
    assert_no_difference "Purchase.count" do
      post purchases_path, params: {
        purchase: purchase_params(supplier_id: suppliers(:proveedor_descartado).id)
      }
    end

    assert_response :unprocessable_entity
    assert_match "No se encontró el proveedor o el método de pago", response.body
  end

  test "create without details renders the form with 422" do
    assert_no_difference "Purchase.count" do
      post purchases_path, params: {
        purchase: purchase_params(purchase_details_attributes: {})
      }
    end

    assert_response :unprocessable_entity
    assert_match "Debe agregar al menos un detalle a la compra", response.body
  end

  test "create with an invalid detail renders the form with 422" do
    invalid_detail = {
      "0" => {
        ingredient_id: ingredients(:harina_maiz).id,
        measure_id: measures(:mililitro).id,
        quantity: 1,
        unit_cost_purchase: 5
      }
    }

    assert_no_difference "Purchase.count" do
      post purchases_path, params: {
        purchase: purchase_params(purchase_details_attributes: invalid_detail)
      }
    end

    assert_response :unprocessable_entity
  end

  private

  def purchase_params(overrides = {})
    {
      supplier_id: suppliers(:proveedor_nacional).id,
      payment_type_id: payment_types(:efectivo_bs).id,
      date: Date.current.to_s,
      invoice_number: "TEST-#{SecureRandom.hex(4)}",
      purchase_details_attributes: {
        "0" => {
          ingredient_id: ingredients(:harina_maiz).id,
          measure_id: measures(:gramo).id,
          quantity: 1,
          unit_cost_purchase: 5
        }
      }
    }.merge(overrides)
  end
end
