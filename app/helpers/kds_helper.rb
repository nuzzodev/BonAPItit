module KdsHelper
  # El KDS navega eventos AASM, no estados sueltos.
  def url_for_kds_action(detail, event)
    case event.to_sym
    when :start_preparation
      start_preparation_order_order_detail_path(detail.order, detail)
    when :mark_ready
      ready_order_order_detail_path(detail.order, detail)
    else
      "#"
    end
  end
end
