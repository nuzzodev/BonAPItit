# Reglas de negocio por entidad — BonAPItit (consolidado)

**Fecha de consolidación:** 12/11/2026
**Base:** documento original `Reglas de negocio por entidad — BonAPItit` + refinamientos de Fases 1–9 de tests.
**Convención:** ✅ = implementado y testeado. ⚠️ = discrepancia entre regla original y código. ⏳ = deuda pendiente.

---

## 1. `Ingredient` (§1)

### Reglas originales
- ✅ Nombre único entre no descartados (índice parcial `discarded_at IS NULL`).
- ✅ Stock ≥ 0 (check constraint en DB + validación en modelo).
- ✅ `base_measure_id` not null (FK a `Measure`).
- ✅ `base_measure` define el tipo (masa/volumen/unidad) que condiciona medidas válidas en recetas, compras, mermas y ajustes.
- ✅ `perishable` booleano obligatorio (default `false`).
- ✅ Al descartarse o cambiar `base_measure`, se recalculan costos de platos `recipe` (`after_update_commit`).
- ✅ `current_base_price` = último `base_price` por `effective_date desc, created_at desc`. Sin historial → `nil` (tratado como 0 en cálculos).
- ✅ Ingrediente descartado no usable en nuevas recetas (`DishIngredient#ingredient_must_be_kept`), ni compras/mermas/ajustes (servicios/modelo).
- ✅ Soft delete con `discard`.

### Refinamientos de la fase de tests
- **🔴 Nuevo**: **`stock` es de solo lectura vía form**. Solo se modifica por:
  - `Purchases::Create` (entrada de compra)
  - `Purchases::Annul` (reversión)
  - `StockMovements::Adjust` (ajuste manual con justificación)
  - `Wastes::Approve` (merma)
  - `Orders::StartPreparation` (consumo)
  - **En `create`**, se permite `stock` como valor inicial (no hay kardex previo).
  - **En `update`**, `stock` excluido de `permit`. **Bug de integridad resuelto Fase 9**.
- **Workaround Rails 8.1.4**: `recalculate_dishes_costs` usa `Dish.joins(...).where(...).distinct` (Relation, no `CollectionProxy`).

---

## 2. `Measure` (§2)

### Reglas originales
- ✅ Nombre único por `type`.
- ✅ Un solo `is_base: true` por `type` (índice parcial).
- ✅ `factor_base > 0`.
- ✅ Conversión lineal dentro del mismo `type`. Sin conversión entre tipos.
- ✅ `abbreviation` ≤ 20, `type` ≤ 50.
- ✅ Sin `discard`.
- ✅ No se puede borrar medida con referencias (FK).

### Refinamientos de la fase de tests
- **🔴 Bug corregido Fase 1**: validación `uniqueness` de `is_base` **sin `scope: :type`** → fallaba con más de un base global. **Fix**: `uniqueness: { scope: :type, conditions: -> { where(is_base: true) } }`. Alineado con el índice parcial `index_measures_on_one_base_per_type` de DB.
- **🔴 Bug corregido Fase 1**: `greater_than: 0` como validador hermano de `numericality` → `ArgumentError: Unknown validator`. **Fix**: `numericality: { greater_than: 0 }`.
- **`self.inheritance_column = nil`** obligatorio (columna `type` reservada para STI).

---

## 3. `Dish` (§3)

### Reglas originales
- ✅ Nombre único entre no descartados.
- ✅ `type ∈ {recipe, resale}`, inmutable post-create (`type_cannot_change`).
- ✅ `sale_price ≥ 0` (check constraint + validación).
- ✅ `cost ≥ 0` (recipe se calcula; resale manual).
- ✅ `profitability = (sale_price - cost) / sale_price` redondeado a 4. Si `sale_price = 0`, `profitability = 0`.
- ✅ Recipe: `stock` y `stock_min` nil (`stock_consistency_by_type` + check constraint `dishes_stock_only_for_resale`).
- ✅ Recipe: `cost` calculado desde `dish_ingredients`, no editable manualmente.
- ✅ Resale: `stock` obligatorio.
- ✅ Al cambiar `cost` o descartarse, se recalculan `total_cost` de combos (`after_update_commit :recalculate_combos_total_cost`).
- ✅ Plato descartado no usable en nuevas recetas, combos, órdenes ni compras.
- ✅ `sale_price` solo vía `SalePriceHistories::Create` (no en update del form).
- ✅ Soft delete con `discard`.

