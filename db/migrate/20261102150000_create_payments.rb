class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    create_table :payments, id: :uuid do |t|
      t.references :order, type: :uuid, null: false, foreign_key: true
      t.decimal :total, precision: 14, scale: 2, null: false
      t.datetime :date, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.references :created_by, type: :uuid, foreign_key: { to_table: :users }, null: true

      t.timestamps
    end

    add_index :payments, :date
  end
end
