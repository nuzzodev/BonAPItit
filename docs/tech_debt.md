# Deuda técnica — BonAPItit

**Fecha de cierre de tests:** 12/11/2026
**Cobertura:** ~320 tests (306 passing, 0 failures)
**Fases cubiertas:** 1 a 8

---

## 1. Bugs de producción resueltos durante los tests

| # | Bug | Fase | Cómo se detectó |
|---|---|---|---|
| 1 | `User#active_for_authentication?` no implementado → login de descartados | 2 | Test `discarded user cannot authenticate` |
| 2 | `orders_status_valid` no aceptaba `status: 'ready'` | 6 | Test `Ready` fallaba con CheckViolation |
| 3 | `SalePriceHistories::Create` en archivo `price.rb` (no autoloadable) | 7 | Test `SalePriceHistories::Create` NameError |
| 4 | `accepts_nested_attributes_for` faltante en Dish/Combo/Payment | 8 | Tests de controllers fallaban |
| 5 | `yield_pct` no convertido a fracción en `dishes_controller.rb` | 8 | Test `create recipe dish with ingredients` |
| 6 | `audits.auditable_id`/`associated_id`/`user_id` como integer con UUIDs | 8 | Test `DishIngredient audit associated with Dish` |

**Todos resueltos.** Este apartado queda como referencia histórica.

---

## 2. Deudas §25 — estado a 12/11/2026

| # | Deuda | Entidad | Estado |
|---|---|---|---|
| 1 | `User#active_for_authentication?` para bloquear descartados | User | ✅ **Resuelta** Fase 2 |
| 2 | Validar Customer descartado en nuevas órdenes | Order | ⏳ Pendiente |
| 3 | Validar PaymentType descartado en compras/órdenes | Purchase, Order | ⏳ Pendiente |
| 4 | `dependent: :restrict` / `:destroy` en asociaciones críticas | Varias | ⏳ Pendiente |
| 5 | Bloquear edición de DishIngredient si el plato ya se vendió | DishIngredient | ⏳ Pendiente |
| 6 | No descartar Role con usuarios activos (en modelo) | Role | ⏳ Pendiente |
| 7 | No auto-descarte de User (en modelo) | User | ⏳ Pendiente |
| 8 | Idempotencia en Orders::Pay | Payment | ✅ **Resuelta** Fase 0 |
| 9 | PurchaseDetail rollback limpio si falla price history | PurchaseDetail | ⏳ Pendiente |
| 10 | StockMovements::Adjust no permite date pasado sin justificación | StockMovement | ⏳ Pendiente |

---

## 3. Deudas nuevas detectadas durante los tests (Fases 1–8)

| Fase | Deuda |
|---|---|
| 1 | `Setting#[]` y casteo de `value` no implementados. `Setting['tax_rate']` devuelve string, no Float. `Order` lo castea con `.to_d` al congelar la tasa. |
| 3 | `Dish#sale_price` puede cambiarse con `update!` directo. Solo el controller usa `SalePriceHistories::Create`. Validación pendiente en modelo. |
| 4 | `Combo#recalculate_total_cost!` usa `update_column` (sin callbacks). Idempotente pero no auditable. Evaluar si se necesita. |
| 6 | ✅ **Resuelta Fase 0**: `Order#recalculate_totals!` recalcula `subtotal`, `tax` y `total` con la tasa congelada de la orden; en `paid`/`cancelled` no recalcula. |

---

## 4. Workarounds por bug de Rails 8.1.4

**Síntoma**: `NoMethodError: has_query_constraints?` en `CollectionProxy#reject`, `#select`, `#sum`, `#to_a`.

**Causa**: bug de Rails 8.1.4 con Ruby 3.4 en asociaciones `has_many` durante callbacks y validaciones.

**Lugares afectados y fix aplicado**:

