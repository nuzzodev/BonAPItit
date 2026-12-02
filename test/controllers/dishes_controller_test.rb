# test/controllers/dishes_controller_test.rb
require "test_helper"

class DishesControllerTest < ActionDispatch::IntegrationTest
  test "gerente can list dishes" do
    sign_in users(:gerente)
    get dishes_path
    assert_response :success
  end

  test "gerente can create recipe dish with ingredients" do
    sign_in users(:gerente)
    before_ids = Dish.pluck(:id)
    assert_difference "Dish.count", 1 do
      post dishes_path, params: {
        dish: {
          name: "Nuevo Dish #{SecureRandom.hex(4)}",
          type: "recipe",
          sale_price: 100,
          dish_ingredients_attributes: {
            "0" => { ingredient_id: ingredients(:harina_maiz).id,
                     measure_id: measures(:gramo).id,
                     usable_quantity: 100, yield_pct: "100" }
          }
        }
      }
    end
    dish = Dish.where.not(id: before_ids).first
    assert_equal "recipe", dish.type
    assert_equal 1, dish.dish_ingredients.count
    assert_equal 1.0, dish.dish_ingredients.first.yield_pct.to_f,
      "yield_pct '100' debe convertirse a 1.0"
  end

  test "gerente can create resale dish with initial stock" do
    sign_in users(:gerente)
    assert_difference "Dish.count", 1 do
      post dishes_path, params: {
        dish: {
          name: "Resale #{SecureRandom.hex(4)}",
          type: "resale",
          sale_price: 50,
          cost: 20,
          stock: 10,
          stock_min: 2
        }
      }
    end
    dish = Dish.order(created_at: :desc).first
    assert_equal 10, dish.stock.to_i
    assert_equal 2, dish.stock_min.to_i
  end

  test "strong params: type cannot change on update" do
    dish = dishes(:arepa_recipe)
    sign_in users(:gerente)
    patch dish_path(dish), params: { dish: { type: "resale", stock: 10 } }
    assert_response :unprocessable_entity
    assert_equal "recipe", dish.reload.type
  end

  test "update cannot change stock (kardex integrity, §24)" do
    dish = dishes(:refresco_resale)
    original_stock = dish.stock
    sign_in users(:gerente)

    patch dish_path(dish), params: {
      dish: { name: "Refresco modificado", stock: 9999, stock_min: 0 }
    }

    dish.reload
    assert_equal "Refresco modificado", dish.name
    assert_equal original_stock, dish.stock,
      "§24: stock no se modifica vía update. Debe ir por StockMovement " \
      "(Purchases::Create, Orders::StartPreparation, Wastes::Approve, " \
      "StockMovements::Adjust)."
  end

  test "mesonero cannot create dish" do
    sign_in users(:mesonero)
    assert_no_difference "Dish.count" do
      post dishes_path, params: { dish: { name: "X", type: "recipe", sale_price: 10 } }
    end
    assert_redirected_to root_path
  end

  test "gerente can associate up to 5 images on create" do
    sign_in users(:gerente)
    images = Array.new(5) { fixture_file_upload("image.png", "image/png") }

    assert_difference "Dish.count", 1 do
      post dishes_path, params: {
        dish: {
          name: "Plato con imágenes #{SecureRandom.hex(4)}",
          type: "recipe",
          sale_price: 100,
          images: images
        }
      }
    end

    dish = Dish.order(created_at: :desc).first
    assert_equal 5, dish.images.count
  end

  test "show and edit render individual image handling without touching lists" do
    dish = Dish.create!(name: "Plato con imagen", type: "recipe", sale_price: 100, cost: 0)
    dish.images.attach(fixture_file_upload("image.png", "image/png"))
    sign_in users(:gerente)

    get dish_path(dish)
    assert_response :success
    assert_select "img.img-thumbnail"

    get edit_dish_path(dish)
    assert_response :success
    assert_select 'input[type="file"][name="dish[images][]"]'
    assert_select "img.img-thumbnail"
  end

  test "show renders the image gallery modal with a carousel" do
    dish = Dish.create!(name: "Plato galería #{SecureRandom.hex(2)}", type: "recipe",
                        sale_price: 100, cost: 0)
    dish.images.attach(Array.new(3) { fixture_file_upload("image.png", "image/png") })
    sign_in users(:gerente)

    get dish_path(dish)

    assert_response :success
    assert_select ".image-gallery[data-controller='image-gallery']"
    assert_select ".image-gallery-thumb", count: 3
    assert_select ".image-gallery .modal .carousel-item", count: 3
    assert_select ".image-gallery .modal .carousel-indicators button", count: 3
    assert_select "a[target='_blank']", count: 0
    assert_select ".image-gallery-thumb__delete", count: 0
    assert_select ".image-uploader", count: 0
  end

  test "add_images appends new images without replacing existing ones" do
    dish = Dish.create!(name: "Plato append #{SecureRandom.hex(2)}", type: "recipe",
                        sale_price: 100, cost: 0)
    dish.images.attach(fixture_file_upload("image.png", "image/png"))
    sign_in users(:gerente)

    assert_difference -> { dish.images.count }, 1 do
      post add_images_dish_path(dish), params: {
        dish: { images: [fixture_file_upload("image.png", "image/png")] }
      }
    end

    assert_redirected_to edit_dish_path(dish)
    assert_equal 2, dish.reload.images.count
  end

  test "add_images rejects files beyond the maximum" do
    dish = Dish.create!(name: "Plato límite #{SecureRandom.hex(2)}", type: "recipe",
                        sale_price: 100, cost: 0)
    dish.images.attach(Array.new(4) { fixture_file_upload("image.png", "image/png") })
    sign_in users(:gerente)

    assert_no_difference "ActiveStorage::Attachment.count" do
      post add_images_dish_path(dish), params: {
        dish: { images: Array.new(2) { fixture_file_upload("image.png", "image/png") } }
      }
    end

    assert_redirected_to edit_dish_path(dish)
    assert_equal 4, dish.reload.images.count
  end

  test "remove_image purges the selected image" do
    dish = Dish.create!(name: "Plato remove #{SecureRandom.hex(2)}", type: "recipe",
                        sale_price: 100, cost: 0)
    dish.images.attach(Array.new(2) { fixture_file_upload("image.png", "image/png") })
    image = dish.images.attachments.first
    sign_in users(:gerente)

    assert_difference "ActiveStorage::Attachment.count", -1 do
      delete remove_image_dish_path(dish, image_id: image.id)
    end

    assert_redirected_to edit_dish_path(dish)
    assert_equal 1, dish.reload.images.count
  end

  test "edit shows delete controls and the add uploader" do
    dish = Dish.create!(name: "Plato manager #{SecureRandom.hex(2)}", type: "recipe",
                        sale_price: 100, cost: 0)
    dish.images.attach(Array.new(2) { fixture_file_upload("image.png", "image/png") })
    sign_in users(:gerente)

    get edit_dish_path(dish)

    assert_response :success
    assert_select ".image-gallery-thumb__delete", count: 2
    assert_select ".image-uploader input[type='file'][name='dish[images][]']"
    assert_select ".image-uploader input[type='submit']"
  end

  test "index renders product cards with the dish image and no table" do
    dish = Dish.create!(name: "Plato con foto #{SecureRandom.hex(2)}", type: "recipe",
                        sale_price: 100, cost: 0)
    dish.images.attach(fixture_file_upload("image.png", "image/png"))
    sign_in users(:gerente)

    get dishes_path

    assert_response :success
    assert_select ".product-card"
    assert_select ".product-card img.product-image__img[src*='/rails/active_storage']"
    assert_select "table.app-table", count: 0
  end

  test "more than 5 images renders new with 422" do
    sign_in users(:gerente)
    images = Array.new(6) { fixture_file_upload("image.png", "image/png") }

    assert_no_difference "Dish.count" do
      post dishes_path, params: {
        dish: {
          name: "Plato con demasiadas #{SecureRandom.hex(4)}",
          type: "recipe",
          sale_price: 100,
          images: images
        }
      }
    end

    assert_response :unprocessable_entity
  end
end