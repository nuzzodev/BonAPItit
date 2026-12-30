# app/controllers/users_controller.rb
class UsersController < ApplicationController
  load_and_authorize_resource
  before_action :prevent_demo_user_changes!, only: %i[new create edit update destroy restore]

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? User.with_discarded : User.kept
    scope = scope.includes(:role).order(:name, :email)

    if params[:role_id].present?
      scope = scope.where(role_id: params[:role_id])
    end

    if params[:q].present?
      q = "%#{params[:q].strip}%"
      scope = scope.where("name ILIKE :q OR email ILIKE :q OR username ILIKE :q", q: q)
    end

    @pagy, @users = pagy(scope)
    @roles = Role.kept.order(:name)
  end

  def show; end

  def new
    @roles = Role.kept.order(:name)
  end

  def create
    @roles = Role.kept.order(:name)

    if @user.save
      redirect_to users_path, notice: "Usuario creado correctamente."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @roles = Role.kept.order(:name)
  end

  def update
    @roles = Role.kept.order(:name)

    # Si no se envía contraseña, no la actualiza
    attrs = user_params
    attrs = attrs.except(:password, :password_confirmation) if attrs[:password].blank?

    if would_remove_last_administrator?(@user, attrs)
      redirect_to users_path, alert: "No se puede quitar el rol de Administrador al último administrador."
      return
    end

    if @user.update(attrs)
      redirect_to users_path, notice: "Usuario actualizado correctamente."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @user == current_user
      redirect_to users_path, alert: "No puedes descartar tu propia cuenta."
      return
    end

    if last_kept_administrator?(@user)
      redirect_to users_path, alert: "No se puede descartar el último administrador."
      return
    end

    @user.discard
    redirect_to users_path, notice: "Usuario descartado."
  end

  def restore
    @user = User.with_discarded.find(params[:id])
    authorize! :update, @user
    @user.undiscard
    redirect_to users_path(show_discarded: true), notice: "Usuario restaurado."
  end

  private

  # En modo demo las cuentas son de solo lectura: no se pueden crear, editar,
  # descartar ni restaurar usuarios.
  def prevent_demo_user_changes!
    return unless Demo.enabled?

    redirect_to users_path, alert: "Modo demo: la gestión de usuarios está bloqueada. Las cuentas son de solo lectura."
  end

  def user_params
    attrs = params.require(:user).permit(:name, :username, :email, :role_id, :password, :password_confirmation)
    # Solo un Administrador puede asignar o cambiar roles.
    attrs = attrs.except(:role_id) unless current_user&.role&.name == "Administrador"
    attrs
  end

  def last_kept_administrator?(user)
    return false unless user.role&.name == "Administrador" && user.kept?

    User.kept.joins(:role).where(roles: { name: "Administrador" }).count <= 1
  end

  def would_remove_last_administrator?(user, attrs)
    return false unless attrs.key?(:role_id)
    return false unless last_kept_administrator?(user)

    attrs[:role_id].to_s != user.role_id.to_s
  end
end
