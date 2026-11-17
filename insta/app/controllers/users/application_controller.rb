module Users
  class ApplicationController < ::ApplicationController
    before_action :authenticate_user!
    before_action :redirect_pending_deletion_account
    helper_method :current_account

    def current_account
      current_user&.account
    end

    private

    def redirect_pending_deletion_account
      return unless current_user&.deleted_at?
      return if controller_name == "accounts" && ["deletion_pending", "cancel_deletion"].include?(action_name)

      redirect_to deletion_pending_users_account_path
    end
  end
end
