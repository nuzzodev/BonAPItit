class RecalculateOpenOrderTaxes < ActiveRecord::Migration[8.1]
  def up
    # Las órdenes abiertas pudieron quedar con tax = 0 antes del snapshot.
    # Se recalculan una sola vez; las pagadas/canceladas conservan su historia.
    execute <<~SQL
      UPDATE orders
      SET tax = ROUND(subtotal * tax_rate, 2),
          total = subtotal + ROUND(subtotal * tax_rate, 2) + tip
      WHERE status NOT IN ('paid', 'cancelled')
    SQL
  end

  def down
    # Migración de datos: no se revierte para no perder los montos corregidos.
  end
end
