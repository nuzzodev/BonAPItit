class SettingsController < ApplicationController
  include ApplicationHelper

  before_action :authenticate_user!
  before_action :authorize_settings!

  def edit
    @current_theme = current_theme
    @themes = ApplicationHelper::THEMES
  end

  def update
    theme = params[:theme].to_s
    unless ApplicationHelper::THEMES.include?(theme)
      redirect_to edit_settings_path, alert: "Tema inválido."
      return
    end

    setting = Setting.find_or_initialize_by(key: "theme")
    setting.value = theme
    setting.description ||= "Tema visual activo."
    setting.save!

    redirect_to edit_settings_path, notice: "Tema actualizado a «#{theme.humanize}»."
  end

  private

  def authorize_settings!
    authorize! :manage, Setting
  end
end