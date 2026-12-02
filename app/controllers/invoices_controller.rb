# app/controllers/invoices_controller.rb
class InvoicesController < ApplicationController
  include PdfRenderable

  def show
    @order = Order.includes(
      order_details: %i[dish combo],
      payments: { payment_details: :payment_type }
    ).find(params[:order_id])

    authorize! :read, @order

    respond_to do |format|
      format.html { render :show, layout: "pdf" }
      format.pdf { render_pdf_report("invoices/show", "factura-orden-#{@order.id.to_s[0..7]}") }
    end
  end

  def ticket
    @order = Order.includes(
      order_details: %i[dish combo],
      payments: { payment_details: :payment_type }
    ).find(params[:order_id])

    authorize! :read, @order

    respond_to do |format|
      format.html { render :ticket, layout: "pdf" }
      format.pdf { render_ticket_pdf("invoices/ticket", "ticket-orden-#{@order.id.to_s[0..7]}") }
    end
  end
end