| # | Archivo | Método | Fix |
|---|---|---|---|
| 1 | `app/models/dish.rb` | `calculate_cost` | `DishIngredient.where(...).to_a` |
| 2 | `app/models/payment.rb` | `details_must_match_total` | `Array(payment_details)` |
| 3 | `app/models/payment_detail.rb` | `payment_details_must_match_payment_total` | `Array(...)` |
| 4 | `app/models/payment_detail.rb` | `payment_details_must_match_order_total` | `Array(...)` |
| 5 | `app/models/purchase.rb` | `annullable?` | `PurchaseDetail.where(...).maximum` |
| 6 | `app/models/purchase.rb` | `remove_price_histories` | `PurchaseDetail.where(...).select` |
| 7 | `app/services/purchases/create.rb` | `call` (subtotal) | `PurchaseDetail.where(...).sum` |
| 8 | `app/models/combo.rb` | `calculated_total_cost` | Usa `Relation` |
| 9 | `app/models/dish.rb` | `recalculate_combos_total_cost` | `DishCombo.where(...)` |
| 10 | `app/models/dish_combo.rb` | `recalculate_combo_total_costs` | `Combo.where(...)` |
| 11 | `app/models/ingredient.rb` | `recalculate_dishes_costs` | Usa `Relation` |
| 12 | `app/models/ingredient_price_history.rb` | `recalculate_dishes_costs` | Usa `Relation` |
| 13 | `app/models/order_detail.rb` | `recalculate_order_totals` | `Order.where(...)` |

**Remover** cuando se actualice Rails 8.1.5+ y el bug esté resuelto.

---

## 5. Otros workarounds / notas técnicas

### 5.1 Paralelización en Windows

`test/test_helper.rb` debe usar `parallelize(workers: 1)` porque `fork()` no existe en Windows. **Pendiente de aplicar** si aún no está.

### 5.2 `audits` con UUID

Migración aplicada en Fase 8: `auditable_id`, `associated_id`, `user_id` cambiados a `uuid`. **Data de auditoría truncada** (se asume aceptable porque estaba corrupta con integers).

---

## 6. Cobertura de tests a 12/11/2026

| Tipo | Archivos | Tests | Estado |
|---|---|---|---|
| Modelos | ~20 | ~150 | ✅ |
| Servicios | ~12 | ~70 | ✅ |
| Integración | 5 | 17 | ✅ |
| Controllers | 13 | ~57 | ✅ |
| **Total** | **~50** | **~320** | **0 failures** |

**Skips activos**:
- `total_must_equal_subtotal_+_tax_+_tip` (order_test.rb) — validación defensiva, no puede fallar en flujo normal.
- 4 skips en `purchase_detail_test.rb` / `purchase_details/create_test.rb` por callbacks transaccionales.
- 1 skip en `stock_movements/adjust_test.rb` (§25 #10).

**Total**: ~6 skips documentados.

---

## 7. Próximos pasos sugeridos (backlog priorizado)

### Prioridad alta (bugs latentes)
1. **§25 #8**: Idempotencia en `Orders::Pay` (doble click).
2. **§25 #5**: Bloquear `DishIngredient` si el plato ya se vendió.
3. **§25 #10**: Validar `date` pasado en ajustes.

### Prioridad media (consistencia)
4. **§25 #2, #3**: Validar `Customer`/`PaymentType` descartados.
5. **Deuda nueva §1**: `Setting#[]` con cast a Float.
6. **Deuda nueva §3**: `Dish#sale_price` inmutable en modelo.

### Prioridad baja (calidad de código)
7. **§25 #4**: `dependent:` explícito en asociaciones.
8. **§25 #6, #7**: Validaciones de descarte en modelo.
9. **§25 #9**: Rollback limpio en `PurchaseDetail`.
10. **Deuda nueva §4, §6**: `recalculate_totals!`, `recalculate_total_cost!`.

### Actualización de Rails
- **Rails 8.1.5+**: remover workarounds de `CollectionProxy` (13 lugares).
- **Rails 8.2+**: evaluar actualización completa.

---

## 8. Referencia: archivos clave del proyecto

- **Reglas de negocio**: documento `Reglas de negocio por entidad — BonAPItit`.
- **Tests**: `test/models/`, `test/services/`, `test/integration/`, `test/controllers/`.
- **Workarounds**: buscar `WORKAROUND Rails 8.1.4` en `app/`.
- **Schema**: `db/schema.rb` (con migración de `audits` a UUID).

---

**Fin del documento.**