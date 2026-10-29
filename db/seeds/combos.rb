if Combo.none?
  combo_bases = [
    "Combo familiar", "Combo ejecutivo", "Combo pareja", "Combo infantil",
    "Combo vegetariano", "Combo parrillero", "Combo del día", "Combo nocturno",
    "Combo desayuno", "Combo almuerzo", "Combo cena", "Combo festivo",
    "Combo playero", "Combo criollo", "Combo saludable"
  ]
  variants = [ "clásico", "premium", "especial", "para dos", "para cuatro", "del chef" ]

  used_names = []
  combo_count = 30

  combo_count.times do
    name = nil
    loop do
      name = "#{combo_bases.sample} #{variants.sample}"
      break unless used_names.include?(name)
    end
    used_names << name

    sale_price = rand(12.0..60.0).round(2)
    total_cost = (sale_price * rand(0.45..0.75)).round(2)

    Combo.create!(
      name: name,
      sale_price: sale_price,
      total_cost: total_cost,
      notes: rand < 0.3 ? Faker::Lorem.sentence : nil
    )
  end
end