### Refinamientos de la fase de tests
- **🔴 Bug corregido Fase 8**: **`accepts_nested_attributes_for :dish_ingredients, allow_destroy: true`** y **`:dish_combos, allow_destroy: true`** faltaban. Sin esto, `DishesController#create` con nested attrs lanzaba `UnknownAttributeError`.
- **🔴 Bug corregido Fase 8**: **`yield_pct` del form** (porcentaje 0-100) no se convertía a fracción (0-1). **Fix**: `yield_pct_from_display` en `ApplicationController`, aplicado en `dishes_controller.rb` sobre `.to_h.transform_values` (los `Parameters` son inmutables).
- **🔴 Bug corregido Fase 9**: **`stock` es de solo lectura vía form** en `update`. Solo se permite `stock`/`stock_min` en `create` para `type: "resale"`. **En `update`, excluido de `permit`**. Sin esto, el form rompía el kardex.
- **Workaround Rails 8.1.4**: `calculate_cost` usa `DishIngredient.where(dish_id: id).to_a`.

### Deudas pendientes
- ⏳ **`Dish#sale_price` cambiable fuera de `SalePriceHistories::Create`** (update! directo). Validación pendiente en modelo.

---

## 4. `DishIngredient` (§4)

### Reglas originales
- ✅ Unicidad por dish (`uniqueness: { scope: :dish_id }`).
- ✅ `usable_quantity > 0`.
- ✅ `yield_pct ∈ (0, 1]`, default `1.0`.
- ✅ Measure del mismo `type` que `ingredient.base_measure.type`.
- ✅ Ingrediente no descartado (`ingredient_must_be_kept`, solo al cambiar referencia).
- ✅ `base_quantity_required = usable_quantity × (measure.factor_base / ingredient.base_measure.factor_base) / yield_pct`.
- ✅ `calculated_cost = base_quantity_required × ingredient.current_base_price`. Si descartado, `0`.
- ✅ Al guardar/eliminar, recalculan `cost` del dish (`after_save_commit` / `after_destroy_commit`).
- ⏳ **No se puede descartar** un `DishIngredient` de un plato ya vendido (histórico). **Deuda §25 #5**.

### Refinamientos de la fase de tests
- **🔴 Bug corregido Fase 3**: el cálculo de `yield_pct` en el controller (porcentaje vs fracción) estaba roto. **Fix Fase 8**.

---

## 5. `Combo` (§5)

### Reglas originales
- ✅ Nombre único entre no descartados.
- ✅ `sale_price ≥ 0` (check constraint).
- ✅ `total_cost` recalculado desde `dish_combos` (suma de `dish.cost × quantity`), solo dishes no descartados.
- ⚠️ **`total_cost` puede ser `nil`** si no hay platos (§5). **Código actual devuelve `0`, no nil**. Discrepancia.
- ✅ `sale_price` independiente del de los platos (no propaga).
- ✅ Al cambiar `cost` o descartar un plato, recalculan `total_cost` (callback en `Dish`).
- ✅ Soft delete con `discard`.
- ✅ Combo descartado no usable en nuevas órdenes.

### Refinamientos de la fase de tests
- **🔴 Bug corregido Fase 8**: **`accepts_nested_attributes_for :dish_combos, allow_destroy: true`** faltaba. Sin esto, `CombosController#create` con nested lanzaba `UnknownAttributeError`.
- **Workaround Rails 8.1.4**: `calculated_total_cost` usa `dish_combos.joins(:dish).where(...).sum(...)` (Relation, no CollectionProxy).

### Deudas pendientes
- ⏳ **`Combo#recalculate_total_cost!` usa `update_column`** (sin callbacks). Idempotente pero no auditable.

---

## 6. `DishCombo` (§6)

### Reglas originales
- ✅ Unicidad por combo (`uniqueness: { scope: :dish_id }`).
- ✅ `quantity > 0`, entero.
- ✅ Plato no descartado (`dish_must_be_kept`, al cambiar referencia).
- ✅ Al guardar/eliminar, recalculan `total_cost` del combo (`after_save_commit` / `after_destroy_commit`).

### Refinamientos de la fase de tests
- **✅ `audited associated_with: :combo`** confirmado.
- **Workaround Rails 8.1.4**: `recalculate_combo_total_costs` usa `Combo.where(id: ...)` (Relation, no CollectionProxy).

---

## 7. `Supplier` (§7)

### Reglas originales
- ✅ RIF único entre no descartados (índice parcial).
- ✅ RIF formato venezolano: `V-`, `E-` o `J-` + 6 a 9 dígitos. Normalización automática en `before_validation`.
- ✅ Nombre obligatorio.
- ✅ Soft delete con `discard`.
- ✅ Proveedor descartado no usable en nuevas compras.

### Refinamientos de la fase de tests
- **Nota**: la normalización la hace `HasVenezuelanDocument` concern (Fase 1). Confirmado.

---

## 8. `Customer` (§8)

