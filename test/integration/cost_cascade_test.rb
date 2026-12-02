# test/integration/cost_cascade_test.rb
require "test_helper"

class CostCascadeTest < ActiveSupport::TestCase
  parallelize(workers: 1)
  self.use_transactional_tests = false

  teardown do
    purchase_ids = Purchase.where("invoice_number LIKE 'CASCADE-%'").pluck(:id)
    detail_ids = PurchaseDetail.where(purchase_id: purchase_ids).pluck(:id)
    StockMovement.where(reference_type: "PurchaseDetail", reference_id: detail_ids).delete_all
    IngredientPriceHistory.where(reference_id: detail_ids).delete_all
    PurchaseDetail.where(id: detail_ids).delete_all
    Purchase.where(id: purchase_ids).delete_all

    combo_ids = Combo.where(name: "Combo Cascade Test").pluck(:id)
    dish_ids  = Dish.where(name: "Dish Cascade Test").pluck(:id)
    # Orden hijos → padres para respetar FKs
    DishCombo.where(combo_id: combo_ids).delete_all
    DishCombo.where(dish_id: dish_ids).delete_all
    DishIngredient.where(dish_id: dish_ids).delete_all
    Combo.where(id: combo_ids).delete_all
    Dish.where(id: dish_ids).delete_all
    Ingredient.where(name: "Ing Cascade Test").delete_all
  end

  test "price history propagates to dish cost and combo total_cost" do
    ing = Ingredient.create!(
      name: "Ing Cascade Test",
      base_measure: measures(:gramo), stock: 0, perishable: false
    )
    dish = Dish.create!(
      name: "Dish Cascade Test",
      type: "recipe", sale_price: 100, cost: 0
    )
    DishIngredient.create!(
      dish: dish, ingredient: ing,
      measure: measures(:gramo),
      usable_quantity: 100, yield_pct: 1.0
    )
    combo = Combo.create!(name: "Combo Cascade Test", sale_price: 200)

    dish.reload.recalculate_cost!
    assert_equal 0, dish.reload.cost.to_f
    assert_equal 0, combo.reload.total_cost.to_f

    Purchases::Create.call(
      supplier: suppliers(:proveedor_nacional),
      payment_type: payment_types(:efectivo_bs),
      date: Date.current,
      details: [{ ingredient: ing, measure: measures(:gramo),
                  quantity: 100, unit_cost_purchase: 5 }],
      invoice_number: "CASCADE-#{SecureRandom.hex(4)}"
    )

    dish.reload
    combo.reload
    assert_equal 500.0, dish.cost.to_f,
      "dish.cost debe recalcularse al crear IngredientPriceHistory"
    assert_equal 0.0, combo.total_cost.to_f,
      "combo no tiene dish_cascade todavía"

    DishCombo.create!(combo: combo, dish: dish, quantity: 1)
    combo.recalculate_total_cost!
    assert_equal 500.0, combo.reload.total_cost.to_f

    purchase = Purchase.find_by("invoice_number LIKE 'CASCADE-%'")
    Purchases::Annul.call(purchase: purchase)

    dish.reload
    combo.reload
    assert_equal 0.0, dish.cost.to_f,
      "dish.cost debe recalcularse a 0 al anular compra"
    assert_equal 0.0, combo.total_cost.to_f
  end
end