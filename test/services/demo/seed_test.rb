require "test_helper"

class Demo::SeedTest < ActiveSupport::TestCase
  test "creates demo accounts with published credentials without destroying existing data" do
    existing_ingredient = ingredients(:harina_maiz)
    existing_user = users(:admin)

    with_env("DEMO_MODE" => "true") do
      Demo::Seed.call
    end

    assert Ingredient.exists?(existing_ingredient.id)
    assert User.exists?(existing_user.id)

    admin = User.find_by!(email: "demo-admin@bonapitit.local")
    assert_equal "Administrador", admin.role.name
    assert admin.valid_password?(Demo::PASSWORD)
    assert_equal Demo::ACCOUNTS.size, User.where("email LIKE ?", "demo-%@bonapitit.local").count
    Demo::ACCOUNTS.each do |account|
      assert User.find_by(email: account[:email]).kept?
    end
  end

  test "seeds showcase data: annullable invoice, orders and a discarded dish" do
    with_env("DEMO_MODE" => "true") { Demo::Seed.call }

    admin = User.find_by!(email: "demo-admin@bonapitit.local")

    purchase = Purchase.kept.find_by!(invoice_number: Demo::Seed::ANNULLABLE_PURCHASE_INVOICE)
    assert purchase.annullable?
    Purchases::Annul.call(purchase: purchase, created_by: admin)
    assert purchase.reload.discarded?

    assert Order.exists?(notes: Demo::Seed::ORDER_NOTES[:open], status: "open")
    assert Order.exists?(notes: Demo::Seed::ORDER_NOTES[:served], status: "served")
    paid = Order.find_by!(notes: Demo::Seed::ORDER_NOTES[:paid])
    assert_equal "paid", paid.status
    assert paid.payments.exists?

    retired = Dish.with_discarded.find_by(name: "Plato retirado demo")
    assert retired.present?
    assert retired.discarded?

    assert Setting.find_by(key: Demo::INITIALIZED_KEY).present?
    assert Setting.find_by(key: Demo::LAST_CLEANUP_KEY).present?
  end

  test "is idempotent and does not duplicate demo data" do
    with_env("DEMO_MODE" => "true") do
      Demo::Seed.call
      counts = [ User.count, Dish.count, Order.count, Purchase.count, Ingredient.count ]

      Demo::Seed.call

      assert_equal counts, [ User.count, Dish.count, Order.count, Purchase.count, Ingredient.count ]
    end
  end
end
