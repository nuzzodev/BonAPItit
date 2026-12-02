# test/services/wastes/create_test.rb
require "test_helper"

class Wastes::CreateTest < ActiveSupport::TestCase
  test "creates pending waste for ingredient" do
    ing = ingredients(:harina_maiz)
    ing.ingredient_price_histories.create!(
      base_price: 1.0, effective_date: Date.current, origin: "manual_adjustment"
    )

    waste = Wastes::Create.call(
      reported_by: users(:cajero), type: "expiration",
      ingredient: ing, measure: measures(:gramo),
      quantity: 10
    )
    assert waste.persisted?
    assert_equal "pending", waste.status
    assert_equal 10.0, waste.base_quantity.to_f
    assert_equal 1.0, waste.unit_cost_base.to_f
    assert_equal 10.0, waste.value.to_f
  end

  test "creates pending waste for dish" do
    waste = Wastes::Create.call(
      reported_by: users(:cajero), type: "production",
      dish: dishes(:refresco_resale), measure: measures(:unidad),
      quantity: 2
    )
    assert waste.persisted?
    assert_equal 2.0, waste.base_quantity.to_f
    assert_equal 10.0, waste.unit_cost_base.to_f  # dish cost 10
    assert_equal 20.0, waste.value.to_f
  end

  test "raises if both ingredient and dish" do
    assert_raises(Wastes::Create::InvalidWasteError) do
      Wastes::Create.call(
        reported_by: users(:cajero), type: "expiration",
        ingredient: ingredients(:harina_maiz), dish: dishes(:refresco_resale),
        measure: measures(:gramo), quantity: 10
      )
    end
  end

  test "raises if measure mismatch for ingredient" do
    assert_raises(Wastes::Create::InvalidWasteError) do
      Wastes::Create.call(
        reported_by: users(:cajero), type: "expiration",
        ingredient: ingredients(:harina_maiz), measure: measures(:mililitro),
        quantity: 10
      )
    end
  end

  test "raises if dish is not resale" do
    assert_raises(Wastes::Create::InvalidWasteError) do
      Wastes::Create.call(
        reported_by: users(:cajero), type: "expiration",
        dish: dishes(:arepa_recipe), measure: measures(:unidad),
        quantity: 1
      )
    end
  end
end