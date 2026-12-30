# app/helpers/application_helper.rb
module ApplicationHelper
  THEMES = %w[oliva burger candy healthy beer protein navidad halloween marisqueria rave].freeze

  # Etiquetas visibles (los temas sin entrada usan theme.humanize).
  THEME_LABELS = {
    "navidad"    => "Navidad",
    "halloween"  => "Halloween",
    "marisqueria" => "Marisquería",
    "rave"       => "Rave"
  }.freeze

  THEME_DESCRIPTIONS = {
    "oliva"       => "Restaurante general. Neutros cálidos con verde oliva.",
    "burger"      => "Hamburguesería. Marrones tostados y crema.",
    "candy"       => "Pastelería. Rosas pastel y tonos suaves.",
    "healthy"     => "Vegano / saludable. Verdes botánicos.",
    "beer"        => "Bar / cervecería. Amarillos mostaza y dorados.",
    "protein"     => "Gimnasio / proteína. Rojos intensos y metálicos.",
    "navidad"     => "Festivo. Rojo granate, verde bosque y oro antiguo.",
    "halloween"   => "Nocturno. Calabaza naranja, púrpura bruja y limo.",
    "marisqueria" => "Costero. Azul océano, aguamarina, arena y coral.",
    "rave"        => "Club nocturno. Negro, cian, rosa neón y flúor."
  }.freeze

  THEME_SWATCHES = {
    "oliva"       => %w[#F6F4EF #6B7A5E #4F5B44 #5B8266 #C88A3B],
    "burger"      => %w[#FDF5E6 #966F33 #5D3F1B #5E915E #D1A051],
    "candy"       => %w[#FAF7F3 #E8A4A8 #C96F74 #A8B8AA #D8B48F],
    "healthy"     => %w[#FDF8ED #4F8C5D #6E966B #A8BC9C #D8A46F],
    "beer"        => %w[#F7EBC3 #D4AC0D #B98700 #A8BC9C #C29A4D],
    "protein"     => %w[#F0F0E0 #C83030 #A02020 #687858 #B09060],
    "navidad"     => %w[#F8F9FA #B91D2E #2F4F2F #C79E3C #A51927],
    "halloween"   => %w[#FDF6E3 #E86E0A #6A2B8E #BFD36B #386666],
    "marisqueria" => %w[#FDF9F3 #114B5F #4ECDC4 #E0A96D #2F5D62],
    "rave"        => %w[#121212 #FF006E #00E5FF #E6FF00 #76FF03]
  }.freeze

  THEME_ICONS = {
    "oliva"       => "tree",
    "burger"      => "shop",
    "candy"       => "cake2",
    "healthy"     => "flower1",
    "beer"        => "cup-straw",
    "protein"     => "lightning-charge",
    "navidad"     => "snow",
    "halloween"   => "moon-stars",
    "marisqueria" => "tsunami",
    "rave"        => "music-note-beamed"
  }.freeze

  # Estados de orden en español para documentos (PDF, factura, reportes).
  ORDER_STATUS_LABELS = {
    "open"           => "Abierta",
    "in_preparation" => "En preparación",
    "ready"          => "Lista",
    "served"         => "Servida",
    "paid"           => "Pagada",
    "cancelled"      => "Cancelada"
  }.freeze

  # Icono de la página según el controlador (evita tocar 33 vistas).
  PAGE_ICONS = {
    "dashboard"        => "grid-1x2-fill",
    "kds"              => "fire",
    "orders"           => "receipt",
    "invoices"         => "receipt",
    "reports"          => "file-earmark-bar-graph",
    "order_details"    => "receipt",
    "payments"         => "cash-coin",
    "customers"        => "people",
    "ingredients"      => "egg-fried",
    "dishes"           => "cup-hot",
    "combos"           => "boxes",
    "purchases"        => "bag-check",
    "wastes"           => "trash3",
    "users"            => "person-gear",
    "roles"            => "person-badge",
    "measures"         => "rulers",
    "settings"         => "sliders",
    "suppliers"        => "truck",
    "stock_movements"  => "arrow-repeat",
    "stock_adjustments" => "arrow-repeat",
    "sale_price_histories" => "tags"
  }.freeze

  def current_theme
    @current_theme ||= begin
      theme = Setting.theme
      THEMES.include?(theme) ? theme : "oliva"
    end
  end

  def restaurant_name
    @restaurant_name ||= Setting.restaurant_name
  end

  def page_title
    content_for?(:title) ? content_for(:title) : restaurant_name
  end

  # Título corto para el breadcrumb del topbar.
  def current_page_title
    content_for?(:title) ? content_for(:title) : controller_name.humanize
  end

  def page_icon
    PAGE_ICONS[controller_name] || "journal-text"
  end

  def theme_icon(theme)
    THEME_ICONS[theme] || "palette"
  end

  # Color primario del tema actual para Chartkick.
  def theme_chart_color
    THEME_SWATCHES.dig(current_theme, 1) || "#6B7A5E"
  end

  def user_initials(user = current_user)
    source = user&.name.presence || user&.email.to_s
    parts = source.to_s.split(/[\s@._-]+/).reject(&:blank?)
    initials = parts.first(2).map { |part| part[0] }.join
    initials.presence&.upcase || "?"
  end

  # Secciones del menú lateral. `ability` puede ser [acción, sujeto] o un Proc.
  def app_nav_sections
    return [] unless respond_to?(:current_user) && current_user

    sections = [
      { title: nil, items: [
        { label: "Dashboard", icon: "grid-1x2-fill", path: dashboard_path },
        { label: "KDS", icon: "fire", path: kds_path, ability: [ :read, :kds ] },
        { label: "Órdenes", icon: "receipt", path: orders_path, ability: [ :read, Order ] },
        { label: "Clientes", icon: "people", path: customers_path, ability: [ :read, Customer ] }
      ] },
      { title: "Catálogo", items: [
        { label: "Ingredientes", icon: "egg-fried", path: ingredients_path, ability: [ :manage, Ingredient ] },
        { label: "Platos", icon: "cup-hot", path: dishes_path, ability: [ :manage, Dish ] },
        { label: "Combos", icon: "boxes", path: combos_path, ability: [ :manage, Combo ] }
      ] },
      { title: "Operación", items: [
        { label: "Compras", icon: "bag-check", path: purchases_path, ability: [ :manage, Purchase ] },
        { label: "Mermas", icon: "trash3", path: wastes_path,
          ability: -> { can?(:manage, Waste) || can?(:create, Waste) } }
      ] },
      { title: "Análisis", items: [
        { label: "Reportes", icon: "file-earmark-bar-graph", path: reports_path,
          ability: [ :read, :reports ] }
      ] },
      { title: "Administración", items: [
        { label: "Usuarios", icon: "person-gear", path: users_path, ability: [ :read, User ] },
        { label: "Roles", icon: "person-badge", path: roles_path, ability: [ :read, Role ] },
        { label: "Medidas", icon: "rulers", path: measures_path, ability: [ :read, Measure ] },
        { label: "Ajustes", icon: "sliders", path: edit_settings_path, ability: [ :manage, Setting ] }
      ] }
    ]

    sections.map do |section|
      items = section[:items].select { |item| nav_item_allowed?(item) }
      { title: section[:title], items: items }
    end.reject { |section| section[:items].empty? }
  end

  def nav_item_allowed?(item)
    ability = item[:ability]
    return true if ability.nil?
    return ability.call if ability.respond_to?(:call)

    can?(*ability)
  end

  def nav_active?(path)
    return false if path.blank?

    current_page?(path) || (path != root_path && request.path.start_with?(path))
  end

  def nav_link_to(label, path, **options)
    active = current_page?(path) || (path != root_path && request.path.start_with?(path))
    options[:class] = [ options[:class], "nav-link", ("active" if active) ].compact.join(" ")
    link_to label, path, **options
  end

  def status_badge(status)
    color = {
      "open" => "primary", "in_preparation" => "warning", "ready" => "info",
      "served" => "success", "paid" => "success", "cancelled" => "secondary",
      "pending" => "warning", "approved" => "success", "rejected" => "danger"
    }[status.to_s] || "secondary"
    content_tag(:span, status.to_s.humanize,
                class: "badge status-badge bg-#{color}")
  end

  def order_status_label(status)
    ORDER_STATUS_LABELS.fetch(status.to_s, status.to_s.humanize)
  end

  def format_currency(amount)
    return "-" if amount.blank?
    number_to_currency(amount, unit: "$", format: "%u %n", separator: ",", delimiter: ".", precision: 2)
  end

  def theme_description(theme)
    THEME_DESCRIPTIONS[theme] || ""
  end

  def theme_label(theme)
    THEME_LABELS.fetch(theme.to_s) { theme.to_s.humanize }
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
    classes = [ "btn", "btn-#{size}", "btn-#{variant.to_s.tr('_', '-')}" ]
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
