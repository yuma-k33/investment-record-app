class AccountSettingsController < ApplicationController
  before_action :require_login

  def show
    response.headers["Cache-Control"] = "no-store"
    @user = current_user
  end
end