### Reglas originales
- ✅ Documento único entre no descartados (índice parcial).
- ✅ Documento obligatorio con formato venezolano. Normalización automática.
- ✅ Nombre completo obligatorio.
- ✅ "Consumidor final" = `order.customer_id: nil`. Sin registro especial.
- ✅ Soft delete con `discard`.
- ⏳ **Cliente descartado no asignable a nuevas órdenes**. **Deuda §25 #2** (no está en modelo).

---

## 9. `Purchase` (§9)

### Reglas originales
- ✅ Número de factura único por proveedor entre no descartadas (índice parcial). Puede ser `nil`.
- ✅ `date` obligatoria.
- ✅ Proveedor obligatorio.
- ✅ `subtotal`, `tax`, `total` calculados en `Purchases::Create`. No editables manualmente.
- ✅ Anulación dentro de 1 día (`annullable?`: `created_at` y último detalle dentro de `ANNULLABLE_WINDOW = 1.day`).
- ✅ No se puede anular si: ya descartada, fuera de ventana, consumo posterior, stock insuficiente para revertir.
- ✅ Al anularse: revierte stock (movements negativos), elimina `IngredientPriceHistory` originados, marca `discarded_at`.
- ✅ Soft delete con `discard`.
- ✅ No se puede editar (no hay `update`; se anula y se crea otra).
- ✅ No se puede destruir (solo `discard`).

### Refinamientos de la fase de tests
- **🔴 Regla nueva (acordada con el usuario en Fase 5)**: **compra se crea con sus detalles en una sola transacción**. **No se pueden agregar detalles a una compra existente**.
  - `PurchaseDetails::Create` requiere `internal: true` (solo lo pasa `Purchases::Create`).
  - Llamar externamente → `InvalidPurchaseError`.
- **Workaround Rails 8.1.4**: `annullable?` usa `PurchaseDetail.where(purchase_id: id).maximum`; `remove_price_histories` usa `PurchaseDetail.where(purchase_id: id).select`.
- **Código muerto eliminado**: `remove_price_histories` ya no busca `reference_id = purchase.id` (los histories apuntan al detail).

### Deudas pendientes
- ⏳ **§25 #9**: rollback limpio si falla `IngredientPriceHistory`. Parcialmente cubierto por transacción.

---

## 10. `PurchaseDetail` (§10)

### Reglas originales
- ✅ XOR ingrediente / dish resale.
- ✅ Si dish: `type = "resale"`, `measure.type = "unit"`.
- ✅ Si ingrediente: `measure.type` = `ingredient.base_measure.type`.
- ✅ `quantity > 0`, `base_quantity > 0`.
- ✅ `unit_cost_purchase ≥ 0`, `unit_cost_base ≥ 0`.
- ✅ `base_quantity = quantity × measure.factor_base` (exacto 6 decimales).
- ✅ `unit_cost_base = unit_cost_purchase / measure.factor_base` (exacto 6 decimales).
- ✅ Inmutable: no update, no destroy. Para corregir, se anula la compra.
- ✅ Al crearse (si es ingrediente y precio difiere), crea `IngredientPriceHistory` con `origin: "purchase"`, `effective_date: purchase.date`, `reference_id: detail.id`.
- ✅ Compra asociada no descartada (`purchase_must_be_kept`, solo en `create`).

---

## 11. `Order` (§11)

### Reglas originales
- ✅ `STATUSES = %w[open in_preparation ready served paid cancelled]`. **`closed` fue eliminado**.
- ✅ `LOCKED_STATUSES = %w[paid cancelled]`.
- ✅ Máquina de estados:
  - `open → in_preparation`: primer detalle pasa a `in_preparation` (`OrderDetails::StartPreparation`).
  - `in_preparation → ready`: todos los detalles en `ready` o `served` (`OrderDetails::Ready`).
  - `ready → served`: todos en `served` o `cancelled`, al menos uno `served` (`OrderDetails::Serve` / `ServeAll`).
  - `served → paid`: solo `Orders::Pay`.
  - `open → cancelled`: solo si ningún detalle salió de `pending` (`Orders::Cancel`).
- ✅ `subtotal` = suma de detalles no cancelados (`calculate_totals`).
- ✅ `tax = subtotal × tax_rate` (fracción). La tasa se congela en `orders.tax_rate` al crear la orden y no cambia si `Setting[tax_rate]` cambia después.
- ✅ `subtotal`, `tax`, `tip` y `total` se recalculan solo mientras la orden está abierta. En `paid`/`cancelled` quedan inmutables.
- ✅ `tip` se captura en la orden antes del cobro; el pago no lo modifica.
- ✅ `total = subtotal + tax + tip`.
- ✅ `customer_id` opcional.
- ✅ `user_id` obligatorio.
- ✅ `opened_at` obligatorio.
- ✅ `closed_at` se setea al pagar o cancelar.
- ✅ Orden `paid` o `cancelled` inmutable.
- ✅ Sin `discard`.

