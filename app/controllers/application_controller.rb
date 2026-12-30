# app/controllers/application_controller.rb
class ApplicationController < ActionController::Base
  include Pagy::Method

  allow_browser versions: :modern

  before_action :prepare_demo_mode
  before_action :authenticate_user!, unless: :devise_controller?
  before_action :set_current_user,    unless: :devise_controller?
  before_action :set_pagy_locale

  rescue_from CanCan::AccessDenied do |exception|
    respond_to do |format|
      format.html { redirect_to root_path, alert: "No tienes permiso para acceder a esta sección." }
      format.json { head :forbidden }
      format.any  { head :forbidden }
    end
  end

  helper_method :current_ability

  private

  def prepare_demo_mode
    Demo::Maintenance.ensure_ready!
  end

  def set_current_user
    Current.user = current_user
  end

  # Pagy usa su propio I18n; sincronizarlo con el locale de Rails.
  def set_pagy_locale
    Pagy::I18n.locale = I18n.locale
  end

  def current_user
    Current.user ||= super
  end

  def current_ability
    @current_ability ||= Ability.new(current_user)
  end

  def yield_pct_from_display(value)
    return 1.to_d if value.blank?
    (value.to_d / 100).round(4)
  end
end
