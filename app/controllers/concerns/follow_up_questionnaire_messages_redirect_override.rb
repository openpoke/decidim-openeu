# frozen_string_literal: true

module FollowUpQuestionnaireMessagesRedirectOverride
  extend ActiveSupport::Concern

  included do
    def create # rubocop:disable Decidim/EnforcePermissionTo
      @statuses = @follow_up_questionnaire.statuses
      @form = form(Decidim::DecidimAwesome::Admin::FollowUpQuestionnaireMessageForm).from_params(
        params,
        statuses_by_id: @statuses.index_by(&:id),
        current_participatory_space: current_participatory_space
      )
      @form.follow_up_questionnaire_id = @follow_up_questionnaire.id
      assign_recipient

      Decidim::DecidimAwesome::Admin::CreateFollowUpQuestionnaireMessage.call(@form) do
        on(:ok) do |_message, email_sent|
          flash[:notice] = I18n.t(email_sent ? "success" : "success_without_email", scope: "decidim.decidim_awesome.admin.follow_up_questionnaire_messages.create")
          redirect_to main_app.admin_follow_up_questionnaire_inbox_path
        end
        on(:invalid) do
          assign_reply_view_variables
          flash.now[:alert] = I18n.t("follow_up_questionnaire_messages.create.error", scope: "decidim.decidim_awesome.admin", error: @form.error_message)
          render action: :new, status: :unprocessable_content
        end
      end
    end
  end
end
