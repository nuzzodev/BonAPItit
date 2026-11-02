class AddDishToPurchaseDetails < ActiveRecord::Migration[8.1]
  def change
    change_column_null :purchase_details, :ingredient_id, true
    add_reference :purchase_details, :dish, type: :uuid, foreign_key: true, null: true

    add_check_constraint :purchase_details,
      "(ingredient_id IS NOT NULL AND dish_id IS NULL) OR (ingredient_id IS NULL AND dish_id IS NOT NULL)",
      name: "purchase_details_item_xor"
  end
end
