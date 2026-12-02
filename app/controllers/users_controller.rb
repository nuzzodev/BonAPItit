# app/controllers/users_controller.rb
class UsersController < ApplicationController
  load_and_authorize_resource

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

  def user_params
    params.require(:user).permit(:name, :username, :email, :role_id, :password, :password_confirmation)
  end

  def last_kept_administrator?(user)
    return false unless user.role&.name == "Administrador" && user.kept?

    User.kept.joins(:role).where(roles: { name: "Administrador" }).count <= 1
  end
end