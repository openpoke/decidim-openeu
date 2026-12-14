# frozen_string_literal: true

class StaticController < Decidim::ApplicationController
  layout "layouts/decidim/application"

  def subscribe; end # rubocop:disable Decidim/EnforcePermissionTo

  def subscribed; end # rubocop:disable Decidim/EnforcePermissionTo
end
