# frozen_string_literal: true

require "rails_helper"

describe "Admin" do
  context "when admin manages census authorizations" do
    let!(:organization) { create(:organization, available_authorizations:) }
    let!(:admin) { create(:user, :admin, :confirmed, organization:) }
    let(:available_authorizations) { %w(id_documents postal_letter csv_census dummy_authorization_handler another_dummy_authorization_handler sms) }
    let(:test_user) { create(:user, :confirmed, email: "user@example.org", organization:) }

    before do
      switch_to_host(organization.host)
      login_as admin, scope: :user

      visit decidim_admin.root_path
      click_on "Participants"
      within_admin_sidebar_menu do
        click_on "Authorizations"
      end
    end

    context "when authorization handlers are available" do
      it "displays the menu entries" do
        within ".sidebar-menu" do
          expect(page).to have_content("Identity documents")
          expect(page).to have_content("Code by postal letter")
          expect(page).to have_content("Organization's census")
        end
      end
    end

    context "when uploading a CSV file" do
      before do
        within ".sidebar-menu" do
          click_on "Organization's census"
        end
      end

      it "opens the file picker for a new census" do
        expect(page).to have_content("Current census data")
        expect(page).to have_content("There are no census data.")
        click_on "Import CSV", match: :first
        find_by_id("census_data_file_button").click

        within ".upload-modal" do
          expect(page).to have_content("Select file")
        end
      end

      it "imports a csv file" do
        click_on "Import CSV", match: :first
        dynamically_attach_file(:census_data_file, Rails.root.join("lib/assets/valid_emails.csv"))
        expect(page).to have_content("Upload file")
        click_on "Upload file"

        expect(page).to have_content("Successfully imported 5 items")
      end

      context "when user logs in" do
        before do
          click_on "Import CSV", match: :first
          dynamically_attach_file(:census_data_file, Rails.root.join("lib/assets/valid_emails.csv"))
          click_on "Upload file"
          expect(page).to have_content("Successfully imported 5 items")
        end

        context "when the email exists in the census" do
          let(:last_authorization) { Decidim::Authorization.last }

          it "authorizes the user" do
            using_session(:participant) do
              visit decidim.new_user_session_path
              fill_in "Email address", with: test_user.email
              fill_in "Password", with: test_user.password
              within "#session_new_user" do
                click_on "Log in"
              end
              expect(page).to have_content("Logged in successfully.")
            end

            expect(last_authorization.user).to eq(test_user)
            expect(last_authorization.name).to eq("csv_census")
            expect(last_authorization).to be_granted
          end
        end

        context "when the email does not exist in the census" do
          let(:another_user) { create(:user, :confirmed, email: "email_not_registered@example.org", organization:) }
          let(:last_authorization) { Decidim::Authorization.last }

          it "does not authorize the user" do
            using_session(:participant) do
              visit decidim.new_user_session_path
              fill_in "Email address", with: another_user.email
              fill_in "Password", with: another_user.password
              within "#session_new_user" do
                click_on "Log in"
              end
              expect(page).to have_content("Logged in successfully.")
            end

            expect(last_authorization).to be_nil
          end
        end
      end
    end
  end
end
