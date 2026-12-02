# test/models/has_images_test.rb
require "test_helper"

class HasImagesTest < ActiveSupport::TestCase
  test "dish accepts up to 5 images" do
    dish = Dish.new(name: "Plato con imágenes", type: "recipe", sale_price: 10, cost: 0)
    dish.images = image_attachables(5)

    assert dish.valid?, dish.errors.full_messages.inspect
    dish.save!

    assert_equal 5, dish.reload.images.count
    assert_equal 5, dish.image_count
  end

  test "dish rejects more than 5 images" do
    dish = Dish.new(name: "Plato con demasiadas imágenes", type: "recipe", sale_price: 10, cost: 0)
    dish.images = image_attachables(6)

    assert_not dish.valid?
    assert_includes dish.errors[:images], "no puede tener más de 5 imágenes"
  end

  test "combo accepts up to 5 images" do
    combo = Combo.new(name: "Combo con imágenes", sale_price: 100)
    combo.images = image_attachables(5)

    assert combo.valid?, combo.errors.full_messages.inspect
    combo.save!

    assert_equal 5, combo.reload.images.count
  end

  test "combo rejects more than 5 images" do
    combo = Combo.new(name: "Combo con demasiadas imágenes", sale_price: 100)
    combo.images = image_attachables(6)

    assert_not combo.valid?
    assert_includes combo.errors[:images], "no puede tener más de 5 imágenes"
  end

  test "appending beyond 5 is invalid and does not persist extra images" do
    dish = Dish.create!(name: "Plato append", type: "recipe", sale_price: 10, cost: 0)
    dish.images.attach(image_attachables(4))

    assert_equal 4, dish.reload.images.count
    assert dish.image_slot_available?

    dish.images.attach(image_attachables(2))

    assert_not dish.valid?
    assert_includes dish.errors[:images], "no puede tener más de 5 imágenes"
    assert_equal 4, dish.reload.images.count
  end

  private

  def image_attachables(count)
    Array.new(count) do |i|
      {
        io: StringIO.new("image-#{i}"),
        filename: "image-#{i}.png",
        content_type: "image/png"
      }
    end
  end
end