### Refinamientos de la fase de tests
- **🔴 Bug corregido Fase 6**: **el check constraint `orders_status_valid` no aceptaba `status = 'ready'`** (sí aceptaba `'closed'`, que fue eliminado). **Migración `fix_orders_status_check`** ajustó la lista a `open, in_preparation, ready, served, paid, cancelled`.
- **Workaround Rails 8.1.4**: `recalculate_totals!` usa `order_details.reload` antes de `calculate_totals`.

### Deudas pendientes
- ✅ **Resuelto Fase 0**: `tax` se recalcula con la tasa congelada de la orden; en órdenes pagadas/canceladas no se recalcula.
- ⏳ **§25 #2**: validar `Customer` descartado en nuevas órdenes.

---

## 12. `OrderDetail` (§12)

### Reglas originales
- ✅ `STATUSES = %w[pending in_preparation ready served cancelled]`.
- ✅ `STOCK_CONSUMED_STATUSES = %w[in_preparation ready served]`.
- ✅ XOR dish / combo.
- ✅ `quantity > 0`, entero.
- ✅ `unit_price = source.sale_price` en `calculate_amounts`. No editable.
- ✅ `subtotal = unit_price × quantity` (validación exacta).
- ✅ Máquina de estados:
  - `pending → in_preparation`: solo `OrderDetails::StartPreparation` (consume stock, marca `stock_consumed`).
  - `in_preparation → ready`: solo `OrderDetails::Ready`.
  - `ready → served`: solo `OrderDetails::Serve` / `ServeAll`.
  - `in_preparation → served`: permitido por operativa relajada (`allowed_status_progression?`).
  - `pending → cancelled`: solo `OrderDetails::Cancel`.
- ✅ `cancelled` solo desde `pending`.
- ✅ No modificar detalle en `in_preparation+`, salvo transición de status permitida.
- ✅ No eliminar detalle de orden bloqueada o ya preparada.
- ✅ No crear/modificar detalle de orden `paid`, `cancelled`.
- ✅ `in_preparation` solo vía servicio (`preparation_must_consume_stock`).
- ✅ Dish/combo no descartado (`source_must_be_kept`).
- ✅ Al guardar/eliminar, recalculan totales de la orden.
- ✅ Sin `discard`.

### Refinamientos de la fase de tests
- **Workaround Rails 8.1.4**: `recalculate_order_totals` usa `Order.where(id: ...)` (Relation, no CollectionProxy).

---

## 13. `Payment` (§13)

### Reglas originales
- ✅ Una orden tiene exactamente un `Payment` (índice único en `payments.order_id`), con varios `payment_details` si hace falta.
- ✅ `total = order.total` (`total_must_complete_order`). El pago no recalcula los totales de la orden.
- ✅ Solo sobre una orden `served`.
- ✅ `sum(payment_details.amount) == payment.total`.
- ✅ `date` obligatoria.
- ✅ `created_by_id` opcional.
- ✅ Solo se crea vía `Orders::Pay`. Inmutable.
- ✅ Sin `discard`.

### Refinamientos de la fase de tests
- **🔴 Bug corregido Fase 8**: **`accepts_nested_attributes_for :payment_details, allow_destroy: true`** faltaba. Sin esto, `PaymentsController` (CanCan `load_and_authorize_resource :payment`) lanzaba `UnknownAttributeError`.
- **Workaround Rails 8.1.4**: `details_must_match_total` usa `Array(payment_details)`.

### Deudas pendientes
- ✅ **Resuelto Fase 0**: índice único `payments.order_id` + `Order.lock` + `ensure_no_previous_payment!` evitan doble pago.

---

## 14. `PaymentDetail` (§14)

### Reglas originales
- ✅ `amount > 0`.
- ✅ `reference` único por `[payment_id, payment_type_id]` (índice parcial).
- ✅ `sum(payment_details) == payment.total`.
- ✅ `sum(payment_details de la orden) == order.total`.
- ✅ Solo se crea vía `Orders::Pay`. Inmutable.
- ✅ Sin `discard`.

### Refinamientos de la fase de tests
- **Workaround Rails 8.1.4**: `payment_details_must_match_payment_total` y `payment_details_must_match_order_total` usan `Array(...)`.

---

## 15. `PaymentType` (§15)

### Reglas originales
- ✅ Nombre único entre no descartados.
- ✅ Soft delete con `discard`.
- ⏳ **Un tipo descartado no usable en compras/órdenes**. **Deuda §25 #3** (no validado en modelo).

---

## 16. `StockMovement` (§16)

