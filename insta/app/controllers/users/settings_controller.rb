module Users
  class SettingsController < ApplicationController
    def index
      load_account
    end

    def update
      load_account
      if @account.update(account_params)
        redirect_to users_settings_path, notice: t("flash.users.profile_settings_updated")
      else
        render :index, status: :unprocessable_entity
      end
    end

    private

    def account_params
      params.require(:account).permit(:firstname, :lastname, :bio, :website_url, :private_account)
    end

    def load_account
      @account = Account.includes(avatar_attachment: :blob).find(current_account.id)
    end
  end
end
