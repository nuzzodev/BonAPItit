# Reportes PDF con wicked_pdf

**Fecha:** 20/11/2026

La aplicación genera cuatro documentos a partir de las órdenes pagadas y sus
pagos. Todos se renderizan desde vistas HTML y se convierten a PDF con
`wicked_pdf` + `wkhtmltopdf`.

| Reporte | Ruta HTML | PDF | Permisos |
|---|---|---|---|
| Índice de reportes | `GET /reports` | — | Administrador, Gerente, Cajero |
| Cierre de caja | `GET /reports/cash_closing?date=YYYY-MM-DD` | `.pdf` | Administrador, Gerente, Cajero |
| Ventas mensuales | `GET /reports/monthly_sales?month=YYYY-MM` | `.pdf` | Administrador, Gerente |
| Mejores empleados | `GET /reports/top_employees?month=YYYY-MM` | `.pdf` | Administrador, Gerente |
| Factura de una orden | `GET /orders/:order_id/invoice` | `.pdf` | Quien pueda leer la orden (`can?(:read, order)`) |

La vista HTML sirve como vista previa e incluye un botón **Descargar PDF**.
Para obtener el PDF directamente, agrega `.pdf` a la ruta (por ejemplo,
`/reports/cash_closing.pdf?date=2026-11-20`).

## Dependencia externa: wkhtmltopdf

`wicked_pdf` no incluye el binario. Hay que instalarlo en cada entorno.

### Windows

```powershell
winget install --id wkhtmltopdf.wkhtmltox -e
```

La ruta habitual es `C:\Program Files\wkhtmltopdf\bin\wkhtmltopdf.exe`.

### Linux

```bash
sudo apt-get install --no-install-recommends wkhtmltopdf
```

Si la distribución no ofrece el paquete, descarga el binario estático o usa una
imagen base que ya lo incluya.

### Ruta explícita

Si el binario no está en una ruta conocida, define:

```bash
WKHTMLTOPDF_EXE=/ruta/a/wkhtmltopdf
```

`config/initializers/wicked_pdf.rb` busca, en orden:

1. `ENV["WKHTMLTOPDF_EXE"]`
2. `C:/Program Files/wkhtmltopdf/bin/wkhtmltopdf.exe`
3. `C:/Program Files (x86)/wkhtmltopdf/bin/wkhtmltopdf.exe`
4. `/usr/local/bin/wkhtmltopdf`
5. `/usr/bin/wkhtmltopdf`

Si ninguno existe, intenta resolverlo desde el `PATH`.

## Configuración

- Layout de los documentos: `app/views/layouts/pdf.html.erb` (CSS embebido,
  sin depender del pipeline de assets).
- Opciones comunes de PDF (A4, márgenes, pie de página): concern
  `app/controllers/concerns/pdf_renderable.rb`.
- Consultas y agregados: `app/services/reports/`.
- Permisos: `app/models/ability.rb`
  - Gerente: todos los reportes.
  - Cajero: solo cierre de caja.
  - Administrador: todo (`can :manage, :all`).

## Producción / Docker

El `Dockerfile` de producción necesita `wkhtmltopdf` y sus dependencias
(`libxrender1`, `libfontconfig1`, `libjpeg62-turbo`, fuentes, etc.) o una imagen
base que ya las incluya. Si el paquete no está disponible en la distribución,
copia el binario estático y apunta `WKHTMLTOPDF_EXE` a él.

Sin el binario, las rutas PDF responden con error; las vistas HTML y el resto
del sistema siguen funcionando.

## Alcance y limitaciones

- Los montos se muestran en bolívares (Bs.). El sistema todavía no maneja
  multimoneda ni tasa de cambio congelada por pago.
- La factura es un documento interno de control: **no** sustituye la factura
  fiscal exigida por el SENIAT (número de factura, número de control, RIF del
  emisor, etc.).
- Solo se incluyen órdenes en estado `paid` para los reportes de ventas.
- El ranking de empleados atribuye la venta al mesonero asignado a la orden
  (`Order#user`), no a quien la cobró.

## Tests

```bash
ruby bin/rails test test/services/reports test/controllers/reports_controller_test.rb test/controllers/invoices_controller_test.rb
```

Los tests de PDF se saltan automáticamente si `wkhtmltopdf` no está instalado.
