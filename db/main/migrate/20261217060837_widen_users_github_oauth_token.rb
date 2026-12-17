# frozen_string_literal: true

class WidenUsersGithubOauthToken < ActiveRecord::Migration[7.0]
  # `users.github_oauth_token` was created in 2011 by a Rails 3 migration, which emitted
  # `character varying(255)` on PostgreSQL. It stores the VCS credential for every provider
  # (aliased as `vcs_oauth_token` / `vcs_refresh_token` in travis-vcs), AES-encrypted and
  # Base64-encoded, which inflates the stored value to roughly 1.38x the plaintext.
  #
  # Atlassian now issues Bitbucket OAuth refresh tokens well over 1,000 characters
  # (https://jira.atlassian.com/browse/BCLOUD-24242), so every Bitbucket sign-in fails with
  # PG::StringDataRightTruncation and is surfaced to users as "Can't login".
  #
  # varchar(n) -> text is binary-coercible, so PostgreSQL rewrites neither the table nor the
  # UNIQUE index on this column; it still needs a brief ACCESS EXCLUSIVE lock, and `users` is
  # hot, so fail fast rather than queue behind a long-running statement.
  def up
    execute "SET lock_timeout = '5s'"
    change_column :users, :github_oauth_token, :text
  end

  # NOTE: this is only reversible while every stored value still fits in 255 characters.
  # Once real Atlassian tokens have been written, `down` will raise rather than truncate.
  def down
    execute "SET lock_timeout = '5s'"
    change_column :users, :github_oauth_token, :string, limit: 255
  end
end
