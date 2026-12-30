# app/controllers/settings_controller.rb
class SettingsController < ApplicationController
  include ApplicationHelper

  before_action :authenticate_user!
  before_action :authorize_settings!
  before_action :prevent_demo_setting_changes!, only: :update

  def edit
    @current_theme = current_theme
    @themes = ApplicationHelper::THEMES
    @tax_rate = Setting.tax_rate
    @restaurant_name = Setting.restaurant_name
  end

  def update
    if params.key?(:theme)
      theme = params[:theme].to_s
      unless ApplicationHelper::THEMES.include?(theme)
        redirect_to edit_settings_path, alert: "Tema inválido."
        return
      end

      set_setting("theme", theme, "Tema visual activo.")
    end

    if params.key?(:tax_rate)
      raw_tax_rate = params[:tax_rate].to_s.strip
      if raw_tax_rate.blank? || raw_tax_rate.to_d.negative?
        redirect_to edit_settings_path, alert: "La tasa de impuesto no puede ser negativa."
        return
      end

      set_setting("tax_rate", raw_tax_rate.to_d.to_s, "Tasa de impuesto como fracción (0.16 = 16%).")
    end

    if params.key?(:restaurant_name)
      restaurant_name = params[:restaurant_name].to_s.strip
      if restaurant_name.blank?
        redirect_to edit_settings_path, alert: "El nombre del restaurante no puede estar vacío."
        return
      end

      set_setting("restaurant_name", restaurant_name, "Nombre del restaurante.")
    end

    redirect_to edit_settings_path, notice: "Ajustes actualizados."
  end

  private

  def authorize_settings!
    authorize! :manage, Setting
  end

  # En modo demo el nombre del restaurante y la tasa de impuesto quedan fijos.
  # El tema visual sí puede cambiarse.
  def prevent_demo_setting_changes!
    return unless Demo.enabled?
    return unless params.key?(:restaurant_name) || params.key?(:tax_rate)

    redirect_to edit_settings_path,
                alert: "Modo demo: no se pueden modificar el nombre del restaurante ni la tasa de impuesto."
  end

  def set_setting(key, value, description)
    setting = Setting.find_or_initialize_by(key: key)
    setting.value = value
    setting.description ||= description
    setting.save!
  end
end
