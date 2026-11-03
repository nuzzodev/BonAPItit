Rails.application.config.to_prepare do
  DeviseController.layout "devise"
  DeviseController.skip_before_action :authenticate_user!, raise: false
  DeviseController.skip_before_action :set_current_user, raise: false
  DeviseController.skip_before_action :verify_authenticity_token, raise: false
end