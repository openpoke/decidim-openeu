# frozen_string_literal: true

require "active_support/concern"

module FollowUpQuestionnaireInbox
  module Filterable
    extend ActiveSupport::Concern

    included do
      include Decidim::Admin::Filterable

      private

      def base_query
        FollowUpQuestionnaireInboxResponses.for(current_organization)
      end

      def filters
        [:with_follow_up_questionnaire, :with_inbox_status]
      end

      def filters_with_values
        {
          with_follow_up_questionnaire: follow_up_questionnaires_by_space,
          with_inbox_status: FollowUpQuestionnaireInboxResponse::INBOX_STATUSES
        }
      end

      def search_field_predicate
        :respondent_search
      end

      def dynamically_translated_filters
        [:with_follow_up_questionnaire]
      end

      def translated_with_follow_up_questionnaire(value)
        follow_up_questionnaire_filter_labels[value.to_s]
      end

      def follow_up_questionnaires_by_space
        filterable_follow_up_questionnaires.group_by(&:participatory_space).to_h do |space, follow_up_questionnaires|
          [space.to_gid.to_s, follow_up_questionnaires.to_h { |follow_up_questionnaire| [follow_up_questionnaire.id.to_s, nil] }]
        end
      end

      def follow_up_questionnaire_filter_labels
        @follow_up_questionnaire_filter_labels ||= filterable_follow_up_questionnaires.each_with_object({}) do |follow_up_questionnaire, labels|
          space = follow_up_questionnaire.participatory_space
          labels[space.to_gid.to_s] = translated_attribute(space.title)
          labels[follow_up_questionnaire.id.to_s] = translated_attribute(follow_up_questionnaire.name)
        end
      end

      def filterable_follow_up_questionnaires
        @filterable_follow_up_questionnaires ||= Decidim::DecidimAwesome::FollowUpQuestionnaire
                                                 .where(organization: current_organization)
                                                 .visible
                                                 .ordered
                                                 .includes(component: :participatory_space)
      end
    end
  end
end
