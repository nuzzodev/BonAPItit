# app/controllers/concerns/pdf_renderable.rb
# Opciones compartidas para renderizar vistas como PDF con wicked_pdf.
module PdfRenderable
  extend ActiveSupport::Concern

  private

  # Renderiza `template` como PDF con una configuración común (A4, márgenes
  # y pie de página con numeración).
  def render_pdf_report(template, filename)
    render pdf: filename,
           template: template,
           formats: [ :html ],
           layout: "pdf",
           page_size: "A4",
           encoding: "UTF-8",
           print_media_type: true,
           margin: { top: 14, bottom: 16, left: 12, right: 12 },
           footer: {
             center: "Página [page] de [topage]",
             font_size: 8,
             spacing: 4
           }
  end

  # Ticket térmico de 80 mm de ancho, separado del PDF A4.
  def render_ticket_pdf(template, filename)
    render pdf: filename,
           template: template,
           formats: [ :html ],
           layout: "pdf",
           page_width: "80mm",
           page_height: "297mm",
           encoding: "UTF-8",
           print_media_type: true,
           disable_smart_shrinking: true,
           margin: { top: 4, bottom: 4, left: 4, right: 4 }
  end
end
