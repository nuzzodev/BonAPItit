# app/services/wastes/reject.rb
class Wastes::Reject < ApplicationService
  class InvalidStatusError < StandardError; end

  def initialize(waste:, approved_by:)
    @waste = waste
    @approved_by = approved_by
  end

  def call
    ActiveRecord::Base.transaction do
      waste = Waste.lock.find(@waste.id)
      ensure_pending!(waste)

      waste.update!(status: "rejected", approved_by: @approved_by)

      waste
    end
  end

  private

  def ensure_pending!(waste)
    return if waste.status == "pending"

    raise InvalidStatusError, "la merma no está pendiente de aprobación"
  end
end