class Payment < ApplicationRecord
  belongs_to :order, inverse_of: :payments
  belongs_to :created_by, class_name: "User", optional: true, inverse_of: :payments

  has_many :payment_details, inverse_of: :payment

  accepts_nested_attributes_for :payment_details, allow_destroy: true

  validates :total, presence: true
  validates :date, presence: true
  validate :details_must_match_total
  validate :total_must_complete_order
  validate :details_must_not_be_empty
  validate :payment_types_must_be_unique

  private

  def details_must_match_total
    return if total.nil?

    # FIX Rails 8.1.4: CollectionProxy#reject puede fallar (has_query_constraints?).
    details_total = Array(payment_details)
                      .reject(&:marked_for_destruction?)
                      .sum { |detail| detail.amount.to_d }
    return if details_total == total.to_d

    errors.add(:total, "debe ser igual a la suma de los detalles de pago")
  end

  def total_must_complete_order
    return if order.nil? || order.new_record? || total.nil?

    other_payments_total = order.payments.where.not(id: id).sum(:total).to_d
    return if other_payments_total + total.to_d == order.total.to_d

    errors.add(:total, "debe completar el total de la orden")
  end

  def details_must_not_be_empty
    return if payment_details.reject(&:marked_for_destruction?).any?

    errors.add(:base, "Debe indicar al menos un método de pago")
  end

  def payment_types_must_be_unique
    type_ids = payment_details
                 .reject(&:marked_for_destruction?)
                 .map(&:payment_type_id)
                 .compact

    return if type_ids.size == type_ids.uniq.size

    errors.add(:base, "No se permite repetir el mismo método de pago")
  end
end