module ApplicationHelper
  THEMES = %w[oliva burger candy healthy beer protein].freeze

  THEME_DESCRIPTIONS = {
    "oliva"   => "Restaurante general. Neutros cálidos con verde oliva.",
    "burger"  => "Hamburguesería. Marrones tostados y crema.",
    "candy"   => "Pastelería. Rosas pastel y tonos suaves.",
    "healthy" => "Vegano / saludable. Verdes botánicos.",
    "beer"    => "Bar / cervecería. Amarillos mostaza y dorados.",
    "protein" => "Gimnasio / proteína. Rojos intensos y metálicos."
  }.freeze

  THEME_SWATCHES = {
    "oliva"   => %w[#F6F4EF #6B7A5E #4F5B44 #5B8266 #C88A3B],
    "burger"  => %w[#FDF5E6 #966F33 #5D3F1B #5E915E #D1A051],
    "candy"   => %w[#FAF7F3 #E8A4A8 #C96F74 #A8B8AA #D8B48F],
    "healthy" => %w[#FDF8ED #4F8C5D #6E966B #A8BC9C #D8A46F],
    "beer"    => %w[#F7EBC3 #D4AC0D #B98700 #A8BC9C #C29A4D],
    "protein" => %w[#F0F0E0 #C83030 #A02020 #687858 #B09060]
  }.freeze

  def current_theme
    theme = Setting.find_by(key: "theme")&.value.presence
    THEMES.include?(theme) ? theme : "oliva"
  end

  def restaurant_name
    @restaurant_name ||= Setting.find_by(key: "restaurant_name")&.value.presence || "BonAPItit"
  end

  def page_title
    content_for?(:title) ? content_for(:title) : restaurant_name
  end

  def nav_link_to(label, path, **options)
    active = current_page?(path) || (path != root_path && request.path.start_with?(path))
    options[:class] = [options[:class], "nav-link", ("active" if active)].compact.join(" ")
    link_to label, path, **options
  end

  def status_badge(status)
    color = {
      "open" => "primary", "in_preparation" => "warning", "ready" => "info",
      "served" => "success", "paid" => "success", "cancelled" => "secondary",
      "pending" => "warning", "approved" => "success", "rejected" => "danger"
    }[status.to_s] || "secondary"
    content_tag(:span, status.to_s.humanize, class: "badge bg-#{color}")
  end

  def format_currency(amount)
    return "-" if amount.blank?
    number_to_currency(amount, unit: "Bs.", separator: ",", delimiter: ".", precision: 2)
  end

  def theme_description(theme)
    THEME_DESCRIPTIONS[theme] || ""
  end

  def theme_swatches(theme)
    THEME_SWATCHES[theme] || []
  end

  def discarded_badge(record)
    return "" unless record.respond_to?(:discarded?) && record.discarded?
    content_tag(:span, "Descartado", class: "badge bg-secondary ms-1")
  end

  # Convierte una fracción (0.0 - 1.0) a porcentaje (0 - 100) para mostrar en forms.
  # Ej: 1.0 -> 100, 0.8 -> 80, 0.3333 -> 33.33.
  def yield_pct_to_display(value)
    return 100 if value.blank?
    return 100 if value.to_d <= 0
    (value.to_d * 100).round(2)
  end

  # action_button: link_to para :get, button_to para el resto.
  # `method:` va como keyword de `button_to`, NO dentro de `form:`.
  # `form:` solo se usa para opciones del <form> (data, class, etc.).
  def action_button(label, path, variant: :outline_secondary, method: :get, icon: nil, confirm: nil, size: :sm, title: nil)
    classes = ["btn", "btn-#{size}", "btn-#{variant.to_s.tr('_', '-')}"]
    tooltip_title = title || label

    content = safe_join([
      (icon ? content_tag(:i, "", class: "bi bi-#{icon}") : nil),
      (label.present? ? content_tag(:span, label, class: (icon ? "ms-1" : "")) : nil)
    ].compact)

    if method == :get
      link_to path,
              class: classes.join(" "),
              title: tooltip_title,
              data: { bs_toggle: "tooltip", bs_placement: "top" } do
        content
      end
    else
      button_to path,
                method: method,
                class: classes.join(" "),
                title: tooltip_title,
                form: (confirm ? { data: { turbo_confirm: confirm } } : {}),
                data: { bs_toggle: "tooltip", bs_placement: "top" } do
        content
      end
    end
  end
end