# test/models/audit_test.rb
require "test_helper"

class AuditTest < ActiveSupport::TestCase
  AUDITED_MODELS = [
    Ingredient, Dish, Combo, Measure, Supplier, Customer,
    PaymentType, Role, User, Setting, DishIngredient, DishCombo
  ].freeze

  NOT_AUDITED_MODELS = [
    Purchase, PurchaseDetail, Order, OrderDetail, Payment,
    PaymentDetail, Waste, StockMovement, IngredientPriceHistory,
    SalePriceHistory
  ].freeze

  test "audited models have audits instance method" do
    AUDITED_MODELS.each do |model|
      instance = model.new
      assert instance.respond_to?(:audits),
        "#{model.name} debería tener audits (audited en el modelo)"
    end
  end

  test "not audited models do NOT have audits instance method" do
    NOT_AUDITED_MODELS.each do |model|
      instance = model.new
      assert_not instance.respond_to?(:audits),
        "#{model.name} NO debería tener audits (§23)"
    end
  end

  test "creating an Ingredient generates an Audit" do
    before = Audited::Audit.where(auditable_type: "Ingredient").count
    Ingredient.create!(name: "Audit Test #{SecureRandom.hex(4)}",
                       base_measure: measures(:gramo),
                       stock: 0, perishable: false)
    assert_operator Audited::Audit.where(auditable_type: "Ingredient").count, :>, before
  end

  test "creating a Purchase does NOT audit Purchase or PurchaseDetail" do
    before_purchase = Audited::Audit.where(auditable_type: "Purchase").count
    before_detail   = Audited::Audit.where(auditable_type: "PurchaseDetail").count

    Purchases::Create.call(
      supplier: suppliers(:proveedor_nacional),
      payment_type: payment_types(:efectivo_bs),
      date: Date.current,
      details: [{ ingredient: ingredients(:harina_maiz),
                  measure: measures(:gramo),
                  quantity: 10, unit_cost_purchase: 1 }],
      invoice_number: "AUD-#{SecureRandom.hex(4)}"
    )

    assert_equal before_purchase,
      Audited::Audit.where(auditable_type: "Purchase").count,
      "Purchase no debería auditarse (tiene su propia traza en StockMovement)"
    assert_equal before_detail,
      Audited::Audit.where(auditable_type: "PurchaseDetail").count,
      "PurchaseDetail no debería auditarse"
  end

  test "DishIngredient audit is associated with Dish" do
    dish = dishes(:arepa_recipe)
    DishIngredient.create!(dish: dish, ingredient: ingredients(:aceite_vegetal),
                           measure: measures(:mililitro),
                           usable_quantity: 10, yield_pct: 1.0)
    audit = Audited::Audit.where(auditable_type: "DishIngredient").order(:created_at).last
    assert audit.present?, "Debe existir un audit de DishIngredient"
    assert_equal "Dish", audit.associated_type
    # associated_id puede ser UUID o integer según la migración de audited.
    # Si es integer, es un BUG de migración (ver nota abajo).
    assert_equal dish.id.to_s, audit.associated_id.to_s,
      "associated_id debe coincidir con el id del Dish " \
      "(si falla con integer, verificar migración de audits: debe ser uuid)"
  end

  test "audit user_id is populated when using Audited.audit_class.as_user" do
    user = users(:admin)
    Audited.audit_class.as_user(user) do
      Ingredient.create!(name: "Audit User #{SecureRandom.hex(4)}",
                         base_measure: measures(:gramo),
                         stock: 0, perishable: false)
    end
    audit = Audited::Audit.where(auditable_type: "Ingredient").order(:created_at).last
    assert_equal user.id.to_s, audit.user_id.to_s
    assert_equal "User", audit.user_type
  end
end