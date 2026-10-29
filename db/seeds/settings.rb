setting_rows = {
  "restaurant_name" => [ "BonAPItit", "Nombre comercial del restaurante." ],
  "restaurant_address" => [ "Av. Principal, Caracas, Venezuela", "Dirección fiscal del restaurante." ],
  "restaurant_phone" => [ "+58 212 555 0101", "Teléfono principal de contacto." ],
  "currency" => [ "USD", "Moneda utilizada para precios y cobros." ],
  "tax_rate" => [ "0.16", "Porcentaje de impuesto aplicado a las órdenes." ],
  "service_charge_pct" => [ "0.10", "Porcentaje sugerido de propina o servicio." ],
  "invoice_prefix" => [ "FAC", "Prefijo utilizado en los números de factura." ],
  "low_stock_alert" => [ "true", "Activa las alertas de inventario bajo." ],
  "allow_negative_stock" => [ "false", "Permite o bloquea existencias negativas." ],
  "opening_time" => [ "08:00", "Hora de apertura del restaurante." ],
  "closing_time" => [ "22:00", "Hora de cierre del restaurante." ],
  "timezone" => [ "America/Caracas", "Zona horaria operativa del restaurante." ]
}

setting_rows.each do |key, (value, description)|
  Setting.find_or_create_by!(key: key) do |setting|
    setting.value = value
    setting.description = description
  end
end
