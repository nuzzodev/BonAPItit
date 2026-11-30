class AddTaxRateToOrders < ActiveRecord::Migration[8.1]
  def up
    add_column :orders, :tax_rate, :decimal, precision: 5, scale: 4, default: 0.0

    # Backfill: recupera la tasa histórica de cada orden a partir del IVA ya
    # calculado. Las órdenes sin impuesto usan la tasa vigente en Settings.
    current = select_value("SELECT value FROM settings WHERE key = 'tax_rate' LIMIT 1")
    current = current.present? ? current.to_d : 0.to_d

    execute <<~SQL
      UPDATE orders
      SET tax_rate = CASE
        WHEN subtotal > 0 AND tax > 0 THEN ROUND(tax / subtotal, 4)
        ELSE #{current}
      END
    SQL

    change_column_null :orders, :tax_rate, false
  end

  def down
    remove_column :orders, :tax_rate
  end
end
