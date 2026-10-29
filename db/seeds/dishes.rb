if Dish.none?
  categories = %w[Entradas Platos\ fuertes Postres Bebidas Ensaladas Desayunos]
  dish_bases = [
    "Pabellón criollo", "Arepa rellena", "Pasta carbonara", "Pizza margarita",
    "Hamburguesa clásica", "Pollo a la plancha", "Parrilla mixta", "Sopa de pollo",
    "Ensalada César", "Ensalada tropical", "Tacos de carne", "Burrito de pollo",
    "Lasagna boloñesa", "Risotto de champiñones", "Salmón al horno", "Camarones al ajillo",
    "Arroz con pollo", "Asado negro", "Ceviche mixto", "Paella valenciana",
    "Sándwich club", "Wrap de vegetales", "Pancakes con miel", "Tortilla española",
    "Costillas BBQ", "Alitas picantes", "Nachos con queso", "Deditos de queso",
    "Brownie con helado", "Cheesecake de fresa", "Flan de caramelo", "Tiramisú",
    "Limonada natural", "Jugo de naranja", "Café latte", "Batido de chocolate",
    "Agua mineral", "Refresco de cola", "Cerveza artesanal", "Vino de la casa"
  ]
  variants = [ "", " de la casa", " tradicional", " especial", " gourmet", " del chef" ]

  used_names = []
  dish_count = 100

  dish_count.times do |index|
    name = nil
    loop do
      name = "#{dish_bases.sample}#{variants.sample}"
      break unless used_names.include?(name)
    end
    used_names << name

    type = index < 70 ? "recipe" : "resale"
    sale_price = rand(5.0..35.0).round(2)
    cost = (sale_price * rand(0.35..0.70)).round(2)
    profitability = ((sale_price - cost) / sale_price).round(4)

    attributes = {
      name: name,
      category: categories.sample,
      type: type,
      sale_price: sale_price,
      cost: cost,
      profitability: profitability,
      notes: rand < 0.2 ? Faker::Lorem.sentence : nil
    }

    if type == "resale"
      attributes[:stock] = rand(0.0..80.0).round(3)
      attributes[:stock_min] = rand(1..10).round(3)
    end

    Dish.create!(attributes)
  end
end
