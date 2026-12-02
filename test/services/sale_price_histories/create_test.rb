# test/services/sale_price_histories/create_test.rb
require "test_helper"

class SalePriceHistories::CreateTest < ActiveSupport::TestCase
  test "updates dish sale_price and creates history" do
    dish = dishes(:refresco_resale)
    before = dish.sale_price.to_f

    SalePriceHistories::Create.call(
      dish: dish, new_price: 25, changed_by: users(:gerente)
    )

    assert_equal 25.0, dish.reload.sale_price.to_f
    history = SalePriceHistory.where(dish: dish).order(:created_at).last
    assert_equal before, history.previous_price.to_f
    assert_equal 25.0, history.new_price.to_f
  end

  test "updates combo sale_price and creates history" do
    combo = combos(:combo_almuerzo)
    SalePriceHistories::Create.call(
      combo: combo, new_price: 200, changed_by: users(:gerente)
    )
    assert_equal 200.0, combo.reload.sale_price.to_f
    assert SalePriceHistory.exists?(combo: combo)
  end

  test "raises if both dish and combo" do
    assert_raises(SalePriceHistories::Create::InvalidPriceError) do
      SalePriceHistories::Create.call(
        dish: dishes(:refresco_resale), combo: combos(:combo_almuerzo),
        new_price: 10, changed_by: users(:gerente)
      )
    end
  end

  test "raises if new_price is negative" do
    assert_raises(SalePriceHistories::Create::InvalidPriceError) do
      SalePriceHistories::Create.call(
        dish: dishes(:refresco_resale), new_price: -1,
        changed_by: users(:gerente)
      )
    end
  end
end