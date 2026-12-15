# frozen_string_literal: true

class FollowUpQuestionnaireInboxResponses < Decidim::Query
  RESPONSES_TABLE = Decidim::Forms::Response.table_name
  FOLLOW_UP_QUESTIONNAIRES_TABLE = Decidim::DecidimAwesome::FollowUpQuestionnaire.table_name
  MESSAGES_TABLE = Decidim::DecidimAwesome::FollowUpQuestionnaireMessage.table_name

  def self.for(organization)
    new(organization).query
  end

  def initialize(organization)
    @organization = organization
  end

  def query
    FollowUpQuestionnaireInboxResponse.from(respondents, RESPONSES_TABLE)
                                      .joins(messages_join)
                                      .select(
                                        "#{RESPONSES_TABLE}.*",
                                        "follow_up_messages.last_message_id",
                                        "follow_up_messages.last_message_answered",
                                        "follow_up_messages.messages_count"
                                      )
                                      .order(created_at: :desc, id: :desc)
  end

  private

  attr_reader :organization

  def follow_up_questionnaires
    Decidim::DecidimAwesome::FollowUpQuestionnaire.where(organization:).visible
  end

  def respondents
    Decidim::Forms::Response.joins(follow_up_questionnaires_join)
                            .where(FOLLOW_UP_QUESTIONNAIRES_TABLE => { id: follow_up_questionnaires.select(:id) })
                            .select(
                              "DISTINCT ON (#{RESPONSES_TABLE}.decidim_questionnaire_id, #{RESPONSES_TABLE}.session_token) #{RESPONSES_TABLE}.*",
                              "#{FOLLOW_UP_QUESTIONNAIRES_TABLE}.id AS follow_up_questionnaire_id",
                              "#{FOLLOW_UP_QUESTIONNAIRES_TABLE}.responder_name_field",
                              "#{FOLLOW_UP_QUESTIONNAIRES_TABLE}.responder_email_field"
                            )
                            .reorder(
                              "#{RESPONSES_TABLE}.decidim_questionnaire_id",
                              "#{RESPONSES_TABLE}.session_token",
                              "#{RESPONSES_TABLE}.created_at"
                            )
  end

  def follow_up_questionnaires_join
    <<~SQL.squish
      INNER JOIN #{FOLLOW_UP_QUESTIONNAIRES_TABLE}
        ON #{FOLLOW_UP_QUESTIONNAIRES_TABLE}.decidim_questionnaire_id = #{RESPONSES_TABLE}.decidim_questionnaire_id
    SQL
  end

  def messages_join
    <<~SQL.squish
      LEFT JOIN LATERAL (
        SELECT
          (ARRAY_AGG(messages.id ORDER BY messages.created_at DESC, messages.id DESC))[1] AS last_message_id,
          (ARRAY_AGG(NULLIF(TRIM(messages.body), '') IS NOT NULL ORDER BY messages.created_at DESC, messages.id DESC))[1] AS last_message_answered,
          COUNT(*) FILTER (WHERE messages.body IS NOT NULL) AS messages_count
        FROM #{MESSAGES_TABLE} messages
        WHERE messages.follow_up_questionnaire_id = #{RESPONSES_TABLE}.follow_up_questionnaire_id
          AND (
            (#{RESPONSES_TABLE}.decidim_user_id IS NOT NULL AND messages.decidim_user_id = #{RESPONSES_TABLE}.decidim_user_id)
            OR (#{RESPONSES_TABLE}.decidim_user_id IS NULL AND messages.session_token = #{RESPONSES_TABLE}.session_token)
          )
      ) follow_up_messages ON TRUE
    SQL
  end
end
