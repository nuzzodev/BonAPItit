# db/migrate/20260101000018_create_purchase_details.rb
class CreatePurchaseDetails < ActiveRecord::Migration[8.0]
  def change
    create_table :purchase_details, id: :uuid do |t|
      t.references :purchase, type: :uuid, null: false, foreign_key: true
      t.references :ingredient, type: :uuid, null: false, foreign_key: true
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.references :measure, type: :uuid, null: false, foreign_key: true
      t.decimal :base_quantity, precision: 18, scale: 6, null: false
      t.decimal :unit_cost_purchase, precision: 12, scale: 4, null: false
      t.decimal :unit_cost_base, precision: 18, scale: 6, null: false
      t.decimal :line_subtotal, precision: 14, scale: 2
      t.string :batch
      t.date :expiration_date

      t.timestamps
    end

    add_check_constraint :purchase_details, "quantity > 0", name: "purchase_details_quantity_positive"
    add_check_constraint :purchase_details, "base_quantity > 0", name: "purchase_details_base_quantity_positive"
    add_check_constraint :purchase_details, "unit_cost_purchase >= 0", name: "purchase_details_unit_cost_purchase_non_negative"
    add_check_constraint :purchase_details, "unit_cost_base >= 0", name: "purchase_details_unit_cost_base_non_negative"
  end
end