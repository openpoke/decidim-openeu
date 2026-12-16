# frozen_string_literal: true

require "rails_helper"

describe "Admin manages the follow-up questionnaire inbox" do
  include_context "with filterable context"

  let(:organization) { create(:organization) }
  let!(:admin) { create(:user, :admin, :confirmed, organization:) }
  let(:current_user) { admin }

  let(:participatory_process) { create(:participatory_process, organization:, title: { en: "Climate process" }) }
  let(:process_component) { create(:component, manifest_name: "surveys", participatory_space: participatory_process) }
  let(:process_questionnaire) { create(:questionnaire) }
  let!(:process_survey) { create(:survey, component: process_component, questionnaire: process_questionnaire) }
  let!(:process_follow_up) { create(:awesome_follow_up_questionnaire, questionnaire: process_questionnaire, organization:, name: { en: "Process follow-up" }) }
  let(:process_respondent) { create(:user, :confirmed, organization:, name: "Ada Lovelace") }
  let!(:process_response) { create(:response, questionnaire: process_questionnaire, user: process_respondent) }

  let(:assembly) { create(:assembly, organization:, title: { en: "Youth assembly" }) }
  let(:assembly_component) { create(:component, manifest_name: "surveys", participatory_space: assembly) }
  let(:assembly_questionnaire) { create(:questionnaire) }
  let!(:assembly_survey) { create(:survey, component: assembly_component, questionnaire: assembly_questionnaire) }
  let!(:assembly_follow_up) { create(:awesome_follow_up_questionnaire, questionnaire: assembly_questionnaire, organization:, name: { en: "Assembly follow-up" }) }
  let(:assembly_respondent) { create(:user, :confirmed, organization:, name: "Alan Turing") }
  let!(:assembly_response) { create(:response, questionnaire: assembly_questionnaire, user: assembly_respondent) }

  let(:other_organization) { create(:organization) }
  let(:other_component) { create(:component, manifest_name: "surveys", organization: other_organization) }
  let(:other_questionnaire) { create(:questionnaire) }
  let!(:other_survey) { create(:survey, component: other_component, questionnaire: other_questionnaire) }
  let!(:other_follow_up) { create(:awesome_follow_up_questionnaire, questionnaire: other_questionnaire, organization: other_organization) }
  let(:other_respondent) { create(:user, :confirmed, organization: other_organization, name: "Grace Hopper") }
  let!(:other_response) { create(:response, questionnaire: other_questionnaire, user: other_respondent) }

  before do
    Decidim::DecidimAwesome.create_default_statuses!(process_follow_up)
    Decidim::DecidimAwesome.create_default_statuses!(assembly_follow_up)
    Decidim::DecidimAwesome::FollowUpQuestionnaireMessage.create!(
      follow_up_questionnaire: assembly_follow_up,
      status: assembly_follow_up.statuses.first,
      author: admin,
      body: "Thanks for your response",
      decidim_user_id: assembly_respondent.id
    )

    switch_to_host(organization.host)
    login_as current_user, scope: :user
  end

  it "shows the inbox in the admin menu" do
    visit decidim_admin.root_path

    expect(page).to have_link("Follow-up questionnaires", href: admin_follow_up_questionnaire_inbox_path)
  end

  context "when visiting the inbox" do
    before do
      visit admin_follow_up_questionnaire_inbox_path
    end

    it "shows the inbox sections" do
      expect(page).to have_link("Follow-up questionnaires", href: admin_follow_up_questionnaire_inbox_path)
      expect(page).to have_link("Manage questionnaires", href: decidim_admin_decidim_awesome.follow_up_questionnaires_path)
    end

    it "lists the responses of every space in the organization" do
      within "table.table-list" do
        within "tr", text: "Ada Lovelace" do
          expect(page).to have_content("Climate process")
          expect(page).to have_content("Process follow-up")
          expect(page).to have_content("(Ada Lovelace) #{process_respondent.email}")
        end

        within "tr", text: "Alan Turing" do
          expect(page).to have_content("Youth assembly")
          expect(page).to have_content("Assembly follow-up")
          expect(page).to have_content("(Alan Turing) #{assembly_respondent.email}")
        end

        expect(page).to have_no_content("Grace Hopper")
      end
    end

    it "filters the responses by questionnaire" do
      apply_sub_filter("Questionnaire", "Climate process", "Process follow-up")

      within "table.table-list" do
        expect(page).to have_content("Ada Lovelace")
        expect(page).to have_no_content("Alan Turing")
      end
    end

    it "filters the responses by status" do
      apply_filter("Status", "New")

      within "table.table-list" do
        expect(page).to have_content("Ada Lovelace")
        expect(page).to have_no_content("Alan Turing")
      end

      remove_applied_filter("New")
      apply_filter("Status", "Followed up")

      within "table.table-list" do
        expect(page).to have_content("Alan Turing")
        expect(page).to have_no_content("Ada Lovelace")
      end
    end

    it "searches the responses by respondent" do
      within ".filters__section" do
        fill_in "q[respondent_search]", with: "Lovelace"
        find("*[type=submit]").click
      end

      within "table.table-list" do
        expect(page).to have_content("Ada Lovelace")
        expect(page).to have_no_content("Alan Turing")
      end
    end

    it "replies to a respondent and goes back to the inbox" do
      within "tr", text: "Ada Lovelace" do
        click_on "Conversation"
      end

      select "Answered", from: "Status"
      click_on "Send"

      expect(page).to have_content("Message sent successfully")
      expect(page).to have_current_path(admin_follow_up_questionnaire_inbox_path)

      within "tr", text: "Ada Lovelace" do
        expect(page).to have_content("Answered")
      end
    end
  end

  context "when the user is a space admin" do
    let(:current_user) { create(:user, :confirmed, :admin_terms_accepted, organization:) }
    let!(:space_admin_role) { create(:participatory_process_user_role, user: current_user, participatory_process:, role: "admin") }

    it "does not show the inbox in the admin menu" do
      visit decidim_admin.root_path

      expect(page).to have_no_link(href: admin_follow_up_questionnaire_inbox_path)
    end

    it "cannot access the inbox" do
      visit admin_follow_up_questionnaire_inbox_path

      expect(page).to have_content("You are not authorized to perform this action")
      expect(page).to have_no_content("Ada Lovelace")
      expect(page).to have_no_content("Alan Turing")
    end

    it "keeps the follow-up questionnaire flow when replying with the inbox origin" do
      visit decidim_admin_decidim_awesome.new_follow_up_questionnaire_message_path(
        process_questionnaire.id,
        decidim_user_id: process_respondent.id,
        session_token: process_response.session_token,
        origin: FollowUpQuestionnaireMessagesOverride::INBOX_ORIGIN
      )

      expect(page).to have_no_link("Manage questionnaires")

      select "Answered", from: "Status"
      click_on "Send"

      expect(page).to have_content("Message sent successfully")
      expect(page).to have_current_path(decidim_admin_decidim_awesome.follow_up_questionnaire_messages_path(process_questionnaire.id))
    end
  end
end
