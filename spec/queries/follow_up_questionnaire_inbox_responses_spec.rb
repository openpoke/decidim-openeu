# frozen_string_literal: true

require "rails_helper"

describe FollowUpQuestionnaireInboxResponses do
  subject(:responses) { described_class.for(organization).to_a }

  let(:organization) { create(:organization) }
  let(:admin) { create(:user, :admin, :confirmed, organization:) }
  let(:component) { create(:component, manifest_name: "surveys", organization:) }
  let(:questionnaire) { create(:questionnaire) }
  let!(:survey) { create(:survey, component:, questionnaire:) }
  let!(:follow_up_questionnaire) { create(:awesome_follow_up_questionnaire, questionnaire:, organization:) }
  let(:status) { follow_up_questionnaire.statuses.first }

  let(:respondent) { create(:user, :confirmed, organization:) }
  let!(:first_response) { create(:response, questionnaire:, user: respondent, created_at: 3.days.ago) }
  let!(:second_response) { create(:response, questionnaire:, user: respondent, created_at: 2.days.ago) }
  let!(:anonymous_response) { create(:response, questionnaire:, user: nil, session_token: "anonymous-token", created_at: 1.day.ago) }

  before do
    Decidim::DecidimAwesome.create_default_statuses!(follow_up_questionnaire)
  end

  def create_message(body:, created_at:, decidim_user_id: nil, session_token: nil)
    Decidim::DecidimAwesome::FollowUpQuestionnaireMessage.create!(
      follow_up_questionnaire:,
      status:,
      author: admin,
      body:,
      decidim_user_id:,
      session_token:,
      created_at:
    )
  end

  it "returns one row per respondent, starting with the newest submission" do
    expect(responses.map(&:id)).to eq([anonymous_response.id, first_response.id])
  end

  it "includes the follow-up questionnaire of each response" do
    expect(responses.map(&:follow_up_questionnaire_id).uniq).to eq([follow_up_questionnaire.id])
  end

  context "when respondents have no messages" do
    it "returns no message data" do
      responses.each do |response|
        expect(response.last_message_id).to be_nil
        expect(response.last_message_answered).to be_nil
        expect(response.messages_count).to eq(0)
      end
    end
  end

  context "when respondents have messages" do
    let!(:answered_message) { create_message(body: "Thanks", decidim_user_id: respondent.id, created_at: 2.hours.ago) }
    let!(:labeled_message) { create_message(body: nil, decidim_user_id: respondent.id, created_at: 1.hour.ago) }
    let!(:anonymous_message) { create_message(body: "Hello", session_token: "anonymous-token", created_at: 1.hour.ago) }

    it "returns the data of the last message of each respondent" do
      registered = responses.find { |response| response.id == first_response.id }
      anonymous = responses.find { |response| response.id == anonymous_response.id }

      expect(registered.last_message_id).to eq(labeled_message.id)
      expect(registered.last_message_answered).to be(false)
      expect(registered.messages_count).to eq(1)

      expect(anonymous.last_message_id).to eq(anonymous_message.id)
      expect(anonymous.last_message_answered).to be(true)
      expect(anonymous.messages_count).to eq(1)
    end
  end

  context "when a questionnaire has no follow-up questionnaire" do
    let(:other_questionnaire) { create(:questionnaire) }
    let!(:other_survey) { create(:survey, component: create(:component, manifest_name: "surveys", organization:), questionnaire: other_questionnaire) }
    let!(:other_response) { create(:response, questionnaire: other_questionnaire, user: respondent) }

    it "does not return its responses" do
      expect(responses.map(&:id)).not_to include(other_response.id)
    end
  end

  context "when the component of the follow-up questionnaire is in the trash" do
    before do
      component.update!(deleted_at: Time.current)
    end

    it "does not return its responses" do
      expect(responses).to be_empty
    end
  end

  context "when another organization has follow-up questionnaires" do
    let(:other_organization) { create(:organization) }
    let(:other_questionnaire) { create(:questionnaire) }
    let!(:other_survey) { create(:survey, component: create(:component, manifest_name: "surveys", organization: other_organization), questionnaire: other_questionnaire) }
    let!(:other_follow_up_questionnaire) { create(:awesome_follow_up_questionnaire, questionnaire: other_questionnaire, organization: other_organization) }
    let!(:other_response) { create(:response, questionnaire: other_questionnaire, user: create(:user, :confirmed, organization: other_organization)) }

    it "returns only the responses of the given organization" do
      expect(responses.map(&:id)).to contain_exactly(first_response.id, anonymous_response.id)
      expect(described_class.for(other_organization).map(&:id)).to eq([other_response.id])
    end
  end
end
