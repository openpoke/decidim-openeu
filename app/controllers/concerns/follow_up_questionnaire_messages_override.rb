# frozen_string_literal: true

module FollowUpQuestionnaireMessagesOverride
  extend ActiveSupport::Concern

  INBOX_ORIGIN = "inbox"

  included do
    layout :follow_up_questionnaire_messages_layout

    helper_method :inbox_origin?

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
          redirect_to after_create_path
        end
        on(:invalid) do
          assign_reply_view_variables
          flash.now[:alert] = I18n.t("follow_up_questionnaire_messages.create.error", scope: "decidim.decidim_awesome.admin", error: @form.error_message)
          render action: :new, status: :unprocessable_content
        end
      end
    end
  end

  private

  def inbox_origin?
    params[:origin] == INBOX_ORIGIN && current_user&.read_attribute("admin").present?
  end

  def follow_up_questionnaire_messages_layout
    inbox_origin? ? "follow_up_questionnaire_inbox" : "decidim/decidim_awesome/admin/application"
  end

  def after_create_path
    return main_app.admin_follow_up_questionnaire_inbox_path if inbox_origin?

    follow_up_questionnaire_messages_path(@follow_up_questionnaire.decidim_questionnaire_id)
  end
end
