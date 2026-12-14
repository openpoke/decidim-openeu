# frozen_string_literal: true

Decidim::Core::Engine.routes do
  get "/admin/follow_up_questionnaire_inbox", to: "/follow_up_questionnaire_inbox#index", as: :admin_follow_up_questionnaire_inbox
end

Decidim.menu :admin_menu do |menu|
  menu.add_item :follow_up_questionnaire_inbox,
                I18n.t("menu.follow_up_questionnaire_inbox", scope: "decidim.admin"),
                decidim.admin_follow_up_questionnaire_inbox_path,
                icon_name: "questionnaire-line",
                position: 4.2,
                active: [%w(
                  follow_up_questionnaire_inbox
                  decidim/decidim_awesome/admin/follow_up_questionnaires
                  decidim/decidim_awesome/admin/follow_up_questionnaire_statuses
                ), []],
                if: current_user&.read_attribute("admin")
end

Decidim.menu :admin_follow_up_questionnaire_inbox_menu do |menu|
  menu.add_item :follow_up_questionnaire_inbox,
                I18n.t("menu.follow_up_questionnaire_inbox_responses", scope: "decidim.admin"),
                decidim.admin_follow_up_questionnaire_inbox_path,
                position: 1,
                active: is_active_link?(decidim.admin_follow_up_questionnaire_inbox_path)

  menu.add_item :manage_follow_up_questionnaires,
                I18n.t("menu.manage_follow_up_questionnaires", scope: "decidim.admin"),
                decidim_admin_decidim_awesome.follow_up_questionnaires_path,
                position: 2,
                active: [%w(
                  decidim/decidim_awesome/admin/follow_up_questionnaires
                  decidim/decidim_awesome/admin/follow_up_questionnaire_statuses
                ), []]
end
