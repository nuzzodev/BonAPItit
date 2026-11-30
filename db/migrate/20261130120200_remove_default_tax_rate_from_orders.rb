class RemoveDefaultTaxRateFromOrders < ActiveRecord::Migration[8.1]
  def change
    # Sin default: `nil` significa "tomar la tasa vigente al crear la orden".
    # Un `0` explícito sigue siendo válido para órdenes exentas.
    change_column_default :orders, :tax_rate, from: 0.0, to: nil
  end
end