### Reglas originales
- ✅ `TYPES = %w[purchase sale_consumption waste adjustment_positive adjustment_negative resale_entry resale_exit]`.
- ✅ `INGREDIENT_TYPES` y `DISH_TYPES` según ítem.
- ✅ XOR ingrediente / dish resale.
- ✅ Si dish: `type = "resale"`, `measure.type = "unit"`.
- ✅ `quantity`/`base_quantity` con signo.
- ✅ `date` obligatoria.
- ✅ `reference` polimórfico opcional.
- ✅ No permite stock negativo (validación en servicios: `InsufficientStockError`).
- ✅ Sin `discard` (inmutable, kardex).
- ✅ No se audita (el kardex es su propia traza).

### Refinamientos de la fase de tests
- **🔴 Bug corregido Fase 9**: **`stock` no editable vía form** (ni `Ingredient` ni `Dish`). Sin este fix, el kardex se desincronizaba.

---

## 17. `IngredientPriceHistory` (§17)

### Reglas originales
- ✅ `base_price ≥ 0`.
- ✅ `origin ∈ {purchase, manual_adjustment}`.
- ✅ `effective_date` obligatoria.
- ✅ `reference_id` opcional.
- ✅ Se crea solo si el precio cambia.
- ✅ Al crearse/destruirse, recalculan costos de dishes `recipe` (`after_save_commit` / `after_destroy_commit`).
- ✅ Sin `discard`. No se audita.

### Refinamientos de la fase de tests
- **Workaround Rails 8.1.4**: `recalculate_dishes_costs` usa `Dish.joins(...).where(...).distinct` (Relation, no CollectionProxy).

---

## 18. `SalePriceHistory` (§18)

### Reglas originales
- ✅ XOR dish / combo.
- ✅ `new_price ≥ 0`.
- ✅ `previous_price` puede ser `nil` (primera asignación).
- ✅ `date` obligatoria.
- ✅ `changed_by_id` opcional.
- ✅ Se crea solo vía `SalePriceHistories::Create`. El servicio actualiza `sale_price` + crea historial en transacción.
- ✅ No propaga precio entre Dish y Combo.
- ✅ Sin `discard`. No se audita.

### Refinamientos de la fase de tests
- **🔴 Bug corregido Fase 7**: **el archivo se llamaba `price.rb` pero la clase es `SalePriceHistories::Create`**. Rails no la autoloadaba. **Renombrado a `create.rb`**.
- **Deuda pendiente**: `Dish#sale_price` cambiable fuera del servicio (sin validación en modelo).

---

## 19. `Waste` (§19)

### Reglas originales
- ✅ `TYPES = %w[production expiration shortage adjustment]`.
- ✅ `STATUSES = %w[pending approved rejected]`. Default `pending`.
- ✅ XOR ingrediente / dish resale.
- ✅ Si dish: `type = "resale"`, `measure.type = "unit"`.
- ✅ `quantity > 0`, `base_quantity > 0`.
- ✅ `unit_cost_base` = `ingredient.current_base_price` o `dish.cost`. Calculado en `Wastes::Create`.
- ✅ `value ≥ 0` = `base_quantity × unit_cost_base`.
- ✅ `date` obligatoria.
- ✅ Flujo de aprobación: `Create` → pending; `Approve` → valida stock, descuenta, crea `StockMovement` tipo `waste`, approved, approved_by; `Reject` → rejected.
- ✅ Solo se aprueba/rechaza desde `pending`.
- ✅ Aprobación solo por gerente/admin (`can :approve, Waste` en `Ability`).
- ✅ Soft delete con `discard`.
- ✅ No se audita (su ciclo pending → approved/rejected es su traza).

### Refinamientos de la fase de tests
- **🔴 Refinamiento Fase 8**: **`measure_must_match_ingredient_base_measure_type`** se agregó al modelo (antes solo en `Wastes::Create`). **Consistencia con `StockMovement`** y defensa en profundidad.

---

## 20. `User` (§20)

### Reglas originales
- ✅ `email` único.
- ✅ `username` único entre no descartados (índice parcial).
- ✅ `username` obligatorio.
- ✅ `role_id` opcional.
- ✅ Devise: `database_authenticatable`, `registerable`, `recoverable`, `rememberable`, `trackable`, `lockable`, `validatable`.
- ✅ `sign_in_count`, `failed_attempts` por Devise.
- ✅ Soft delete con `discard`.
- ⏳ **Un usuario descartado no puede iniciar sesión** (`active_for_authentication?`). **Deuda §25 #1**.
- ✅ Auditado con `except:` (solo `name`, `username`, `role_id`, `discarded_at`).
- ⏳ **No se puede descartar a sí mismo**. **Deuda §25 #7** (solo en controller, no en modelo).

