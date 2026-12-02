# app/models/payment_detail.rb
class PaymentDetail < ApplicationRecord
  belongs_to :payment, inverse_of: :payment_details
  belongs_to :payment_type, inverse_of: :payment_details

  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :reference,
            uniqueness: { scope: [ :payment_id, :payment_type_id ] },
            allow_blank: true
  validates :payment_type_id, presence: true
  validate :payment_details_must_match_payment_total
  validate :payment_details_must_match_order_total
  validate :payment_type_must_be_unique_per_payment
  validate :payment_type_must_be_kept

  before_update :prevent_changes
  before_destroy :prevent_destroy

  private

  def payment_details_must_match_payment_total
    return if payment.nil? || payment.total.nil?

    # FIX Rails 8.1.4: CollectionProxy#reject puede fallar (has_query_constraints?).
    details_total = Array(payment.payment_details)
                      .reject(&:marked_for_destruction?)
                      .sum { |detail| detail.amount.to_d }
    return if details_total == payment.total.to_d

    errors.add(:base, "la suma de los detalles de pago debe ser igual al total del pago")
  end

  def payment_details_must_match_order_total
    return if payment.nil? || payment.order.nil? || payment.order.new_record?

    order = payment.order
    other_details_total = PaymentDetail.joins(:payment)
                                       .where(payments: { order_id: order.id })
                                       .where.not(payment_id: payment.id)
                                       .sum(:amount).to_d
    # FIX Rails 8.1.4: idem.
    details_total = Array(payment.payment_details)
                      .reject(&:marked_for_destruction?)
                      .sum { |detail| detail.amount.to_d }

    return if other_details_total + details_total == order.total.to_d

    errors.add(:base, "la suma de los detalles de pago debe ser igual al total de la orden")
  end

  def payment_type_must_be_unique_per_payment
    return if payment.nil? || payment_type_id.nil?

    duplicates = payment.payment_details
                        .reject(&:marked_for_destruction?)
                        .select { |pd| pd.payment_type_id == payment_type_id && pd != self }

    return if duplicates.empty?

    errors.add(:payment_type_id, "ya está registrado en este pago")
  end

  def payment_type_must_be_kept
    return if payment_type.nil?
    return if payment_type.kept?

    errors.add(:payment_type, "no puede estar descartado")
  end

  # El desglose forma parte del comprobante: no se edita ni se elimina.
  def prevent_changes
    errors.add(:base, "un detalle de pago registrado no puede modificarse")
    throw :abort
  end

  def prevent_destroy
    errors.add(:base, "un detalle de pago registrado no puede eliminarse")
    throw :abort
  end
end