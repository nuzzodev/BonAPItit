# db/seeds/00_reset.rb
# Borra todos los datos en orden de dependencias (hijos primero).
# Se ejecuta solo si SEED_RESET=1.

puts "  Borrando datos transaccionales..."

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

puts "  ✓ Base de datos limpia."