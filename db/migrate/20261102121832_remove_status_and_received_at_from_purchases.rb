class RemoveStatusAndReceivedAtFromPurchases < ActiveRecord::Migration[8.1]
  def change
    remove_check_constraint :purchases,
      "status IN ('draft', 'received', 'cancelled')",
      name: "purchases_status_valid"

    remove_index :purchases, :status
    remove_column :purchases, :status, type: :string, limit: 30, default: "draft", null: false
    remove_column :purchases, :received_at, type: :datetime
  end
end