### Refinamientos de la fase de tests
- **🔴 Vulnerabilidad A RESUELTA Fase 2**: **`active_for_authentication?` implementado** (`super && kept?`). **Login de descartados bloqueado**. **`inactive_message` → `:account_discarded`**. **Test positivo + tripwire**.

---

## 21. `Role` (§21)

### Reglas originales
- ✅ Nombre único entre no descartados.
- ✅ Soft delete con `discard`.
- ⏳ **No descartar rol con usuarios activos**. **Deuda §25 #6** (solo en controller, no en modelo).
- ✅ Roles del sistema por seed: `Administrador`, `Gerente`, `Cajero`, `Cocinero`, `Mesonero`.
- ✅ `Ability` mapea por `role.name` (string). Cambiar el nombre rompe permisos hasta actualizar `Ability`.

---

## 22. `Setting` (§22)

### Reglas originales
- ✅ `key` único.
- ✅ Claves gestionadas: `restaurant_name`, `theme`, `tax_rate`.
- ✅ `tax_rate` guardado como fracción.
- ⚠️ **`theme` validado solo en UI**, no en modelo.
- ✅ Se crea on-demand (`find_or_initialize_by`).
- ✅ Sin `discard`.
- ✅ Auditado.

### Refinamientos de la fase de tests
- **⏳ Deuda nueva**: **`Setting#[]` y casteo de `value` a Float no implementados**. `Orders::Pay` hace `raw.to_d`. **Funciona en producción** pero es frágil.

---

## 23. `Audit` (§23)

### Reglas originales
- ✅ Audita: `Ingredient`, `Dish`, `Combo`, `Measure`, `Supplier`, `Customer`, `PaymentType`, `Role`, `User`, `Setting`, `DishIngredient`, `DishCombo`.
- ✅ No audita: `Purchase`, `PurchaseDetail`, `Order`, `OrderDetail`, `Payment`, `PaymentDetail`, `Waste`, `StockMovement`, `IngredientPriceHistory`, `SalePriceHistory`.
- ✅ `associated_with`: `Dish` → `:combos`, `DishIngredient` → `:dish`, `DishCombo` → `:combo`.
- ✅ `Current.user` puebla `user_id`/`user_type`.

### Refinamientos de la fase de tests
- **🔴 Bug corregido Fase 8**: **`audits.auditable_id`, `associated_id`, `user_id` eran `integer` pero los IDs son UUID**. Se truncaban a basura. **Migración a UUID aplicada** (`ChangeAuditsIdsToUuid`). **Data de auditoría truncada** (se asumió aceptable).
- **Tests**: `audit_test.rb` cubre los 12 modelos auditados + 10 no auditados + `Current.user` via `Audited.audit_class.as_user`.

---

## 24. Reglas transversales

### 24.1 Stock no negativo
- ✅ `Ingredient#stock`, `Dish#stock` (resale).

### 24.2 Medidas del mismo `type`
- ✅ `DishIngredient`, `PurchaseDetail`, `Waste`, `StockMovement` (excepto dish resale, que exige `unit`).
- **Refinamiento Fase 8**: **validado en modelo Y en servicio** (defensa en profundidad). `Waste` ahora tiene `measure_must_match_ingredient_base_measure_type`.

### 24.3 XOR
- ✅ `PurchaseDetail`, `StockMovement`, `Waste`: XOR ingrediente / dish resale.
- ✅ `OrderDetail`, `SalePriceHistory`: XOR dish / combo.
- **Refinamiento Fase 8**: **validado en modelo Y en servicio** (defensa en profundidad).

### 24.4 Inmutabilidad
- ✅ `PurchaseDetail` (no update, no destroy).
- ✅ `Payment`, `PaymentDetail` (solo vía `Orders::Pay`).
- ✅ `StockMovement`, `IngredientPriceHistory`, `SalePriceHistory` (kardex/historial).
- ✅ `OrderDetail`: update solo transiciones permitidas; destroy bloqueado si orden bloqueada o detalle en `in_preparation+`.

### 24.5 Soft delete
- ✅ Con `discard`: `Ingredient`, `Dish`, `Combo`, `Supplier`, `Customer`, `PaymentType`, `Role`, `User`, `Purchase`, `Waste`.
- ✅ Sin `discard`: `Order`, `OrderDetail`, `Payment`, `PaymentDetail`, `StockMovement`, `IngredientPriceHistory`, `SalePriceHistory`, `Measure`, `Setting`, `DishIngredient`, `DishCombo`.

### 24.6 Kardex ↔ stock (CRÍTICO)
- ✅ Toda transacción de stock deja `StockMovement`.
- **🔴 Refinamiento Fase 9**: **`stock` es de solo lectura vía form**. Solo se modifica por `Purchases::Create`, `Purchases::Annul`, `StockMovements::Adjust`, `Wastes::Approve`, `Orders::StartPreparation`.
- **Excepciones en `create`**: `Ingredient` con `stock: X`, `Dish` resale con `stock: X` (inicialización, no hay kardex previo).
- **En `update`**, `stock` excluido de `permit` en `ingredients_controller.rb` y `dishes_controller.rb`. **Bug crítico resuelto Fase 9**.

