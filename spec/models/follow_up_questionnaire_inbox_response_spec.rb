# frozen_string_literal: true

require "rails_helper"

describe FollowUpQuestionnaireInboxResponse do
  let(:organization) { create(:organization) }
  let(:admin) { create(:user, :admin, :confirmed, organization:) }
  let(:base_query) { FollowUpQuestionnaireInboxResponses.for(organization) }

  let(:questionnaire) { create(:questionnaire) }
  let!(:survey) { create(:survey, component: create(:component, manifest_name: "surveys", organization:), questionnaire:) }
  let!(:follow_up_questionnaire) { create(:awesome_follow_up_questionnaire, questionnaire:, organization:) }

  let(:new_respondent) { create(:user, :confirmed, organization:, name: "Ada Lovelace", email: "ada@example.org") }
  let(:followed_up_respondent) { create(:user, :confirmed, organization:, name: "Alan Turing", email: "alan@example.org") }
  let(:labeled_respondent) { create(:user, :confirmed, organization:, name: "Grace Hopper", email: "grace@example.org") }
  let!(:new_response) { create(:response, questionnaire:, user: new_respondent) }
  let!(:followed_up_response) { create(:response, questionnaire:, user: followed_up_respondent) }
  let!(:labeled_response) { create(:response, questionnaire:, user: labeled_respondent) }

  let(:other_questionnaire) { create(:questionnaire) }
  let!(:other_survey) { create(:survey, component: create(:component, manifest_name: "surveys", organization:), questionnaire: other_questionnaire) }
  let!(:other_follow_up_questionnaire) { create(:awesome_follow_up_questionnaire, questionnaire: other_questionnaire, organization:) }
  let!(:other_response) { create(:response, questionnaire: other_questionnaire, user: create(:user, :confirmed, organization:, name: "Marie Curie")) }

  before do
    Decidim::DecidimAwesome.create_default_statuses!(follow_up_questionnaire)
    status = follow_up_questionnaire.statuses.first
    Decidim::DecidimAwesome::FollowUpQuestionnaireMessage.create!(follow_up_questionnaire:, status:, author: admin, body: "Thanks", decidim_user_id: followed_up_respondent.id)
    Decidim::DecidimAwesome::FollowUpQuestionnaireMessage.create!(follow_up_questionnaire:, status:, author: admin, body: nil, decidim_user_id: labeled_respondent.id)
  end

  describe ".with_follow_up_questionnaire" do
    it "returns the responses of the given follow-up questionnaire" do
      expect(base_query.with_follow_up_questionnaire(other_follow_up_questionnaire.id.to_s).map(&:id)).to eq([other_response.id])
    end
  end

  describe ".with_inbox_status" do
    it "returns the responses without messages for new" do
      expect(base_query.with_inbox_status("new").map(&:id)).to contain_exactly(new_response.id, other_response.id)
    end

    it "returns the responses whose last message has a body for followed_up" do
      expect(base_query.with_inbox_status("followed_up").map(&:id)).to eq([followed_up_response.id])
    end

    it "returns the responses whose last message has no body for labeled" do
      expect(base_query.with_inbox_status("labeled").map(&:id)).to eq([labeled_response.id])
    end

    it "returns no responses for an unknown status" do
      expect(base_query.with_inbox_status("unknown")).to be_empty
    end
  end

  describe ".respondent_search" do
    it "finds respondents by the name of their user" do
      expect(base_query.respondent_search("lovelace").map(&:id)).to eq([new_response.id])
    end

    it "finds respondents by the email of their user" do
      expect(base_query.respondent_search("ALAN@example").map(&:id)).to eq([followed_up_response.id])
    end

    it "returns every response for a blank term" do
      expect(base_query.respondent_search(" ").map(&:id)).to contain_exactly(new_response.id, followed_up_response.id, labeled_response.id, other_response.id)
    end

    it "treats wildcards as plain text" do
      expect(base_query.respondent_search("%")).to be_empty
    end

    context "when the follow-up questionnaire has responder fields" do
      let(:name_question) { create(:questionnaire_question, questionnaire:) }
      let(:email_question) { create(:questionnaire_question, questionnaire:) }
      let!(:anonymous_name_response) { create(:response, questionnaire:, question: name_question, user: nil, session_token: "anonymous-token", body: "Rosalind Franklin") }
      let!(:anonymous_email_response) { create(:response, questionnaire:, question: email_question, user: nil, session_token: "anonymous-token", body: "rosalind@example.org") }

      before do
        follow_up_questionnaire.update!(responder_name_field: name_question.id.to_s, responder_email_field: email_question.id.to_s)
      end

      it "finds respondents by the name they responded" do
        expect(base_query.respondent_search("Franklin").map(&:id)).to eq([anonymous_name_response.id])
      end

      it "finds respondents by the email they responded" do
        expect(base_query.respondent_search("rosalind@").map(&:id)).to eq([anonymous_name_response.id])
      end
    end
  end
end
