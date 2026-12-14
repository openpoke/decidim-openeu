# frozen_string_literal: true

module FollowUpQuestionnairesLayoutOverride
  extend ActiveSupport::Concern

  included do
    layout "follow_up_questionnaire_inbox"
  end
end
