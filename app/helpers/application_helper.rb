module ApplicationHelper
  def yield_pct_to_display(value)
    return "" if value.nil?
    (value.to_d * 100).round(2).to_s.sub(/\.?0+\z/, "")
  end

  def yield_pct_from_display(value)
    return 1.to_d if value.blank?
    (value.to_d / 100).round(4)
  end

  def discarded_badge(record)
    return unless record.respond_to?(:discarded?) && record.discarded?
    content_tag(:span, "Descartado", class: "badge bg-secondary ms-2")
  end

  def nav_link(text, path, active_when: nil)
    active = active_when.nil? ? current_page?(path) : active_when
    link_to text, path, class: "nav-link #{active ? 'active' : ''}"
  end
end