module KdsHelper
  def url_for_kds_action(detail, next_status)
    case next_status
    when "in_preparation"
      start_preparation_order_order_detail_path(detail.order, detail)
    when "ready"
      ready_order_order_detail_path(detail.order, detail)
    else
      "#"
    end
  end
end