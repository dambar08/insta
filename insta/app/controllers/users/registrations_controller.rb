# frozen_string_literal: true

module Users
  class RegistrationsController < Devise::RegistrationsController
    def destroy
      password = params.dig(:user, :current_password)
      unless password.is_a?(String) && current_user.valid_password?(password)
        redirect_to edit_user_registration_path, alert: t("flash.users.account_deletion.invalid_password")
        return
      end

      current_user.request_deletion!
      redirect_to deletion_pending_users_account_path, notice: t("flash.users.account_deletion.requested")
    end
  end
end
