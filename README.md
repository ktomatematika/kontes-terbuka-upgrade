# Kontes Terbuka upgrade

Step 1 is a development-only Rails 8.1 skeleton. It preserves the KontesTerbuka namespace and the [original project's](https://github.com/ktomatematika/kontes-terbuka/tree/fcf48b957dd549be9c3e38691856883e187656ec) GPLv3 license. The only application endpoint is GET /up. The legacy schema and all contest features are deferred.

## Prepare the development server

Use a non-root account. Run `bash bin/setup-server` on Ubuntu 26.04 with network access and permission to install packages. Review the script first. It installs build dependencies and PostgreSQL 18 with sudo, builds Ruby 3.4 using ruby-build if needed, and installs gems. The first setup selects a Ruby patch and writes .ruby-version. The lockfile records the resolved gem versions.

The script creates a private development cluster under ~/.local/share/ktom-upgrade/data with local peer authentication, TCP disabled and a dedicated ktom_app role. It creates development and test databases for the application and the independent verification checkout. No production settings are needed. Leave DATABASE_URL and PRIMARY_DATABASE_URL unset.

For subsequent shells on this server run

```bash
base="$HOME/.local/share/ktom-upgrade"
export PATH="$base/ruby/bin:$(pg_config --bindir):$PATH"
pg_ctl -D "$base/data" status || pg_ctl -D "$base/data" -l "$base/postgres.log" start
bundle install --jobs 1
bin/verify
```

Verification prepares both databases, checks their names, runs eager loading and the test suite, then starts a temporary loopback server and checks HTTP 200. The script stops that server automatically. Set PORT to use a different free port.

## Manual check

```bash
bin/rails server -b 127.0.0.1 -p 3000
# In another terminal
curl -i http://127.0.0.1:3000/up
```

Stop Rails with Ctrl+C. When no other checkout is using the private cluster, stop it with `pg_ctl -D "$HOME/.local/share/ktom-upgrade/data" stop`.

## Reproduce the committed checkpoint

From the repository root with the server prerequisites and PATH above, run

```bash
check_dir=$(mktemp -d)
git clone --no-hardlinks . "$check_dir/app"
cd "$check_dir/app"
bundle install --jobs 1
KTOM_DB_PREFIX=kontes_terbuka_upgrade_check PORT=3100 bin/verify
```

Expect the two smoke tests to pass and GET /up to return 200. The check databases are separate from ordinary development and test data. Do not run concurrent checks with the same prefix.
