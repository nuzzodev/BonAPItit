# test/services/purchases/annull_test.rb
require "test_helper"

class Purchases::AnnulTest < ActiveSupport::TestCase
  def create_purchase(qty: 100, cost: 2)
    Purchases::Create.call(
      supplier: suppliers(:proveedor_nacional),
      payment_type: payment_types(:efectivo_bs),
      date: Date.current,
      details: [{
        ingredient: ingredients(:harina_maiz),
        measure: measures(:gramo),
        quantity: qty,
        unit_cost_purchase: cost
      }],
      invoice_number: "ANNUL-#{SecureRandom.hex(4)}"
    )
  end

  test "annuls purchase within window and reverses stock" do
    purchase = create_purchase(qty: 100, cost: 2)
    ing = ingredients(:harina_maiz)
    stock_before = ing.reload.stock

    Purchases::Annul.call(purchase: purchase)

    assert purchase.reload.discarded?
    assert_equal stock_before - 100, ing.reload.stock,
      "Al anular, el stock debe bajar 100"
  end

  test "creates negative StockMovement on annul" do
    purchase = create_purchase
    Purchases::Annul.call(purchase: purchase)
    detail = purchase.purchase_details.first
    negative = StockMovement.where(reference: detail, type: "purchase")
                            .where("base_quantity < 0").first
    assert negative.present?
    assert_equal(-100.0, negative.base_quantity.to_f)
  end

  test "removes IngredientPriceHistory on annul" do
    purchase = create_purchase(qty: 100, cost: 5)
    history_count_before = IngredientPriceHistory.where(
      ingredient: ingredients(:harina_maiz), origin: "purchase"
    ).count
    assert history_count_before > 0

    Purchases::Annul.call(purchase: purchase)
    assert_equal 0, IngredientPriceHistory.where(
      ingredient: ingredients(:harina_maiz), origin: "purchase"
    ).count
  end

  test "does not annul outside window" do
    purchase = create_purchase
    purchase.update_column(:created_at, 2.days.ago)
    purchase.purchase_details.update_all(created_at: 2.days.ago)
    purchase.reload

    assert_raises(Purchases::Annul::NotAnnullableError) do
      Purchases::Annul.call(purchase: purchase)
    end
  end

  test "does not annul if already discarded" do
    purchase = create_purchase
    Purchases::Annul.call(purchase: purchase)  # primera anulación OK

    assert_raises(Purchases::Annul::NotAnnullableError) do
      Purchases::Annul.call(purchase: purchase.reload)  # segunda falla
    end
  end

  test "does not annul if stock insufficient to reverse" do
    purchase = create_purchase(qty: 100, cost: 2)
    ing = ingredients(:harina_maiz)
    ing.update_column(:stock, 50)  # menos que 100

    assert_raises(Purchases::Annul::NotAnnullableError) do
      Purchases::Annul.call(purchase: purchase)
    end
  end

  test "does not annul if stock consumed after purchase" do
    purchase = create_purchase(qty: 100, cost: 2)
    detail = purchase.purchase_details.first

    # Movimiento de salida posterior
    StockMovement.create!(
      ingredient: ingredients(:harina_maiz),
      type: "sale_consumption",
      quantity: -10,
      measure: measures(:gramo),
      base_quantity: -10,
      reference: detail,
      date: Time.current
    )

    assert_raises(Purchases::Annul::NotAnnullableError) do
      Purchases::Annul.call(purchase: purchase.reload)
    end
  end
end