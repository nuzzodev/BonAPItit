# app/helpers/kds_helper.rb
module KdsHelper
  # El KDS navega eventos AASM, no estados sueltos. El `return_to=kds` hace
  # que, tras la acción, el cocinero vuelva a su tablero en lugar de saltar
  # a la vista de la orden.
  def url_for_kds_action(detail, event)
    case event.to_sym
    when :start_preparation
      start_preparation_order_order_detail_path(detail.order, detail, return_to: "kds")
    when :mark_ready
      ready_order_order_detail_path(detail.order, detail, return_to: "kds")
    else
      "#"
    end
  end
end
