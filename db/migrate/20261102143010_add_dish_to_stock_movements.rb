class AddDishToStockMovements < ActiveRecord::Migration[8.1]
  def change
    change_column_null :stock_movements, :ingredient_id, true
    add_reference :stock_movements, :dish, type: :uuid, foreign_key: true, null: true

    add_index :stock_movements, [ :dish_id, :date ]

    add_check_constraint :stock_movements,
      "(ingredient_id IS NOT NULL AND dish_id IS NULL) OR (ingredient_id IS NULL AND dish_id IS NOT NULL)",
      name: "stock_movements_item_xor"
  end
end
