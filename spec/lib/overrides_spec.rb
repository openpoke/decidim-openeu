# frozen_string_literal: true

require "rails_helper"

# We make sure that the checksum of the file overriden is the same
# as the expected. If this test fails, it means that the overriden
# file should be updated to match any change/bug fix introduced in the core
checksums = [
  {
    package: "decidim-admin",
    files: {
      "/app/cells/decidim/admin/content_block/show.erb" => "adaab4b21c0d2480d52e15c7098f533e"
    }
  },
  {
    package: "decidim-meetings",
    files: {
      "/app/controllers/decidim/meetings/meetings_controller.rb" => "73982f44038ff3dada16ee14d988b44d",
      "/app/commands/decidim/meetings/admin/create_meeting.rb" => "970faa493b3086a0feca886de3b45061",
      "/app/cells/decidim/meetings/dates_and_map_cell.rb" => "7f5aa4ad0f98304dafaf2a719fa146ba",
      "/app/cells/decidim/meetings/dates_and_map/show.erb" => "ae848e2178f6f14f718fea92e75d3635",
      "/app/views/decidim/meetings/meetings/_meeting.html.erb" => "ed7310e5cc494445b2b0f7c08affcdd7",
      "/app/permissions/decidim/meetings/admin/permissions.rb" => "739520978c011ee0eb6896166575452b"
    }
  },
  {
    package: "decidim-core",
    files: {
      "/app/views/layouts/decidim/footer/_main.html.erb" => "b23d96ceedeaac2e4635c6bb98d0d0c3"
    }
  },
  {
    package: "decidim-decidim_awesome",
    files: {
      "/app/controllers/decidim/decidim_awesome/admin/follow_up_questionnaires_controller.rb" => "098668ae4788ba2fefaa61e5571ed658",
      "/app/controllers/decidim/decidim_awesome/admin/follow_up_questionnaire_statuses_controller.rb" => "f2ef19a352ffcea1702c27e43644544d",
      "/app/controllers/decidim/decidim_awesome/admin/follow_up_questionnaire_messages_controller.rb" => "8fb533041b26b883a6c2805aa4d64f76",
      "/app/views/layouts/decidim/decidim_awesome/admin/_base.html.erb" => "5e57a9cc5bc32aaf8ddcc6d41eb5d0b4",
      "/app/views/decidim/decidim_awesome/admin/follow_up_questionnaire_messages/new.html.erb" => "c7ba791ed51938344e0965e963cdde7d"
    }
  }
]

describe "Overriden files", type: :view do
  checksums.each do |item|
    spec = Gem::Specification.find_by_name(item[:package])
    item[:files].each do |file, signature|
      it "#{spec.gem_dir}#{file} matches checksum" do
        expect(md5("#{spec.gem_dir}#{file}")).to eq(signature)
      end
    end
  end

  private

  def md5(file)
    Digest::MD5.hexdigest(File.read(file))
  end
end
