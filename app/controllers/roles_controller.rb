class RolesController < ApplicationController
  load_and_authorize_resource

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Role.with_discarded : Role.kept
    @roles = scope.includes(:users).order(:name)
  end

  def show; end

  def new; end

  def create
    if @role.save
      redirect_to roles_path, notice: "Rol creado correctamente."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @role.update(role_params)
      redirect_to roles_path, notice: "Rol actualizado correctamente."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @role.users.kept.exists?
      redirect_to roles_path, alert: "No se puede descartar un rol con usuarios activos."
      return
    end

    @role.discard
    redirect_to roles_path, notice: "Rol descartado."
  end

  def restore
    @role = Role.with_discarded.find(params[:id])
    authorize! :update, @role
    @role.undiscard
    redirect_to roles_path(show_discarded: true), notice: "Rol restaurado."
  end

  private

  def role_params
    params.require(:role).permit(:name, :description)
  end
end