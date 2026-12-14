# frozen_string_literal: true

class FollowUpQuestionnaireInboxController < Decidim::Admin::ApplicationController
  layout "follow_up_questionnaire_inbox"

  before_action :ensure_organization_admin!

  def index; end # rubocop:disable Decidim/EnforcePermissionTo

  private

  def ensure_organization_admin!
    user_has_no_permission unless current_user&.read_attribute("admin")
  end
end
