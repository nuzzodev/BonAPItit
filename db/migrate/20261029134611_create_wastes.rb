# db/migrate/20260101000019_create_wastes.rb
class CreateWastes < ActiveRecord::Migration[8.0]
  def change
    create_table :wastes, id: :uuid do |t|
      t.references :ingredient, type: :uuid, null: false, foreign_key: true
      t.datetime :date, null: false
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.references :measure, type: :uuid, null: false, foreign_key: true
      t.decimal :base_quantity, precision: 18, scale: 6, null: false
      t.decimal :unit_cost_base, precision: 18, scale: 6, null: false
      t.decimal :value, precision: 14, scale: 2, null: false
      t.string :type, null: false, limit: 30
      t.text :reason
      t.string :status, null: false, limit: 30, default: "pending"
      t.references :reported_by, type: :uuid, foreign_key: { to_table: :users }, null: true
      t.references :approved_by, type: :uuid, foreign_key: { to_table: :users }, null: true
      t.datetime :discarded_at

      t.timestamps
    end

    add_index :wastes, :date
    add_index :wastes, :status
    add_index :wastes, :discarded_at
    add_check_constraint :wastes, "quantity > 0", name: "wastes_quantity_positive"
    add_check_constraint :wastes, "base_quantity > 0", name: "wastes_base_quantity_positive"
    add_check_constraint :wastes, "value >= 0", name: "wastes_value_non_negative"
    add_check_constraint :wastes,
      "type IN ('production', 'expiration', 'shortage', 'adjustment')",
      name: "wastes_type_valid"
    add_check_constraint :wastes,
      "status IN ('pending', 'approved', 'rejected')",
      name: "wastes_status_valid"
  end
end