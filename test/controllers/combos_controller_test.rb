# test/controllers/combos_controller_test.rb
require "test_helper"

class CombosControllerTest < ActionDispatch::IntegrationTest
  test "gerente can create combo" do
    sign_in users(:gerente)
    before_ids = Combo.pluck(:id)
    assert_difference "Combo.count", 1 do
      post combos_path, params: {
        combo: {
          name: "Combo #{SecureRandom.hex(4)}",
          sale_price: 200
        }
      }
    end
    assert_redirected_to combos_path
    combo = Combo.where.not(id: before_ids).first
    assert_equal 200.0, combo.sale_price.to_f
  end

  test "gerente can create combo with nested dish_combos" do
    sign_in users(:gerente)
    before_ids = Combo.pluck(:id)
    assert_difference "Combo.count", 1 do
      post combos_path, params: {
        combo: {
          name: "Combo #{SecureRandom.hex(4)}",
          sale_price: 200,
          dish_combos_attributes: {
            "0" => { dish_id: dishes(:refresco_resale).id, quantity: 2 }
          }
        }
      }
    end
    assert_redirected_to combos_path
    combo = Combo.where.not(id: before_ids).first
    assert_equal 1, combo.dish_combos.count,
      "accepts_nested_attributes_for :dish_combos debe construir 1 DishCombo"
  end

  test "mesonero cannot manage combos" do
    sign_in users(:mesonero)
    get combos_path
    assert_redirected_to root_path
  end

  test "gerente can discard combo" do
    combo = combos(:combo_almuerzo)
    sign_in users(:gerente)
    delete combo_path(combo)
    assert combo.reload.discarded?
  end

  test "gerente can associate up to 5 images on create" do
    sign_in users(:gerente)
    images = Array.new(5) { fixture_file_upload("image.png", "image/png") }

    assert_difference "Combo.count", 1 do
      post combos_path, params: {
        combo: {
          name: "Combo con imágenes #{SecureRandom.hex(4)}",
          sale_price: 200,
          images: images
        }
      }
    end

    combo = Combo.order(created_at: :desc).first
    assert_equal 5, combo.images.count
  end

  test "show and edit render individual image handling without touching lists" do
    combo = Combo.create!(name: "Combo con imagen", sale_price: 200)
    combo.images.attach(fixture_file_upload("image.png", "image/png"))
    sign_in users(:gerente)

    get combo_path(combo)
    assert_response :success
    assert_select "img.img-thumbnail"

    get edit_combo_path(combo)
    assert_response :success
    assert_select 'input[type="file"][name="combo[images][]"]'
    assert_select "img.img-thumbnail"
  end

  test "show renders the image gallery modal with a carousel" do
    combo = Combo.create!(name: "Combo galería #{SecureRandom.hex(2)}", sale_price: 200)
    combo.images.attach(Array.new(3) { fixture_file_upload("image.png", "image/png") })
    sign_in users(:gerente)

    get combo_path(combo)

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
    combo = Combo.create!(name: "Combo append #{SecureRandom.hex(2)}", sale_price: 200)
    combo.images.attach(fixture_file_upload("image.png", "image/png"))
    sign_in users(:gerente)

    assert_difference -> { combo.images.count }, 1 do
      post add_images_combo_path(combo), params: {
        combo: { images: [fixture_file_upload("image.png", "image/png")] }
      }
    end

    assert_redirected_to edit_combo_path(combo)
    assert_equal 2, combo.reload.images.count
  end

  test "add_images rejects files beyond the maximum" do
    combo = Combo.create!(name: "Combo límite #{SecureRandom.hex(2)}", sale_price: 200)
    combo.images.attach(Array.new(4) { fixture_file_upload("image.png", "image/png") })
    sign_in users(:gerente)

    assert_no_difference "ActiveStorage::Attachment.count" do
      post add_images_combo_path(combo), params: {
        combo: { images: Array.new(2) { fixture_file_upload("image.png", "image/png") } }
      }
    end

    assert_redirected_to edit_combo_path(combo)
    assert_equal 4, combo.reload.images.count
  end

  test "remove_image purges the selected image" do
    combo = Combo.create!(name: "Combo remove #{SecureRandom.hex(2)}", sale_price: 200)
    combo.images.attach(Array.new(2) { fixture_file_upload("image.png", "image/png") })
    image = combo.images.attachments.first
    sign_in users(:gerente)

    assert_difference "ActiveStorage::Attachment.count", -1 do
      delete remove_image_combo_path(combo, image_id: image.id)
    end

    assert_redirected_to edit_combo_path(combo)
    assert_equal 1, combo.reload.images.count
  end

  test "edit shows delete controls and the add uploader" do
    combo = Combo.create!(name: "Combo manager #{SecureRandom.hex(2)}", sale_price: 200)
    combo.images.attach(Array.new(2) { fixture_file_upload("image.png", "image/png") })
    sign_in users(:gerente)

    get edit_combo_path(combo)

    assert_response :success
    assert_select ".image-gallery-thumb__delete", count: 2
    assert_select ".image-uploader input[type='file'][name='combo[images][]']"
    assert_select ".image-uploader input[type='submit']"
  end

  test "index renders product cards with the combo image and no table" do
    combo = Combo.create!(name: "Combo con foto #{SecureRandom.hex(2)}", sale_price: 200)
    combo.images.attach(fixture_file_upload("image.png", "image/png"))
    sign_in users(:gerente)

    get combos_path

    assert_response :success
    assert_select ".product-card"
    assert_select ".product-card img.product-image__img[src*='/rails/active_storage']"
    assert_select "table.app-table", count: 0
  end

  test "more than 5 images renders new with 422" do
    sign_in users(:gerente)
    images = Array.new(6) { fixture_file_upload("image.png", "image/png") }

    assert_no_difference "Combo.count" do
      post combos_path, params: {
        combo: {
          name: "Combo con demasiadas #{SecureRandom.hex(4)}",
          sale_price: 200,
          images: images
        }
      }
    end

    assert_response :unprocessable_entity
  end
end