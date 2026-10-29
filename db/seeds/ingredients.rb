if Ingredient.none?
  base_measures = Measure.where(is_base: true).to_a
  raise "No hay medidas base. Ejecuta primero db/seeds/measures.rb" if base_measures.empty?

  categories = %w[Verduras Carnes Lácteos Granos Especias Bebidas Congelados Limpieza]
  bases = [
    "Tomate", "Cebolla", "Ajo", "Papa", "Zanahoria", "Pimentón", "Lechuga",
    "Repollo", "Pollo", "Carne de res", "Cerdo", "Pescado", "Camarón",
    "Arroz", "Pasta", "Harina", "Queso", "Leche", "Mantequilla", "Huevo",
    "Aceite", "Vinagre", "Sal", "Pimienta", "Orégano", "Comino", "Canela",
    "Café", "Cacao", "Azúcar", "Miel", "Limón", "Naranja", "Manzana",
    "Plátano", "Aguacate", "Frijol", "Lenteja", "Garbanzo", "Maíz"
  ]
  varieties = [
    "fresco", "congelado", "orgánico", "nacional", "importado", "premium",
    "entero", "molido", "en polvo", "en lata", "ahumado", "deshidratado"
  ]

  used_names = []
  ingredient_count = 120

  ingredient_count.times do
    name = nil
    loop do
      name = "#{bases.sample} #{varieties.sample}"
      break unless used_names.include?(name)
    end
    used_names << name

    perishable = [ true, false ].sample

    Ingredient.create!(
      name: name,
      stock: rand(0.0..500.0).round(3),
      category: categories.sample,
      base_measure: base_measures.sample,
      stock_min: rand(0..50).round(3),
      perishable: perishable,
      shelf_life_days: perishable ? rand(2..45) : nil
    )
  end
end
