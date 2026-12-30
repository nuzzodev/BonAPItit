# app/services/demo/cleanup.rb
# Limpieza completa del entorno demo: elimina los datos que dejaron los
# visitantes (incluidas imágenes de Active Storage) y vuelve a sembrar el
# catálogo/órdenes de ejemplo. Solo se permite con DEMO_MODE activo.
class Demo::Cleanup < ApplicationService
  class DisabledError < StandardError; end

  def call
    raise DisabledError, "DEMO_MODE no está activo: la limpieza de demo está deshabilitada." unless Demo.enabled?

    ActiveRecord::Base.transaction do
      Demo.lock!
      clear!
      Demo::Seed.call
    end
  end

  private

  def clear!
    ActiveStorage::Attachment.delete_all
    ActiveStorage::VariantRecord.delete_all if defined?(ActiveStorage::VariantRecord)
    ActiveStorage::Blob.find_each(&:purge)

    Audited::Audit.delete_all
    StockMovement.delete_all
    IngredientPriceHistory.delete_all
    SalePriceHistory.delete_all
    PaymentDetail.delete_all
    Payment.delete_all
    OrderDetail.delete_all
    Order.delete_all
    Waste.delete_all
    PurchaseDetail.delete_all
    Purchase.delete_all
    DishCombo.delete_all
    Combo.delete_all
    DishIngredient.delete_all
    Dish.delete_all
    Customer.delete_all
    Supplier.delete_all
    Ingredient.delete_all
    User.delete_all
    Role.delete_all
    Measure.delete_all
    PaymentType.delete_all
    Setting.delete_all
  end
end
