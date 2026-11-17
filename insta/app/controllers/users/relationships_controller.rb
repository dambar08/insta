# frozen_string_literal: true

module Users
  class RelationshipsController < ApplicationController
    before_action :set_target, only: [
      :follow, :unfollow, :block, :unblock, :mute, :unmute, :add_close_friend, :remove_close_friend,
    ]

    def follow
      return redirect_back_with_alert(t("flash.users.relationships.cannot_follow_self")) if @target == current_account
      return redirect_back_with_alert(t("flash.users.relationships.unavailable")) if blocked_by_either?
      return redirect_back_with_notice(t("flash.users.relationships.already_following", username: @target.username)) if current_account.following?(@target)

      if @target.private_account
        FollowRequest.create_or_find_by!(account: current_account, target_account: @target)
        redirect_back_with_notice(t("flash.users.relationships.request_sent"))
      else
        FollowRequest.where(account: current_account, target_account: @target).destroy_all
        current_account.follow(@target)
        redirect_back_with_notice(t("flash.users.relationships.following", username: @target.username))
      end
    end

    def follow_requests
      @pagy, @follow_requests = pagy(
        FollowRequest.where(target_account: current_account)
          .includes(account: { avatar_attachment: :blob })
          .order(created_at: :desc, id: :desc),
      )
    end

    def unfollow
      current_account.stop_following(@target)
      FollowRequest.where(account: current_account, target_account: @target).destroy_all
      redirect_back_with_notice(t("flash.users.relationships.unfollowed", username: @target.username))
    end

    def accept_follow_request
      request = FollowRequest.find_by!(id: params[:id], target_account: current_account)
      FollowRequest.transaction do
        request.lock!
        raise ActiveRecord::RecordNotFound if blocked_by?(request.account, current_account)

        current_account.follow(request.account)
        request.destroy!
      end
      redirect_back_with_notice(t("flash.users.relationships.request_accepted"))
    end

    def reject_follow_request
      request = FollowRequest.find_by!(id: params[:id], target_account: current_account)
      request.destroy!
      redirect_back_with_notice(t("flash.users.relationships.request_declined"))
    end

    def cancel_follow_request
      request = FollowRequest.find_by!(id: params[:id], account: current_account)
      request.destroy!
      redirect_back_with_notice(t("flash.users.relationships.request_canceled"))
    end

    def block
      return redirect_back_with_alert(t("flash.users.relationships.cannot_block_self")) if @target == current_account

      AccountBlock.create_or_find_by!(blocker: current_account, blocked: @target)
      remove_relationships_with(@target)
      redirect_back_with_notice(t("flash.users.relationships.blocked", username: @target.username))
    end

    def unblock
      AccountBlock.where(blocker: current_account, blocked: @target).destroy_all
      redirect_back_with_notice(t("flash.users.relationships.unblocked", username: @target.username))
    end

    def mute
      return redirect_back_with_alert(t("flash.users.relationships.cannot_mute_self")) if @target == current_account

      AccountMute.create_or_find_by!(muter: current_account, muted: @target)
      redirect_back_with_notice(t("flash.users.relationships.muted", username: @target.username))
    end

    def unmute
      AccountMute.where(muter: current_account, muted: @target).destroy_all
      redirect_back_with_notice(t("flash.users.relationships.unmuted", username: @target.username))
    end

    def add_close_friend
      return redirect_back_with_alert(t("flash.users.relationships.cannot_add_self")) if @target == current_account

      CloseFriendMembership.create_or_find_by!(account: current_account, close_friend: @target)
      redirect_back_with_notice(t("flash.users.relationships.close_friend_added", username: @target.username))
    end

    def remove_close_friend
      CloseFriendMembership.where(account: current_account, close_friend: @target).destroy_all
      redirect_back_with_notice(t("flash.users.relationships.close_friend_removed", username: @target.username))
    end

    private

    def set_target
      @target = Account.with_username(params[:username]).first!
    end

    def blocked_by_either?
      blocked_by?(current_account) || blocked_by?(@target)
    end

    def blocked_by?(account, target = @target)
      AccountBlock.exists?(blocker: account, blocked: target) ||
        AccountBlock.exists?(blocker: target, blocked: account)
    end

    def remove_relationships_with(account)
      current_account.stop_following(account)
      account.stop_following(current_account)
      FollowRequest.where(account: [current_account, account], target_account: [current_account, account]).destroy_all
      first_direction = CloseFriendMembership.where(account: current_account, close_friend: account)
      second_direction = CloseFriendMembership.where(account: account, close_friend: current_account)
      first_direction.or(second_direction).destroy_all
    end

    def redirect_back_with_notice(message)
      redirect_back fallback_location: users_app_root_path, notice: message
    end

    def redirect_back_with_alert(message)
      redirect_back fallback_location: users_app_root_path, alert: message
    end
  end
end
