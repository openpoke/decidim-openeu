# frozen_string_literal: true

class FollowUpQuestionnaireInboxResponse < Decidim::Forms::Response
  INBOX_STATUSES = %w(new followed_up labeled).freeze

  scope :with_follow_up_questionnaire, ->(id) { where(follow_up_questionnaire_id: id.to_i) }

  scope :with_inbox_status, lambda { |status|
    case status.to_s
    when "new" then where(follow_up_messages: { last_message_id: nil })
    when "followed_up" then where(follow_up_messages: { last_message_answered: true })
    when "labeled" then where(follow_up_messages: { last_message_answered: false })
    else none
    end
  }

  scope :respondent_search, lambda { |term|
    next all if term.blank?

    where(
      "#{respondent_value_sql(:responder_name_field, :name)} ILIKE :pattern OR #{respondent_value_sql(:responder_email_field, :email)} ILIKE :pattern",
      pattern: "%#{sanitize_sql_like(term.to_s.strip)}%"
    )
  }

  def self.ransackable_scopes(_auth_object = nil)
    [:with_follow_up_questionnaire, :with_inbox_status, :respondent_search]
  end

  def self.ransackable_scopes_skip_sanitize_args
    ransackable_scopes
  end

  def self.ransackable_attributes(_auth_object = nil)
    []
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  def self.respondent_value_sql(field, user_column)
    <<~SQL.squish
      COALESCE(
        (
          SELECT NULLIF(TRIM(field_responses.body), '')
          FROM #{table_name} field_responses
          WHERE field_responses.decidim_questionnaire_id = #{table_name}.decidim_questionnaire_id
            AND field_responses.session_token = #{table_name}.session_token
            AND field_responses.decidim_question_id = NULLIF(#{table_name}.#{field}, '')::integer
          ORDER BY field_responses.id DESC
          LIMIT 1
        ),
        (
          SELECT users.#{user_column}
          FROM #{Decidim::User.table_name} users
          WHERE users.id = #{table_name}.decidim_user_id
        )
      )
    SQL
  end
end
