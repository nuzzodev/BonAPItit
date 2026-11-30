# Configuración de wicked_pdf.
#
# wkhtmltopdf es un binario externo: no viene con la gema. En desarrollo
# (Windows) se instala con `winget install wkhtmltopdf.wkhtmltox`; en
# producción (Linux/Docker) con `apt-get install wkhtmltopdf` o una imagen
# que ya lo incluya.
#
# Se puede forzar una ruta concreta con la variable de entorno
# WKHTMLTOPDF_EXE (útil en servidores donde el binario no está en el PATH).
wicked_pdf_candidates = [
  ENV["WKHTMLTOPDF_EXE"],
  "C:/Program Files/wkhtmltopdf/bin/wkhtmltopdf.exe",
  "C:/Program Files (x86)/wkhtmltopdf/bin/wkhtmltopdf.exe",
  "/usr/local/bin/wkhtmltopdf",
  "/usr/bin/wkhtmltopdf"
].compact

wicked_pdf_exe = wicked_pdf_candidates.find { |path| File.executable?(path) }

WickedPdf.configure do |config|
  config.exe_path = wicked_pdf_exe if wicked_pdf_exe.present?

  # Necesario para que el binario pueda leer archivos locales (CSS, fuentes)
  # cuando se renderiza desde una cadena HTML.
  config.enable_local_file_access = true
end
