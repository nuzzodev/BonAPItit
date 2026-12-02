# app/controllers/roles_controller.rb
class RolesController < ApplicationController
  load_and_authorize_resource

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Role.with_discarded : Role.kept
    @pagy, @roles = pagy(scope.order(:name))
  end

  def show; end
end
