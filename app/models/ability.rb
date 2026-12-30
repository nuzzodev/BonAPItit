# app/models/ability.rb
class Ability
  include CanCan::Ability

  def initialize(user)
    return if user.nil?

    case user.role&.name
    when "Administrador" then admin_abilities
    when "Gerente"       then manager_abilities
    when "Cajero"        then cashier_abilities
    when "Cocinero"      then cook_abilities
    when "Mesonero"      then waiter_abilities(user)
    end
  end

  private

  # ---------- ADMIN ----------
  def admin_abilities
    can :manage, :all
    can :read, :dashboard
  end

  # ---------- GERENTE ----------
  def manager_abilities
    # Catálogo completo
    can :manage, Ingredient
    can :read, Measure
    can :manage, Dish
    can :manage, Combo
    can :manage, Supplier
    can :manage, Customer
    can :manage, PaymentType
    can :read, Role
    # Los usuarios son de solo lectura para el Gerente: solo un Administrador
    # puede crear, editar, asignar roles, descartar o restaurar cuentas.
    can :read, User
    can :manage, Setting

    # Compras
    can :manage, Purchase

    # Inventario
    can :manage, StockMovement      # kardex (solo lectura por policy de controlador)
    can :manage, Waste              # reportar, aprobar, rechazar
    can :manage, IngredientPriceHistory  # consulta
    can :manage, SalePriceHistory        # crear (cambio de precio)

    # Órdenes y pagos
    can :manage, Order
    can :manage, OrderDetail
    can :manage, Payment

    # KDS solo lectura
    can :read, :kds
    can :read, :dashboard

    # Reportes
    can :read, :reports
    can :read, :cash_closing
    can :read, :monthly_sales
    can :read, :top_employees
  end

  # ---------- CAJERO ----------
  def cashier_abilities
    # Órdenes: crear, agregar detalles, cancelar pending, cobrar
    can :create, Order
    can :read,   Order
    can :update, Order, status: "open"
    can :update_tip, Order, status: %w[open served]
    can :cancel, Order
    can :create, OrderDetail
    can :update, OrderDetail, status: "pending"
    can :destroy, OrderDetail, status: "pending"
    can :cancel, OrderDetail

    # Pagos
    can :create, Payment
    can :read,   Payment

    # Clientes: crear y leer (no editar/descartar)
    can :create, Customer
    can :read,   Customer
    can :search, Customer

    # Mermas: reportar (no aprobar)
    can :create, Waste
    can :read,   Waste, status: "pending", reported_by_id: nil # se filtra en controlador por user
    can :read,   Waste

    # Sin KDS
    can :read, :dashboard

    # Reportes: el cajero solo puede ver el cierre de caja.
    can :read, :reports
    can :read, :cash_closing
  end

  # ---------- COCINERO ----------
  def cook_abilities
    # KDS completo (mueve órdenes)
    can :manage, :kds

    # Órdenes: solo leer para el KDS
    can :read, Order
    can :read, OrderDetail
    can :start_preparation, OrderDetail
    can :mark_ready,        OrderDetail
    # CanCan autoriza por el nombre de la acción del controlador. El evento
    # AASM se llama `mark_ready`, pero la ruta y la acción son `ready`.
    can :ready,             OrderDetail

    # Mermas: reportar (no aprobar)
    can :create, Waste
    can :read,   Waste
    can :read, :dashboard
  end

  # ---------- MESONERO ----------
  def waiter_abilities(user)
    # Órdenes: crear y ver solo las suyas
    can :create, Order
    can :read,   Order, user_id: user.id
    can :update, Order, user_id: user.id, status: "open"
    can :cancel, Order, user_id: user.id

    can :create,  OrderDetail, order: { user_id: user.id }
    can :update,  OrderDetail, order: { user_id: user.id }, status: "pending"
    can :destroy, OrderDetail, order: { user_id: user.id }, status: "pending"
    can :cancel,  OrderDetail, order: { user_id: user.id }
    can :serve,   OrderDetail, order: { user_id: user.id }
    can :serve_all, Order,     user_id: user.id

    # Clientes: crear y leer (no editar/descartar)
    can :create, Customer
    can :read,   Customer
    can :search, Customer

    # Sin KDS, sin mermas, sin pagos, sin inventario
    can :read, :dashboard
  end
end
