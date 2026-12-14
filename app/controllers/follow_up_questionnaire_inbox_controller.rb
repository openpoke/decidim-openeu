# frozen_string_literal: true

class FollowUpQuestionnaireInboxController < Decidim::Admin::ApplicationController
  include Decidim::Paginable
  include Decidim::TranslatableAttributes

  layout "follow_up_questionnaire_inbox"

  before_action do
    enforce_permission_to :update, :organization, organization: current_organization
  end

  helper_method :follow_up_questionnaire_for, :last_message_for, :respondent_details, :preview_response_path, :conversation_path

  def index
    @responses = paginate(FollowUpQuestionnaireInboxResponses.for(current_organization))
  end

  private

  def follow_up_questionnaire_for(response)
    follow_up_questionnaires[response.follow_up_questionnaire_id]
  end

  def last_message_for(response)
    last_messages[response.last_message_id]
  end

  def respondent_details(response)
    respondents_finder_for(follow_up_questionnaire_for(response))
      .respondent_for(decidim_user_id: response.decidim_user_id, session_token: response.session_token)
  end

  def preview_response_path(response)
    follow_up_questionnaire = follow_up_questionnaire_for(response)
    survey = follow_up_questionnaire.questionnaire.questionnaire_for
    return unless defined?(Decidim::Surveys::Survey) && survey.is_a?(Decidim::Surveys::Survey)

    Decidim::EngineRouter.admin_proxy(follow_up_questionnaire.component).survey_response_path(survey, id: response.session_token)
  end

  def conversation_path(response)
    decidim_admin_decidim_awesome.new_follow_up_questionnaire_message_path(
      response.decidim_questionnaire_id,
      decidim_user_id: response.decidim_user_id,
      session_token: response.session_token,
      origin: FollowUpQuestionnaireMessagesOverride::INBOX_ORIGIN
    )
  end

  def follow_up_questionnaires
    @follow_up_questionnaires ||= Decidim::DecidimAwesome::FollowUpQuestionnaire
                                  .where(organization: current_organization, id: @responses.map(&:follow_up_questionnaire_id))
                                  .includes(component: :participatory_space, questionnaire: :questionnaire_for)
                                  .index_by(&:id)
  end

  def last_messages
    @last_messages ||= Decidim::DecidimAwesome::FollowUpQuestionnaireMessage
                       .joins(:follow_up_questionnaire)
                       .where(follow_up_questionnaire: { organization: current_organization }, id: @responses.filter_map(&:last_message_id))
                       .includes(:status)
                       .index_by(&:id)
  end

  def respondents_finder_for(follow_up_questionnaire)
    @respondents_finders ||= {}
    @respondents_finders[follow_up_questionnaire.id] ||= Decidim::DecidimAwesome::Admin::FollowUpQuestionnaireRespondentsFinder.new(follow_up_questionnaire)
  end
end
