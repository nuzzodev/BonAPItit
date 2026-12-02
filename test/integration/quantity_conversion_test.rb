# test/integration/quantity_conversion_test.rb
require "test_helper"

# Confirma que las cantidades se convierten a la medida base del ingrediente
# (gramo, mililitro o unidad) al comprar, consumir, mermar y ajustar stock.
class QuantityConversionTest < ActiveSupport::TestCase
  def create_purchase(ingredient:, measure:, quantity:, unit_cost_purchase:, invoice:)
    Purchases::Create.call(
      supplier: suppliers(:proveedor_nacional),
      payment_type: payment_types(:efectivo_bs),
      date: Date.current,
      invoice_number: "#{invoice}-#{SecureRandom.hex(3)}",
      details: [ {
        ingredient: ingredient,
        measure: measure,
        quantity: quantity,
        unit_cost_purchase: unit_cost_purchase
      } ]
    )
  end

  test "comprar 10 kg de un ingrediente con base gramo suma 10 000 g" do
    ingredient = ingredients(:harina_maiz)
    stock_before = ingredient.stock.to_d

    purchase = create_purchase(
      ingredient: ingredient,
      measure: measures(:kilogramo),
      quantity: 10,
      unit_cost_purchase: 2,
      invoice: "CONV-KG"
    )

    detail = purchase.purchase_details.first
    movement = StockMovement.find_by!(reference: detail, type: "purchase")

    assert_equal 10.to_d, detail.quantity.to_d
    assert_equal 10_000.to_d, detail.base_quantity.to_d
    assert_equal BigDecimal("0.002"), detail.unit_cost_base.to_d
    assert_equal stock_before + 10_000.to_d, ingredient.reload.stock.to_d
    assert_equal 10_000.to_d, movement.base_quantity.to_d
    assert_equal "kilogramo", movement.measure.name
  end

  test "comprar 2,5 L de un ingrediente con base mililitro suma 2 500 ml" do
    ingredient = ingredients(:aceite_vegetal)
    stock_before = ingredient.stock.to_d

    purchase = create_purchase(
      ingredient: ingredient,
      measure: measures(:litro),
      quantity: 2.5,
      unit_cost_purchase: 4,
      invoice: "CONV-L"
    )

    detail = purchase.purchase_details.first

    assert_equal 2_500.to_d, detail.base_quantity.to_d
    assert_equal BigDecimal("0.004"), detail.unit_cost_base.to_d
    assert_equal stock_before + 2_500.to_d, ingredient.reload.stock.to_d
  end

  test "anular la compra revierte exactamente los gramos ingresados" do
    ingredient = ingredients(:harina_maiz)
    stock_before = ingredient.stock.to_d

    purchase = create_purchase(
      ingredient: ingredient,
      measure: measures(:kilogramo),
      quantity: 10,
      unit_cost_purchase: 2,
      invoice: "CONV-ANNUL"
    )
    assert_equal stock_before + 10_000.to_d, ingredient.reload.stock.to_d

    Purchases::Annul.call(purchase: purchase)

    reversal = StockMovement.where(reference: purchase.purchase_details.first, type: "purchase")
                            .where("base_quantity < 0")
                            .first

    assert_equal stock_before, ingredient.reload.stock.to_d
    assert_equal(-10_000.to_d, reversal.base_quantity.to_d)
    assert_equal(-10.to_d, reversal.quantity.to_d)
  end

  test "una receta que usa 0,5 kg descuenta 500 g del stock base gramo" do
    ingredient = ingredients(:harina_maiz)
    dish = Dish.create!(
      name: "Receta conversión #{SecureRandom.hex(3)}",
      type: "recipe", sale_price: 10, cost: 0
    )
    DishIngredient.create!(
      dish: dish, ingredient: ingredient,
      measure: measures(:kilogramo), usable_quantity: 0.5, yield_pct: 1.0
    )

    stock_before = ingredient.reload.stock.to_d
    order = Order.create!(user: users(:mesonero), opened_at: Time.current)
    detail = OrderDetail.create!(order: order, dish: dish, quantity: 1)

    OrderDetails::StartPreparation.call(order_detail: detail)

    movement = StockMovement.find_by!(reference: detail, type: "sale_consumption")
    assert_equal(-500.to_d, movement.base_quantity.to_d)
    assert_equal(-500.to_d, movement.quantity.to_d)
    assert_equal stock_before - 500.to_d, ingredient.reload.stock.to_d
  end

  test "una merma de 1 kg descuenta 1 000 g al aprobarse" do
    ingredient = ingredients(:harina_maiz)
    stock_before = ingredient.stock.to_d

    waste = Wastes::Create.call(
      reported_by: users(:gerente),
      type: "production",
      ingredient: ingredient,
      measure: measures(:kilogramo),
      quantity: 1
    )
    assert_equal 1_000.to_d, waste.base_quantity.to_d

    Wastes::Approve.call(waste: waste, approved_by: users(:gerente))

    assert_equal stock_before - 1_000.to_d, ingredient.reload.stock.to_d
  end

  test "un ingrediente con base kilogramo también convierte compra, ajuste, merma y receta" do
    ingredient = Ingredient.create!(
      name: "Harina base kg #{SecureRandom.hex(3)}",
      base_measure: measures(:kilogramo),
      stock: 10,
      perishable: false
    )

    purchase = create_purchase(
      ingredient: ingredient,
      measure: measures(:kilogramo),
      quantity: 5,
      unit_cost_purchase: 2,
      invoice: "CONV-BASE-KG"
    )
    detail = purchase.purchase_details.first

    assert_equal 5.to_d, detail.base_quantity.to_d
    assert_equal 2.to_d, detail.unit_cost_base.to_d
    assert_equal 15.to_d, ingredient.reload.stock.to_d
    assert_equal 2.to_d, ingredient.current_base_price.to_d

    adjustment = StockMovements::Adjust.call(
      ingredient: ingredient,
      measure: measures(:kilogramo),
      quantity: 2,
      reason: "Conteo físico",
      created_by: users(:gerente)
    )
    assert_equal 2.to_d, adjustment.base_quantity.to_d
    assert_equal 17.to_d, ingredient.reload.stock.to_d

    waste = Wastes::Create.call(
      reported_by: users(:gerente),
      type: "production",
      ingredient: ingredient,
      measure: measures(:kilogramo),
      quantity: 1
    )
    assert_equal 1.to_d, waste.base_quantity.to_d
    Wastes::Approve.call(waste: waste, approved_by: users(:gerente))
    assert_equal 16.to_d, ingredient.reload.stock.to_d

    dish = Dish.create!(
      name: "Receta base kg #{SecureRandom.hex(3)}",
      type: "recipe", sale_price: 10, cost: 0
    )
    dish_ingredient = DishIngredient.create!(
      dish: dish, ingredient: ingredient,
      measure: measures(:gramo), usable_quantity: 500, yield_pct: 1.0
    )
    assert_equal 0.5.to_d, dish_ingredient.base_quantity_required.to_d
    assert_equal 1.to_d, dish.reload.cost.to_d

    order = Order.create!(user: users(:mesonero), opened_at: Time.current)
    order_detail = OrderDetail.create!(order: order, dish: dish, quantity: 1)
    OrderDetails::StartPreparation.call(order_detail: order_detail)

    consumption = StockMovement.find_by!(reference: order_detail, type: "sale_consumption")
    assert_equal(-0.5.to_d, consumption.base_quantity.to_d)
    assert_equal(-0.5.to_d, consumption.quantity.to_d)
    assert_equal "kilogramo", consumption.measure.name
    assert_equal 15.5.to_d, ingredient.reload.stock.to_d
  end

  test "un ajuste de 2 L aplica 2 000 ml al stock base mililitro" do
    ingredient = ingredients(:aceite_vegetal)
    stock_before = ingredient.stock.to_d

    movement = StockMovements::Adjust.call(
      ingredient: ingredient,
      measure: measures(:litro),
      quantity: 2,
      reason: "Conteo físico",
      created_by: users(:gerente)
    )

    assert_equal 2_000.to_d, movement.base_quantity.to_d
    assert_equal 2.to_d, movement.quantity.to_d
    assert_equal stock_before + 2_000.to_d, ingredient.reload.stock.to_d
  end
end
