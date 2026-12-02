# app/services/purchases/create.rb
class Purchases::Create < ApplicationService
  def initialize(supplier:, date:, details:, invoice_number: nil, payment_type: nil, tax: 0, notes: nil, created_by: nil)
    @supplier = supplier
    @date = date
    @details = details
    @invoice_number = invoice_number
    @payment_type = payment_type
    @tax = tax
    @notes = notes
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      purchase = Purchase.create!(
        supplier: @supplier,
        date: @date,
        invoice_number: @invoice_number,
        payment_type: @payment_type,
        notes: @notes
      )

      @details.each do |detail|
        attributes = detail.to_h.symbolize_keys
        PurchaseDetails::Create.call(
          purchase: purchase,
          created_by: @created_by,
          internal: true,
          **attributes.slice(:ingredient, :dish, :measure, :quantity, :unit_cost_purchase,
                             :batch, :expiration_date, :line_subtotal)
        )
      end

      # FIX Rails 8.1.4: CollectionProxy#sum puede fallar. Usar Relation.
      subtotal = PurchaseDetail.where(purchase_id: purchase.id).sum(:line_subtotal)
      tax = @tax.to_d
      purchase.update!(subtotal: subtotal, tax: tax, total: subtotal + tax)

      purchase
    end
  end
end