### 24.7 Cascada de costos
- ✅ `IngredientPriceHistory` → `Dish#cost` (recipes) → `Combo#total_cost`.
- Testeado end-to-end en Fase 8 (`cost_cascade_test.rb`).

### 24.8 Cálculo de `tax`
- ✅ Al crear la orden se congela `orders.tax_rate` desde `Setting[tax_rate]` (fracción).
- ✅ `tax = subtotal × tax_rate` de la orden. Cambios posteriores en `Setting[tax_rate]` no afectan órdenes existentes.
- ✅ `Orders::Pay` no recalcula `tax` ni `total`: solo registra el comprobante y valida que los detalles sumen `order.total`.
- ✅ `recalculate_totals!` recalcula mientras la orden está abierta; en `paid`/`cancelled` no toca los totales.

### 24.9 `Current.user`
- ✅ Para auditoría. Servicios reciben `created_by:` explícito.

---

## 25. Workarounds por bug de Rails 8.1.4

**Síntoma**: `NoMethodError: has_query_constraints?` en `CollectionProxy#reject`, `#select`, `#sum`, `#to_a` (con Ruby 3.4).

**Lugares afectados y fix aplicado**:

| # | Archivo | Método | Fix |
|---|---|---|---|
| 1 | `dish.rb` | `calculate_cost` | `DishIngredient.where(...).to_a` |
| 2 | `payment.rb` | `details_must_match_total` | `Array(payment_details)` |
| 3 | `payment_detail.rb` | `payment_details_must_match_payment_total` | `Array(...)` |
| 4 | `payment_detail.rb` | `payment_details_must_match_order_total` | `Array(...)` |
| 5 | `purchase.rb` | `annullable?` | `PurchaseDetail.where(...).maximum` |
| 6 | `purchase.rb` | `remove_price_histories` | `PurchaseDetail.where(...).select` |
| 7 | `purchases/create.rb` | `call` (subtotal) | `PurchaseDetail.where(...).sum` |
| 8 | `combo.rb` | `calculated_total_cost` | Usa `Relation` |
| 9 | `dish.rb` | `recalculate_combos_total_cost` | `DishCombo.where(...)` |
| 10 | `dish_combo.rb` | `recalculate_combo_total_costs` | `Combo.where(...)` |
| 11 | `ingredient.rb` | `recalculate_dishes_costs` | Usa `Relation` |
| 12 | `ingredient_price_history.rb` | `recalculate_dishes_costs` | Usa `Relation` |
| 13 | `order_detail.rb` | `recalculate_order_totals` | `Order.where(...)` |

**Remover** cuando se actualice Rails 8.1.5+ y el bug esté resuelto.

**Nota adicional**: `after_update_commit` **no se dispara** en tests transaccionales cuando el cambio viene de `update!`. **Workaround**: tests dedicados con `use_transactional_tests = false` y `parallelize(workers: 1)`.

---

## 26. Deudas §25 — estado a 12/11/2026

| # | Deuda | Estado |
|---|---|---|
| 1 | `User#active_for_authentication?` | ✅ **Resuelta Fase 2** |
| 2 | Validar `Customer` descartado en órdenes | ⏳ Pendiente |
| 3 | Validar `PaymentType` descartado en compras/órdenes | ⏳ Pendiente |
| 4 | `dependent: :restrict` / `:destroy` en asociaciones | ⏳ Pendiente |
| 5 | Bloquear `DishIngredient` si el plato ya se vendió | ⏳ Pendiente |
| 6 | No descartar `Role` con usuarios activos (en modelo) | ⏳ Pendiente |
| 7 | No auto-descarte de `User` (en modelo) | ⏳ Pendiente |
| 8 | Idempotencia en `Orders::Pay` | ✅ **Resuelta Fase 0** |
| 9 | `PurchaseDetail` rollback limpio | ⏳ Parcial (transacción) |
| 10 | `StockMovements::Adjust` no permite `date` pasado | ⏳ Pendiente |

---

## 27. Deudas nuevas detectadas durante los tests (Fases 1–9)

