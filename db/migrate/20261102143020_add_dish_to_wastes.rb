class AddDishToWastes < ActiveRecord::Migration[8.1]
  def change
    change_column_null :wastes, :ingredient_id, true
    add_reference :wastes, :dish, type: :uuid, foreign_key: true, null: true

    add_check_constraint :wastes,
      "(ingredient_id IS NOT NULL AND dish_id IS NULL) OR (ingredient_id IS NULL AND dish_id IS NOT NULL)",
      name: "wastes_item_xor"
  end
end
