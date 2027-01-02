class UserNamesController < ApplicationController
  before_action :require_login
  before_action :disable_cache

  def edit
    @user = current_user
  end

  def update
    @user = current_user

    if @user.update(user_name_params)
      redirect_to account_settings_path,
                  notice: "ユーザー名を変更しました",
                  status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def user_name_params
    params.require(:user).permit(:name)
  end

  def disable_cache
    response.headers["Cache-Control"] = "no-store"
  end
end