| Fase | Deuda | Estado |
|---|---|---|
| 1 | `Setting#[]` y casteo de `value` no implementados | ⏳ Pendiente |
| 3 | `Dish#sale_price` cambiable fuera de `SalePriceHistories::Create` | ⏳ Pendiente |
| 4 | `Combo#recalculate_total_cost!` no dispara callbacks (no auditable) | ⏳ Pendiente |
| 5 | `Combo#total_cost` devuelve 0 en vez de `nil` con 0 dishes | ⚠️ Discrepancia §5 |
| 6 | `Order#recalculate_totals!` no recalculaba `tax` post-pago | ✅ **Resuelta Fase 0** |
| 8 | `yield_pct` no convertía `Parameters` a `Hash` | ✅ **Resuelta Fase 8** |
| 8 | `accepts_nested_attributes_for` faltante en Dish/Combo/Payment | ✅ **Resuelta Fase 8** |
| 8 | `audits.*_id` como integer con UUIDs | ✅ **Resuelta Fase 8** (migración) |
| 9 | Edición de `stock` vía form rompía el kardex | ✅ **Resuelta Fase 9** |

---

## 28. Bugs de producción resueltos durante la fase de tests

| # | Bug | Fase | Cómo se detectó |
|---|---|---|---|
| 1 | `Measure` validaba `is_base` sin `scope: :type` | 1 | Test `one base measure per type` |
| 2 | `greater_than: 0` como validador hermano | 1 | Test `factor_base must be greater than zero` (ArgumentError) |
| 3 | `User#active_for_authentication?` no implementado → login de descartados | 2 | Test `discarded user cannot authenticate` |
| 4 | `orders_status_valid` no aceptaba `status: 'ready'` | 6 | Test `Ready` fallaba con CheckViolation |
| 5 | `SalePriceHistories::Create` en archivo `price.rb` (no autoloadable) | 7 | Test `SalePriceHistories::Create` NameError |
| 6 | `accepts_nested_attributes_for` faltante en Dish/Combo/Payment | 8 | Tests de controllers fallaban |
| 7 | `yield_pct` no convertido a fracción en `dishes_controller.rb` | 8 | Test `create recipe dish with ingredients` |
| 8 | `audits.*_id` como integer con UUIDs | 8 | Test `DishIngredient audit associated with Dish` |
| 9 | Edición de `stock` vía form rompía el kardex | 9 | Tests de integridad de stock en controllers |

**Todos resueltos**. Este apartado queda como referencia histórica.

---

## 29. Convenciones de tests (aprendidas durante Fases 1–9)

### 29.1 Mensajes de error en español
- `config.i18n.default_locale = :es`.
- Tests deben esperar mensajes en español (`"ya está registrado"`, `"no puede estar en blanco"`).
- **Agregar** `record_invalid` y `not_an_integer` a `es.yml` (bug i18n resuelto Fase 6).

### 29.2 Callbacks de commit
- `after_save_commit`, `after_update_commit`, `after_destroy_commit` **sí corren en tests** en Rails 8.1.4 + Ruby 3.4 (a diferencia de versiones anteriores).
- **Excepción**: `after_update_commit` **no corre en tests transaccionales** cuando el cambio viene de `update!`. **Workaround**: tests dedicados con `use_transactional_tests = false` y `parallelize(workers: 1)`.
- **Teardown manual obligatorio** en tests con `use_transactional_tests = false`. **Orden hijos → padres** para FKs.

### 29.3 Fixtures
- **Nombre en singular** (`gramo:`, no `gramos:`).
- **Usar labels existentes** (`supplier: proveedor_nacional`, no `proveedor_activo`).
- **No mezclar fixtures de creación** (creaciones en runtime son más claras).

### 29.4 Paralelización
- **`parallelize(workers: 1)`** en Windows (no hay `fork()`).
- **`parallelize(workers: 1)`** en clases con `use_transactional_tests = false`.

### 29.5 Strong params
- **No pasar `Parameters` a servicios** que hagan `.to_h` → `ForbiddenAttributesError`.
- **`permit` explícito** en cada controller, aunque CanCan construya con `resource_params`.
- **`permit` anidado** (`dish_ingredients_attributes: %i[...]`) cuando se usa `accepts_nested_attributes_for`.
- **Modificar `Parameters` requiere `.to_h`** antes de asignar (inmutables).

---

## 30. Cobertura de tests a 12/11/2026

| Tipo | Archivos | Tests | Estado |
|---|---|---|---|
| Modelos | ~20 | ~150 | ✅ |
| Servicios | ~12 | ~70 | ✅ |
| Integración | 5 | 17 | ✅ |
| Controllers | 14 | ~60 | ✅ |
| **Total** | **~51** | **~320** | **0 failures** |

**Skips activos (~6)**:
- `total_must_equal_subtotal_+_tax_+_tip` (order_test.rb) — validación defensiva, no puede fallar en flujo normal.
- 4 skips en `purchase_detail_test.rb` / `purchase_details/create_test.rb` por callbacks transaccionales.
- 1 skip en `stock_movements/adjust_test.rb` (§25 #10).

---

**Fin del documento.**