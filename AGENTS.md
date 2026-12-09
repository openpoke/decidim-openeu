# Contributing to Decidim OpenEU

## Code and specs

- Follow Rails and Decidim conventions. Use the Ruby and Node versions in `.ruby-version` and `.node-version`, and the dependencies pinned in `Gemfile.lock` and `package-lock.json`. Check the locked revision of the OpenPoke Decidim fork when inspecting upstream code.
- Make OpenEU customizations in the Rails application. Keep application assets in `app/packs/` and preserve unrelated working-tree changes. Leave installed gems untouched.
- Add RSpec coverage under `spec/` for every feature and bug fix. Use a request or system spec through the normal entry point when behavior crosses routes, views, or permissions. Cover organization isolation when a feature reads or changes tenant data.
- Put new application strings in `config/locales/en.yml` and add translations for any additional locales required by the change. Add application migrations under `db/migrate/` and regenerate `db/schema.rb` by running the migrations.

## Upstream overrides

- For each new or changed upstream override, ensure `spec/lib/overrides_spec.rb` covers the original file. This applies to Deface overrides in `app/overrides/`, replacement views and cells, and Ruby patches.
- Record the upstream gem, the file path within the gem, and the MD5 of the original file from the revision pinned in `Gemfile.lock`. Use one checksum entry per upstream file. If a dependency update changes a checksum, review the upstream change and verify the override before refreshing it.
- Run the checksum spec and a behavior spec that exercises the actual render or execution path.

## Checks before handoff

- Run focused specs first, then the application suite with `env -u DEBUG bundle exec rspec spec/`. Keep `DEBUG` unset for all spec commands, including in local environment setup.
- Use the test environment in `.github/workflows/test.yml` as the setup reference. CI uses PostgreSQL 17 and Redis 7.2, runs `bundle exec rails db:create db:schema:load` with `RAILS_ENV=test`, and runs `npm ci` and `bundle exec rake assets:precompile` before RSpec.
- Run applicable linters. Use `bundle exec rubocop -P` for Ruby and `bundle exec erb_lint` with the changed template paths, including changed Deface ERB templates. Use the repository's ESLint, Stylelint, or Prettier configuration for relevant asset changes.
- Fix offenses introduced by the change. Before handoff, run `git diff --check` and report which checks ran, any failures, and any checks blocked by the local environment.
