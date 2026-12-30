# BonAPItit

**Sistema de gestión para restaurantes**: compras, inventario, comandas, KDS en vivo, cobros no fiscales, reportes y control de acceso por roles.

> **Estado: piloto en validación.**
> El proyecto se prepara para desplegarse en **3 restaurantes** en modalidad gratuita, con el objetivo de recoger feedback real antes de decidir si evoluciona a producto comercial. Por eso hoy es **una instalación por restaurante**, con **moneda única (USD)** y sin multi-tenant. Esa decisión es deliberada, no una omisión.

---

## Ficha rápida

| Campo | Valor |
|---|---|
| **Tipo** | Aplicación web monolítica (Rails + Hotwire) |
| **Alcance** | Un restaurante por instalación |
| **Moneda** | USD (formato `$ 1.234,56`) |
| **Pagos** | No fiscales: efectivo, punto, transferencia, etc. |
| **Usuarios** | Administrador, Gerente, Cajero, Cocinero, Mesonero |
| **Reportes** | Cierre de caja, ventas mensuales, mejores empleados, factura/ticket PDF |
| **Estado** | Funcional y testeado; en preparación para piloto |
| **Licencia** | GNU GPL v3.0 |

---

## Índice

- [Qué resuelve](#qué-resuelve)
- [Funcionalidades](#funcionalidades)
- [Roles y permisos](#roles-y-permisos)
- [Stack](#stack)
- [Arquitectura](#arquitectura)
- [Reglas de negocio clave](#reglas-de-negocio-clave)
- [Puesta en marcha](#puesta-en-marcha)
- [Usuarios de demostración](#usuarios-de-demostración)
- [Modo demo público](#modo-demo-público)
- [Tests y calidad](#tests-y-calidad)
- [Despliegue](#despliegue)
- [Limitaciones conocidas](#limitaciones-conocidas)
- [Roadmap](#roadmap)
- [Decisiones de diseño](#decisiones-de-diseño)
- [Para revisores técnicos](#para-revisores-técnicos)
- [Documentación](#documentación)

---

## Qué resuelve

Un restaurante pequeño o mediano suele operar con cuadernos, hojas de cálculo y memoria del encargado. BonAPItit centraliza el ciclo completo:

1. **Compra** de ingredientes y productos de reventa a proveedores.
2. **Inventario** con kardex, ajustes, mermas y control de stock.
3. **Comandas** desde el salón, con preparación en cocina y KDS en vivo.
4. **Cobro** no fiscal con desglose por método de pago y propina.
5. **Reportes** de caja y ventas para cerrar el día.
6. **Usuarios y roles** para separar responsabilidades.

El objetivo del piloto es validar si este flujo se adapta a la operación real de un restaurante, no demostrar escala masiva.

---

## Funcionalidades

### Catálogo y costos
- **Ingredientes** con medida base, stock, costo actual e historial de precios.
- **Platos** de dos tipos:
  - `recipe`: costo calculado desde sus ingredientes (con merma/rendimiento).
  - `resale`: producto que se compra y se revende sin receta.
- **Combos** compuestos por platos, con costo y precio recalculados.
- **Historial de precios de venta** con motivo y usuario que lo cambió.
- **Proveedores** y **clientes** con búsqueda, edición y borrado lógico.

### Compras e inventario
- Registro de compras por proveedor con detalle, impuesto, método de pago y número de factura.
- Anulación de compras con reverso de stock y movimiento de kardex (solo dentro del día siguiente).
- **Kardex** de movimientos (`StockMovement`) por ingrediente y por plato de reventa.
- **Ajustes de stock** manuales con motivo.
- **Mermas** con flujo de aprobación/rechazo y responsable.
- Lotes y fechas de vencimiento capturados en el detalle de compra.

### Salón y cocina
- Órdenes con cliente, mesonero, notas, propina e impuesto.
- Detalle por plato o combo, con precio unitario y subtotal.
- **KDS (Kitchen Display System)** en vivo por ActionCable.
- Flujo de preparación con consumo de stock al iniciar, no al crear la orden.
- Cancelación controlada según estado.

### Cobro
- Pago no fiscal con uno o varios métodos en el mismo comprobante.
- Referencia por método (punto de venta, transferencia, etc.).
- Validación estricta: solo se cobra una orden servida, por el total exacto y una sola vez.
- Factura y ticket en PDF.

### Administración
- Dashboard con indicadores operativos.
- Reportes de cierre de caja, ventas mensuales y ranking de empleados.
- Gestión de usuarios, roles, configuración y tema visual.
- **10 temas** con modo claro/oscuro y sidebar responsive.
- Auditoría de cambios con Audited.

---

## Roles y permisos

La autorización se implementa con CanCanCan y se resuelve por nombre de rol.

| Rol | Puede |
|---|---|
| **Administrador** | Todo el sistema, incluida la gestión de usuarios (crear, editar, roles, descartar/restaurar) y configuración |
| **Gerente** | Catálogo, compras, inventario, mermas, órdenes, pagos, reportes y ajustes; usuarios solo en modo lectura |
| **Cajero** | Crear y cobrar órdenes, clientes, reportar mermas, cierre de caja |
| **Cocinero** | KDS, preparar y marcar listos los detalles, reportar mermas |
| **Mesonero** | Crear y atender **solo sus propias** órdenes, clientes |

> El registro público está deshabilitado: las cuentas solo las crea un Administrador. Un Gerente puede consultar el listado de usuarios, pero no crear, editar, asignar roles ni descartar/restaurar cuentas. El sistema impide quitar el rol de Administrador al último administrador activo, tanto al descartarlo como al editarlo. El restablecimiento de contraseña por correo está cubierto por tests; en producción requiere configurar SMTP.

---

## Stack

| Capa | Tecnología |
|---|---|
| Lenguaje | Ruby 3.4.8 |
| Framework | Rails 8.1.4 |
| Base de datos | PostgreSQL (UUID, check constraints, índices parciales) |
| Frontend | ERB + Hotwire (Turbo + Stimulus) |
| CSS | Bootstrap 5.3 + SCSS + `cssbundling-rails` |
| Autenticación | Devise |
| Autorización | CanCanCan |
| Estados | AASM |
| Borrado lógico | Discard |
| Auditoría | Audited |
| Paginación | Pagy |
| Gráficas | Chartkick + Groupdate |
| PDF | WickedPDF + `wkhtmltopdf` |
| Infra Rails 8 | Solid Cache, Solid Queue, Solid Cable |
| Tests | Minitest |

---

## Arquitectura

```
app/
├── controllers/        # HTTP delgado; delega casos de uso
├── models/             # dominio, validaciones, AASM, callbacks de costo
├── services/           # casos de uso transaccionales
│   ├── orders/         # create, pay, cancel
│   ├── order_details/  # batch, start_preparation, ready, serve, cancel
│   ├── purchases/      # create, annul
│   ├── wastes/         # create, approve, reject
│   ├── reports/        # cash_closing, monthly_sales, top_employees
│   └── ...
├── views/              # ERB + parciales reutilizables
├── javascript/         # controladores Stimulus
├── assets/stylesheets/ # capas SCSS + temas
└── helpers/            # formato, navegación, temas

config/                 # rutas, entornos, i18n, deploy
db/                     # schema, migraciones, seeds por fase
docs/                   # reglas de negocio, deuda técnica, reportes PDF
test/                   # modelos, servicios, controladores, integración
```

### Patrones usados

- **Service objects** para casos de uso con efectos secundarios (`Orders::Pay`, `OrderDetails::StartPreparation`, `Purchases::Create`).
- **Máquinas de estado AASM** para órdenes y detalles: las transiciones no se hacen con `update(status:)`.
- **Transacciones + locks pesimistas** (`SELECT ... FOR UPDATE`) en pago y consumo de stock.
- **Ledger inmutable por convención**: `StockMovement`, `IngredientPriceHistory`, `SalePriceHistory`.
- **Restricciones en base de datos**: UUID, `CHECK`, índices únicos parciales y XOR plato/combo.
- **Borrado lógico** con Discard y restauración desde la UI.

### Modelo de datos (simplificado)

```mermaid
erDiagram
    ROLE ||--o{ USER : asigna
    USER ||--o{ ORDER : atiende
    CUSTOMER ||--o{ ORDER : solicita
    ORDER ||--|{ ORDER_DETAIL : contiene
    ORDER ||--o| PAYMENT : cobra
    PAYMENT ||--|{ PAYMENT_DETAIL : desglosa
    PAYMENT_TYPE ||--o{ PAYMENT_DETAIL : clasifica
    DISH ||--o{ ORDER_DETAIL : incluye
    COMBO ||--o{ ORDER_DETAIL : incluye
    DISH ||--o{ DISH_INGREDIENT : receta
    INGREDIENT ||--o{ DISH_INGREDIENT : compone
    COMBO ||--o{ DISH_COMBO : agrupa
    DISH ||--o{ DISH_COMBO : integra
    SUPPLIER ||--o{ PURCHASE : provee
    PURCHASE ||--|{ PURCHASE_DETAIL : incluye
    INGREDIENT ||--o{ PURCHASE_DETAIL : compra
    INGREDIENT ||--o{ STOCK_MOVEMENT : mueve
    DISH ||--o{ STOCK_MOVEMENT : mueve
    USER ||--o{ WASTE : reporta
    INGREDIENT ||--o{ WASTE : afecta
    DISH ||--o{ WASTE : afecta
    INGREDIENT ||--o{ INGREDIENT_PRICE_HISTORY : historial
    DISH ||--o{ SALE_PRICE_HISTORY : historial
    COMBO ||--o{ SALE_PRICE_HISTORY : historial
```

---

## Reglas de negocio clave

### Ciclo de una orden

```
open → in_preparation → ready → served → paid
  └────────────── cancel ──────────────┘
```

- Solo se cancela una orden **sin producción iniciada**.
- Una orden no se cobra hasta estar `served` y con todos sus detalles servidos o cancelados.
- El pago es un **comprobante inmutable**: no se edita ni se elimina.
- Solo existe **un pago por orden**, y debe igualar el total exacto.

### Ciclo de un detalle

```
pending → in_preparation → ready → served
   └──────── cancel ────────┘
```

- El stock se consume al pasar a `in_preparation`, dentro de una transacción con lock.
- Si no hay stock suficiente, la transición falla y no se descuenta nada.
- Los platos de reventa descuentan su propio stock; los de receta descuentan ingredientes.

### Compras

- Crear una compra suma stock y registra el precio del ingrediente.
- Anular una compra revierte stock y deja rastro del reverso.
- El número de factura es opcional. Hoy el formulario lo exige por error; ver [Limitaciones conocidas](#limitaciones-conocidas).

---

## Puesta en marcha

### Requisitos

- **Ruby 3.4.8**
- **PostgreSQL 14+** (probado con PostgreSQL 18)
- **Node.js 20+** y **Yarn 1.x**
- **wkhtmltopdf** (solo para PDF; ver [`docs/reportes_pdf.md`](docs/reportes_pdf.md))
- En Windows: Git Bash o WSL para `bin/dev` (los scripts `bin/rails` funcionan en PowerShell).

### Instalación

```bash
git clone <repo>
cd BonAPItit

bundle install
yarn install

cp .env.example .env
# Edita DB_HOST, DB_PORT, DB_USERNAME y DB_PASSWORD
```

### Base de datos

```bash
bin/rails db:prepare
bin/rails db:seed
```

El seeder tiene tres modos:

| Modo | Contenido |
|---|---|
| `minimal` | Roles, medidas, tipos de pago, settings y usuarios |
| `demo` | `minimal` + catálogo (ingredientes, platos, combos, proveedores, clientes) |
| `full` | `demo` + datos transaccionales (compras, órdenes, pagos, mermas) |

```bash
SEED_MODE=minimal bin/rails db:seed
SEED_MODE=demo    bin/rails db:seed
SEED_MODE=full    bin/rails db:seed

# Borrar y volver a sembrar
SEED_MODE=full SEED_RESET=1 bin/rails db:seed
```

> El valor por defecto en `db/seeds.rb` es `full`. Si solo quieres lo mínimo para operar, usa `SEED_MODE=minimal`. Para partir de cero, combínalo con `SEED_RESET=1`.

### Arrancar

```bash
bin/dev
```

Abre `http://localhost:3000`.

Si `bin/dev` no está disponible en tu entorno, ejecuta en dos terminales:

```bash
bin/rails server
yarn build:css --watch
```

### Variables de entorno

| Variable | Uso | Default |
|---|---|---|
| `DB_HOST` | Host de PostgreSQL | `localhost` |
| `DB_PORT` | Puerto de PostgreSQL | `5432` |
| `DB_USERNAME` | Usuario de PostgreSQL | `postgres` |
| `DB_PASSWORD` | Contraseña | — |
| `DB_NAME` | Base de producción | `BonDB_production` |
| `RAILS_MAX_THREADS` | Pool de conexiones | `5` |
| `TZ` | Zona horaria del negocio | `America/Caracas` |
| `WKHTMLTOPDF_EXE` | Ruta al binario de PDF | `wkhtmltopdf` en PATH |
| `DEMO_MODE` | Activa el modo demo público (`true` / `false`) | `false` |

---

## Usuarios de demostración

El seeder crea estos usuarios con contraseña `password123`:

| Email | Rol |
|---|---|
| `admin@bonapitit.local` | Administrador |
| `gerente@bonapitit.local` | Gerente |
| `cajero@bonapitit.local` | Cajero |
| `cocinero@bonapitit.local` | Cocinero |
| `mesonero@bonapitit.local` | Mesonero |

> **Cámbialas antes de cualquier despliegue.** Son credenciales de desarrollo.

---

## Modo demo público

Activa `DEMO_MODE=true` en tu `.env` (o en las variables de entorno del servidor) para convertir la instancia en una demo visitable sin exponer datos reales:

- **Siembra no destructiva**: `Demo::Seed` crea las cuentas, catálogos, ingredientes, platillos y clientes con prefijo/nombres `demo` y correos `@bonapitit.local`, sin borrar ni sobrescribir los datos existentes. Los catálogos base que falten (roles, medidas, tipos de pago, configuración) también se crean si no existen.
- **Credenciales visibles y acceso en un clic**: la pantalla de inicio de sesión muestra la tabla de credenciales y botones «Entrar como …» para cada rol.
- **Autolimpieza cada 3 días**: un job recurrente de Solid Queue (`Demo::CleanupJob`, configurado en `config/recurring.yml`) y la verificación perezosa `Demo::Maintenance.ensure_ready!` restauran la demo: eliminan todo lo que hayan creado los visitantes (incluidas imágenes de Active Storage y auditorías) y vuelven a sembrar los datos de ejemplo. En el arranque del contenedor (`bin/docker-entrypoint`), si `DEMO_MODE` está activo, se ejecuta `demo:seed`.
- **Restricciones de configuración**: en modo demo no se puede cambiar el **nombre del restaurante** ni la **tasa de impuesto** (los campos aparecen bloqueados y el servidor rechaza cualquier intento). El tema visual sí se puede cambiar.
- **Usuarios de solo lectura**: en modo demo no se pueden **crear, editar, descartar ni restaurar usuarios**; la interfaz oculta esas acciones y el servidor bloquea las peticiones con un aviso.
- **Datos para lucir funcionalidades**:
  - Compra `DEMO-COMPRA-ANULABLE` cargada hoy y con stock sin consumos posteriores, lista para demostrar la **anulación de facturas**; y una compra base antigua (más de 1 día) que no se puede anular.
  - Una orden abierta, una servida y una pagada para recorrer el flujo de salón/caja.
  - Platillo `Plato retirado demo` descartado, para demostrar la **restauración** de platos desde la papelera; y un combo de ejemplo.
  - Un banner identifica el modo demo dentro de la aplicación.

Credenciales de demo pública (contraseña `password123`):

| Email | Rol |
|---|---|
| `demo-admin@bonapitit.local` | Administrador |
| `demo-gerente@bonapitit.local` | Gerente |
| `demo-cajero@bonapitit.local` | Cajero |
| `demo-cocinero@bonapitit.local` | Cocinero |
| `demo-mesonero@bonapitit.local` | Mesonero |

> ⚠️ La limpieza de cada 3 días borra **todos** los datos de negocio (órdenes, compras, platos, clientes, usuarios, etc.) para dejar la demo como nueva. Activa `DEMO_MODE` solo en una base de datos dedicada a demostración, nunca en una instancia con datos reales que debas conservar. La primera activación sí es no destructiva: solo agrega los datos demo que falten.

Tareas manuales (requieren `DEMO_MODE=true`):

```bash
bin/rails demo:seed      # siembra/actualiza la demo sin borrar datos existentes
bin/rails demo:cleanup   # limpia y vuelve a sembrar la demo
bin/rails demo:reset     # alias de demo:cleanup
```

> En producción, `dotenv-rails` no carga `.env`: define `DEMO_MODE=true` como variable de entorno real del contenedor/servidor. Si el proceso de Solid Queue no está corriendo, la verificación perezosa en cada petición sigue aplicando la limpieza de 3 días.

---

## Tests y calidad

```bash
bin/rails test          # suite completa
bin/rubocop             # estilo
bin/brakeman            # análisis de seguridad
bin/bundler-audit       # vulnerabilidades de gems
bin/ci                  # pipeline local
```

### Estado actual

| Métrica | Resultado |
|---|---|
| Tests | **562 runs, 1755 assertions** |
| Fallos / errores | **0 / 0** |
| Skips | 18 |
| Tiempo | ~25 s |
| Brakeman | Sin advertencias de seguridad |
| RuboCop | 200 ofensas, casi todas de layout autocorregibles |

> En Windows, si `cssbundling-rails` no detecta Yarn durante `test:prepare`, ejecuta `SKIP_CSS_BUILD=1 bin/rails test`.

La suite cubre modelos, servicios, controladores e integración. **No hay tests de sistema ni de JavaScript**, que es justamente donde vive parte del riesgo de la UI.

---

## Despliegue

Hay un `Dockerfile` y un `config/deploy.yml` (Kamal) como punto de partida, pero **no están verificados para producción**. Antes de desplegar hay que resolver:

1. **Base de datos**: el `Dockerfile` instala `sqlite3`, pero la app usa `pg`. Faltan `libpq-dev` (build) y `libpq5` (runtime).
2. **PDF**: falta `wkhtmltopdf` en la imagen; sin él, los reportes PDF fallan.
3. **CI**: el workflow de GitHub Actions apunta a `master` (la rama es `main`), no levanta PostgreSQL y el job de system tests no tiene navegador configurado.
4. **Kamal**: `config/deploy.yml` tiene host e imagen placeholder; hay que definir servidor, registry, secretos y volumen para `storage/`.
5. **SSL**: `force_ssl` y `assume_ssl` están comentados en `production.rb`.
6. **Almacenamiento**: Active Storage usa disco local; en un contenedor necesita volumen persistente o un servicio externo (S3).

Mientras eso no esté cerrado, el proyecto es apto para **demo local o servidor de pruebas**, no para un restaurante en operación.

---

## Limitaciones conocidas

Estas limitaciones son parte del estado real del proyecto. Se documentan para que el piloto se evalúe con expectativas claras.

| # | Limitación | Impacto | Plan |
|---|---|---|---|
| 1 | **Sin multi-tenant** | Una instalación por restaurante; no se comparte servidor entre clientes | Evaluar tras el piloto |
| 2 | **Sin multi-moneda** | Solo USD; no hay tasa de cambio ni precios en BS | Evaluar tras el piloto |
| 3 | **Caja sin arqueo** | No hay apertura de turno, fondo inicial, conteo ni diferencia | Prioridad alta |
| 4 | **Un pago por orden** | No hay pagos parciales, reembolsos ni devoluciones | Prioridad alta |
| 5 | **Sin snapshot de COGS** | El margen histórico se recalcula con el costo actual del ingrediente | Prioridad media |
| 6 | **Reportes en Ruby** | Cargan el mes en memoria; no escala a volúmenes altos | Prioridad media |
| 7 | **Atribución de ventas** | El ranking usa el mesonero (`Order#user`), no el cajero (`Payment#created_by`) | Prioridad media |
| 8 | **Sin facturación fiscal** | Los pagos son comprobantes internos, no documentos fiscales | Fuera de alcance |
| 9 | **i18n incompleto** | La UI está en español; el locale `:en` existe pero no está traducido | Prioridad baja |
| 10 | **Sin tests de sistema/JS** | Los flujos Stimulus no tienen cobertura automatizada | Prioridad media |
| 11 | **Lint no verde** | 200 ofensas de layout; el job de CI fallaría | Prioridad baja |
| 12 | **Vistas monolíticas** | `orders/show`, `dishes/show`, `landing/index` superan 13–19 KB | Prioridad baja |
| 13 | **Auditoría de XSS incompleta** | Los builders conocidos ya escapan nombres e imágenes; falta revisar todos los `innerHTML` | Prioridad media |
| 14 | **Documentación desactualizada** | `docs/tech_debt.md` y `docs/reglas_negocio.md` marcan como pendiente cosas ya resueltas | En revisión |

### Riesgos técnicos puntuales

- `Dish#sale_price` puede modificarse fuera de `SalePriceHistories::Create`.
- La cobertura de JavaScript sigue siendo manual: no hay tests de sistema ni de Stimulus.
- La inmutabilidad del ledger se puede saltar con `ImmutableLedger.allow_changes`; el bypass está reservado para la anulación de compras y no debe usarse desde controladores.

---

## Roadmap

### Ahora (piloto)
- [x] Corregir rescues de `OrdersController#create` y `PurchasesController#create`.
- [x] Quitar el bloqueo por número de factura en el formulario de compras.
- [x] Hacer inmutables los modelos de ledger.
- [x] Escapar HTML en los builders de JS.
- [ ] Arreglar CI, `Dockerfile` y despliegue de pruebas.
- [ ] Desplegar en los 3 restaurantes y recoger feedback.

### Siguiente (producto)
- [ ] Caja con apertura, arqueo y diferencia por turno.
- [ ] Pagos parciales y reembolsos.
- [ ] Snapshot de COGS en `order_details`.
- [ ] Reportes en SQL + exportación CSV.
- [ ] Reporte de inventario valorizado, mermas y rentabilidad por plato.
- [ ] Atribución de ventas por cajero y por mesonero.
- [ ] Tests de sistema para los flujos críticos.

### Exploratorio (solo si el mercado lo pide)
- [ ] Multi-tenant con `Restaurant`/`Account`, índices compuestos y cable por tenant.
- [ ] Multi-moneda con tasa de cambio y montos base.
- [ ] API para integraciones (delivery, impresoras, facturación).
- [ ] Roles y permisos configurables por restaurante.

---

## Decisiones de diseño

**¿Por qué no multi-tenant todavía?**
Porque el objetivo inmediato es validar el producto, no operar un SaaS. Añadir aislamiento por cliente antes de saber si el flujo sirve sería optimizar prematuramente. Si el piloto funciona, el refactor se hace con datos reales.

**¿Por qué una sola moneda?**
El piloto opera en USD. Introducir tasas de cambio y montos base sin un caso de uso validado agrega complejidad y superficie de error. La deuda está identificada y acotada.

**¿Por qué service objects y no callbacks?**
Los flujos con efectos secundarios (stock, pagos, reversos) necesitan transacciones explícitas y locks. Los callbacks son útiles para cálculo de costos, pero no para orquestar operaciones críticas.

**¿Por qué AASM?**
Porque el estado de una orden es una regla de negocio, no un campo libre. AASM hace explícitas las transiciones válidas y evita estados imposibles.

**¿Por qué restricciones en base de datos?**
Porque las validaciones de Rails se pueden saltar desde consola, jobs o imports. Los `CHECK`, UUID e índices parciales son la última línea de defensa.

---

## Para revisores técnicos

Si estás evaluando el proyecto como portafolio, estos archivos concentran las decisiones interesantes:

| Archivo | Qué demuestra |
|---|---|
| `app/services/orders/pay.rb` | Transacción, lock, idempotencia y validación de estado |
| `app/services/order_details/start_preparation.rb` | Consumo de stock con locks y reversión atómica |
| `app/services/purchases/create.rb` / `annul.rb` | Alta y reverso de documentos con efectos en inventario |
| `app/models/order.rb` / `order_detail.rb` | Máquinas de estado y reglas de transición |
| `db/schema.rb` | UUID, `CHECK`, índices únicos parciales, XOR plato/combo |
| `app/models/ability.rb` | Autorización por rol con alcance por recurso |
| `test/services/` | Cobertura de los flujos críticos |

**Lo que el proyecto demuestra:** criterio para separar dominio de infraestructura, uso consciente de transacciones y locks, restricciones reales en base de datos, y una UI cuidada sin sacrificar simplicidad.

**Lo que aún no demuestra:** operación a escala, aislamiento multi-cliente y un pipeline de despliegue endurecido. Todo eso está en el roadmap, no en el estado actual.

---

## Documentación

- [`docs/reglas_negocio.md`](docs/reglas_negocio.md) — reglas consolidadas del dominio.
- [`docs/tech_debt.md`](docs/tech_debt.md) — deuda técnica y backlog.
- [`docs/reportes_pdf.md`](docs/reportes_pdf.md) — alcance de reportes y dependencia de `wkhtmltopdf`.

> Los documentos de `docs/` están en revisión: algunas entradas ya fueron resueltas en el código.

---

## Licencia

Este proyecto se distribuye bajo la **GNU General Public License v3.0 (GPL-3.0)**. Consulta [`LICENSE`](LICENSE) para el texto completo.

Copyright (c) 2026 Nuzzodev.

En simple: si alguien distribuye una versión modificada de este proyecto, esa versión también tiene que publicarse bajo GPL-3.0 y con su código fuente disponible. El uso privado o interno no obliga a publicar cambios; para cubrir también el uso como servicio web haría falta la licencia AGPL-3.0.

---

### English summary

BonAPItit is a restaurant management system built with Rails 8, Hotwire and PostgreSQL. It covers purchasing, inventory, orders, a live kitchen display, non-fiscal payments, role-based access and PDF reports.

It is currently a **single-restaurant, single-currency (USD) pilot** preparing for deployment in three restaurants for feedback. Multi-tenancy and multi-currency are intentionally out of scope until the product is validated. The README documents known limitations and the roadmap openly.

Released under the GNU General Public License v3.0 (GPL-3.0).
