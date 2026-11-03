class ApplicationController < ActionController::Base
  allow_browser versions: :modern

  private

  def current_user
    Current.user ||= super
  end
end