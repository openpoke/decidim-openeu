# frozen_string_literal: true

Decidim.menu :admin_menu do |menu|
  inbox_controllers = %w(
    follow_up_questionnaire_inbox
    decidim/decidim_awesome/admin/follow_up_questionnaires
    decidim/decidim_awesome/admin/follow_up_questionnaire_statuses
  )

  menu.add_item :follow_up_questionnaire_inbox,
                I18n.t("menu.follow_up_questionnaire_inbox", scope: "decidim.admin"),
                main_app.admin_follow_up_questionnaire_inbox_path,
                icon_name: "questionnaire-line",
                position: 4.2,
                active: is_active_link?(main_app.admin_follow_up_questionnaire_inbox_path, [inbox_controllers, []]) ||
                        params[:origin] == FollowUpQuestionnaireMessagesOverride::INBOX_ORIGIN,
                if: current_user&.read_attribute("admin")
end

Decidim.menu :admin_follow_up_questionnaire_inbox_menu do |menu|
  menu.add_item :follow_up_questionnaire_inbox,
                I18n.t("menu.follow_up_questionnaire_inbox_responses", scope: "decidim.admin"),
                main_app.admin_follow_up_questionnaire_inbox_path,
                position: 1,
                active: is_active_link?(main_app.admin_follow_up_questionnaire_inbox_path) || params[:origin] == FollowUpQuestionnaireMessagesOverride::INBOX_ORIGIN

  menu.add_item :manage_follow_up_questionnaires,
                I18n.t("menu.manage_follow_up_questionnaires", scope: "decidim.admin"),
                decidim_admin_decidim_awesome.follow_up_questionnaires_path,
                position: 2,
                active: [%w(
                  decidim/decidim_awesome/admin/follow_up_questionnaires
                  decidim/decidim_awesome/admin/follow_up_questionnaire_statuses
                ), []]
end
