require "test_helper"
require "stringio"

class Demo::CleanupTest < ActiveSupport::TestCase
  test "removes visitor changes and active storage files then reseeds demo" do
    with_env("DEMO_MODE" => "true") do
      Demo::Seed.call

      dish = Dish.kept.find_by!(name: "Arepa demo")
      blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new("demo"), filename: "demo.txt")
      dish.images.attach(blob)

      visitor = Customer.create!(
        document_number: "V-99999999",
        full_name: "Visitante Demo",
        phone: "0414-9999999"
      )
      custom_dish = Dish.create!(
        name: "Plato visitante",
        type: "resale",
        category: "Demo",
        sale_price: 1,
        cost: 0,
        stock: 0,
        stock_min: 0
      )

      Demo::Cleanup.call

      assert_not Customer.exists?(visitor.id)
      assert_not Dish.with_discarded.exists?(custom_dish.id)
      assert_equal 0, ActiveStorage::Blob.count
      assert User.find_by!(email: "demo-admin@bonapitit.local").valid_password?(Demo::PASSWORD)
      assert Purchase.kept.find_by!(invoice_number: Demo::Seed::ANNULLABLE_PURCHASE_INVOICE).annullable?
      assert Dish.kept.exists?(name: "Arepa demo")
    end
  end

  test "is blocked when demo mode is off" do
    with_env("DEMO_MODE" => nil) do
      assert_raises(Demo::Cleanup::DisabledError) { Demo::Cleanup.call }
    end
  end
end
