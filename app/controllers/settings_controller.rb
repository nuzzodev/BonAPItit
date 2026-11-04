class SettingsController < ApplicationController
  SETTING_KEYS = %w[restaurant_name theme tax_rate].freeze

  def index
    authorize! :manage, Setting
    @settings = SETTING_KEYS.map do |key|
      Setting.find_or_initialize_by(key: key)
    end
  end

  def edit
    authorize! :manage, Setting
    @setting = Setting.find_or_initialize_by(key: params[:key])

    unless SETTING_KEYS.include?(@setting.key)
      redirect_to settings_path, alert: "Clave de configuración no válida."
    end
  end

  def update
    authorize! :manage, Setting
    @setting = Setting.find_or_initialize_by(key: params[:key])

    unless SETTING_KEYS.include?(@setting.key)
      redirect_to settings_path, alert: "Clave de configuración no válida."
      return
    end

    if @setting.update(setting_params.merge(key: @setting.key))
      redirect_to settings_path, notice: "Configuración actualizada."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def setting_params
    params.require(:setting).permit(:value, :description)
  end
end