# frozen_string_literal: true

class ProfilesController < ApplicationController
  def show
    @account = Account.includes(:user).with_username(params[:username]).first!
    return head :not_found unless @account.available?

    @viewer = current_user&.account
    return head :not_found if blocked_from_profile?

    @account = Account.includes(:user, avatar_attachment: :blob).find(@account.id)
    @is_following = @viewer&.following?(@account) || false
    @follow_request = FollowRequest.find_by(account: @viewer, target_account: @account) if @viewer
    @is_muted = @viewer&.muted_accounts&.exists?(@account.id) || false
    @is_close_friend = @viewer&.close_friends&.exists?(@account.id) || false
    @can_view_posts = !@account.private_account || @is_following || @viewer == @account
    @posts = @can_view_posts ? @account.posts.from_available_accounts.order(created_at: :desc, id: :desc) : Post.none
    @assets_by_post_id = Asset.includes(attachment_attachment: :blob)
      .where(viewable_type: "Post", viewable_id: @posts.map(&:id))
      .group_by(&:viewable_id)
  end

  private

  def blocked_from_profile?
    return false unless @viewer

    @viewer.blocked_with?(@account)
  end
end
