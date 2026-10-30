class RemoveUnitCostFromOrderDetails < ActiveRecord::Migration[8.1]
  def change
    remove_check_constraint :order_details,
      "unit_price >= 0 AND unit_cost >= 0 AND subtotal >= 0",
      name: "order_details_amounts_non_negative"

    remove_column :order_details, :unit_cost, type: :decimal, precision: 14, scale: 2, null: false

    add_check_constraint :order_details, "unit_price >= 0 AND subtotal >= 0",
      name: "order_details_amounts_non_negative"
  end
end
