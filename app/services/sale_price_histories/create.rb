# app/services/sale_price_histories/create.rb
class SalePriceHistories::Create < ApplicationService
  class InvalidPriceError < StandardError; end

  def initialize(dish: nil, combo: nil, new_price:, reason: nil, changed_by:, date: Time.current)
    @dish = dish
    @combo = combo
    @new_price = new_price.to_d
    @reason = reason
    @changed_by = changed_by
    @date = date
  end

  def call
    ActiveRecord::Base.transaction do
      validate_item_xor!
      validate_new_price!

      if @dish.present?
        update_dish_price!
      else
        update_combo_price!
      end
    end
  end

  private

  def validate_item_xor!
    return if @dish.present? ^ @combo.present?

    raise InvalidPriceError, "debe indicar un platillo o un combo, pero no ambos"
  end

  def validate_new_price!
    return if @new_price >= 0.to_d

    raise InvalidPriceError, "el nuevo precio no puede ser negativo"
  end

  def update_dish_price!
    dish = Dish.lock.find(@dish.id)
    previous_price = dish.sale_price.to_d

    dish.update!(sale_price: @new_price)

    SalePriceHistory.create!(
      dish: dish,
      previous_price: previous_price,
      new_price: @new_price,
      reason: @reason,
      date: @date,
      changed_by: @changed_by
    )
  end

  def update_combo_price!
    combo = Combo.lock.find(@combo.id)
    previous_price = combo.sale_price.to_d

    combo.update!(sale_price: @new_price)

    SalePriceHistory.create!(
      combo: combo,
      previous_price: previous_price,
      new_price: @new_price,
      reason: @reason,
      date: @date,
      changed_by: @changed_by
    )
  end
end