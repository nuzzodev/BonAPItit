# app/helpers/dashboard_helper.rb
module DashboardHelper
  STATUS_LABELS = {
    "open"           => "Abierta",
    "in_preparation" => "En preparación",
    "ready"          => "Lista",
    "served"         => "Servida",
    "paid"           => "Pagada",
    "cancelled"      => "Cancelada"
  }.freeze

  STATUS_COLORS = {
    "open"           => "#6B7A5E",
    "in_preparation" => "#C88A3B",
    "ready"          => "#8A9BA8",
    "served"         => "#5B8266",
    "paid"           => "#4F5B44",
    "cancelled"      => "#B85446"
  }.freeze

  def dashboard_status_label(status)
    STATUS_LABELS[status.to_s] || status.to_s.humanize
  end

  def dashboard_status_color(status)
    STATUS_COLORS[status.to_s] || "#6E7068"
  end

  def kpi_trend(variation)
    return "" if variation.nil?
    if variation.positive?
      content_tag(:span, class: "text-success small") do
        safe_join([content_tag(:i, "", class: "bi bi-arrow-up-short"), "#{variation}% vs ayer"])
      end
    elsif variation.negative?
      content_tag(:span, class: "text-danger small") do
        safe_join([content_tag(:i, "", class: "bi bi-arrow-down-short"), "#{variation.abs}% vs ayer"])
      end
    else
      content_tag(:span, "Sin variación", class: "text-muted small")
    end
  end
end