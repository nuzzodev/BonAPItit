require "test_helper"

class PurchaseCallbackTest < ActiveSupport::TestCase
  parallelize(workers: 1)
  self.use_transactional_tests = false

  teardown do
    # Limpiar en orden hijos → padres
    purchase_ids = Purchase.where("invoice_number LIKE 'CB-%'").pluck(:id)
    detail_ids = PurchaseDetail.where(purchase_id: purchase_ids).pluck(:id)
    StockMovement.where(reference_type: "PurchaseDetail", reference_id: detail_ids).delete_all
    IngredientPriceHistory.where(reference_id: detail_ids).delete_all
    PurchaseDetail.where(id: detail_ids).delete_all
    Purchase.where(id: purchase_ids).delete_all
  end

  test "purchase creation triggers IngredientPriceHistory creation" do
    ing = Ingredient.create!(
      name: "Ing Callback #{SecureRandom.hex(4)}",
      base_measure: Measure.find_by!(type: "mass", is_base: true),
      stock: 0, perishable: false
    )
    supplier = Supplier.first || Supplier.create!(rif: "J-12345678", name: "Prov CB")

    purchase = Purchases::Create.call(
      supplier: supplier,
      date: Date.current,
      details: [{ ingredient: ing, measure: Measure.find_by!(type: "mass", is_base: true),
                  quantity: 100, unit_cost_purchase: 5 }],
      invoice_number: "CB-#{SecureRandom.hex(4)}"
    )
    detail = purchase.purchase_details.first
    history = IngredientPriceHistory.find_by(reference_id: detail.id, origin: "purchase")
    assert history.present?, "Debe crear price history al crear detail"
    assert_equal 5.0, history.base_price.to_f
  end

  test "annul triggers price history deletion and dish cost recalculation" do
    # Setup
    ing = Ingredient.create!(
      name: "Ing Callback Annul #{SecureRandom.hex(4)}",
      base_measure: Measure.find_by!(type: "mass", is_base: true),
      stock: 0, perishable: false
    )
    dish = Dish.create!(
      name: "Dish Callback Annul #{SecureRandom.hex(4)}",
      type: "recipe", sale_price: 100, cost: 0
    )
    DishIngredient.create!(dish: dish, ingredient: ing,
                           measure: Measure.find_by!(type: "mass", is_base: true),
                           usable_quantity: 10, yield_pct: 1.0)
    supplier = Supplier.first || Supplier.create!(rif: "J-12345678", name: "Prov CB")

    purchase = Purchases::Create.call(
      supplier: supplier, date: Date.current,
      details: [{ ingredient: ing, measure: Measure.find_by!(type: "mass", is_base: true),
                  quantity: 100, unit_cost_purchase: 5 }],
      invoice_number: "CB-#{SecureRandom.hex(4)}"
    )
    dish.reload
    cost_before = dish.cost
    assert cost_before > 0, "El dish recipe debe tener cost > 0"

    Purchases::Annul.call(purchase: purchase)
    dish.reload
    assert_equal 0, dish.cost.to_f,
      "Al anular, price history se borra y dish.cost recalcula a 0"
  end
end