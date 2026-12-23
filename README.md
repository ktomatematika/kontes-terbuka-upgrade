<!-- KTOM REVIEW 5.6.1 | Explain setup and review order -->
# Kontes Terbuka upgrade

[Review the 27 changes](REVIEW.md). The historical ENGLISH.md, provisioning scripts, sitemap and deployment files are retained for comparison. Use only the current development instructions below. The retained Capistrano recipes describe the former Unicorn deployment. They target the legacy host and branch. Do not run them for this local upgrade.

Step 1 is a development-only Rails 8.1 skeleton. It preserves the KontesTerbuka namespace and the [original project's](https://github.com/ktomatematika/kontes-terbuka/tree/fcf48b957dd549be9c3e38691856883e187656ec) GPLv3 license. GET /up is the service health check. Step 2 adds the original database structure and reference rows. The contest workflow is described in [Steps 6–10](docs/steps-6-10-parity.md).

## Step 3 — Shared views and utilities

Open [the maintenance preview](http://127.0.0.1:3000/maintenance) through the
existing SSH tunnel. The preview uses the original Indonesian page, local
Bootstrap styles, jQuery, FlowType and KaTeX. Wait at least a second between
clicks on the illustration because the original selector uses the clock.
The preview route only exists in development and test. Account and role flows were added in Steps 4 and 5.

Use the Ruby PATH below, then run `bundle install --jobs 1`. SassC compiles native
code on first install. Run `KTOM_DB_PREFIX=kontes_terbuka_upgrade_check PORT=3100 bin/verify`
on the check pair. The verifier now checks both HTTP routes. For an asset build,
run `RAILS_ENV=test bin/rails assets:precompile` in a disposable clone to avoid
leaving stale files in the running development checkout. Restart the application
service after updating dependencies or initializers. See the [source inventory
and browser checks](docs/step-3-parity.md).

## Prepare the development server

Use a non-root account. Run `bash bin/setup-server` on Ubuntu 26.04 with network access and permission to install packages. Review the script first. It installs build dependencies and PostgreSQL 18 with sudo, builds Ruby 3.4 using ruby-build if needed, and installs gems. The first setup selects a Ruby patch and writes .ruby-version. The lockfile records the resolved gem versions.

The script creates a private development cluster under ~/.local/share/ktom-upgrade/data with local peer authentication, TCP disabled and a dedicated ktom_app role. It creates development and test databases for the application and the independent verification checkout. No production settings are needed. Leave DATABASE_URL and PRIMARY_DATABASE_URL unset.

For a Step 1 upgrade, first follow the Step 2 backup and rehearsal instructions below. For subsequent shells on this server run

```bash
base="$HOME/.local/share/ktom-upgrade"
export PATH="$base/ruby/bin:$(pg_config --bindir):$PATH"
pg_ctl -D "$base/data" status # For managed installations, use systemd to start a stopped cluster.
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

Stop Rails with Ctrl+C. When no other checkout is using the private cluster, and it is unmanaged, stop it with `pg_ctl -D "$HOME/.local/share/ktom-upgrade/data" stop`.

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

## Step 1.5 — Persistent development services

On the ktom development host, stop any manual Rails server with Ctrl+C. Run the following as ktom from /home/ktom/codex-ws/kontes-terbuka-upgrade in an interactive SSH session.

```bash
bin/install-services
```

The installer checks the units before installing them under /etc/systemd/system. It briefly stops the manually started private PostgreSQL 18 cluster, which disconnects its clients. Finish current transactions first. The data directory, peer authentication and existing databases stay in place. Both services run as ktom, start at boot and restart after failure. The installer checks the development database, service status, loopback listener and HTTP response. Run it again to refresh the unit files. If the PostgreSQL unit itself changed, restart it explicitly.

Use the same SSH tunnel to 127.0.0.1 port 3000. Puma runs in development mode with code reloading. Restart after changes to boot configuration or gems. Keep this development endpoint private.

```bash
bin/check-services
sudo systemctl restart ktom-upgrade
sudo journalctl -u ktom-upgrade -u ktom-postgresql -n 50 --no-pager
sudo journalctl -fu ktom-upgrade
```

Run bin/check-services again after a reboot. It reports current memory, CPU time, restart counts and swap. For a live view use `systemd-cgtop`. The verifier uses port 3101 and a separate PID file so it can run alongside the persistent application. Use the service manager for the database while the units are enabled. Starting the database alone after a manual stop requires starting the Rails service again.

To return to manual operation, disable both units and start the same cluster using the shell setup above. No data directory needs to be recreated.

```bash
sudo systemctl disable --now ktom-upgrade.service ktom-postgresql.service
```

## Step 2 — Original database baseline

The SQL in [db/structure.sql](db/structure.sql) is an exact copy from source commit
`fcf48b95`. Only schema and migration history are imported. Run all commands as
ktom on the development host with the private PostgreSQL 18 cluster running.
No sudo or application restart is needed. Leave the production database alone.

### Upgrade from Step 1

From the repository root, run `bin/step2 rehearse` to check the import on disposable
copies. Run `bin/step2 apply` to repeat the rehearsal and then update the original
local development and test databases. Both commands use the installed Ruby
and PostgreSQL tools. Allow a free port 3102 for the rehearsal, 3101 for final
verification and keep the existing service on 3000. Avoid other test or schema
changes during the run.

1. The script creates private custom-format backups in a new directory under
   ~/.local/share/ktom-upgrade. It prints that directory before beginning.
2. As the local cluster owner it provisions disposable databases with a unique
   prefix. Each is loaded from empty first, then recreated and restored from
   its backup. Only these newly created databases are dropped. Data access and
   schema loading run as ktom_app.
3. The rehearsal applies the baseline to the restored copies, runs preparation
   again, checks catalog and migration parity, runs the Rails tests and verifies
   HTTP 200. Failure here leaves the original databases unchanged.
4. Apply mode runs the same verifier on the development pair and then checks
   the persistent services. Each database commits separately. If the second
   fails, the first can already be upgraded. Read the error before retrying.

### Fresh setups and subsequent verification

On a fresh host, bin/setup-server creates empty databases, then bin/verify prepares
both environments using bin/prepare-legacy-schema. For an existing Step 1 installation
use the backup and rehearsal above first. Never use db:reset, db:drop or db:test:purge
on a shared environment. Ordinary db:prepare alone skips Step 1 databases because
they already have a migration table.

The explicit bootstrap accepts empty databases, Step 1 with an empty migration table
and Rails metadata, or a fully matching catalog. For Step 1 it locks and replaces
only the empty migration table inside the import transaction. It refuses a partial
schema or unknown version history. It checks the original dump checksum, 154 catalog
entries and all 124 migration versions, seeds reference rows and updates the Rails
schema digest. New migrations will require updating this Step 2 baseline check.
The source has no historical migration files, so legacy versions can appear as
`NO FILE` in migration status.

The inventory is the ordered output of [inventory.sql](db/legacy/inventory.sql)
on PostgreSQL 18.7 with search_path set to public after importing the original SQL.
It includes the username lowercase check, pg_trgm, GIN index, sequences and
key definitions. Rails manages ar_internal_metadata independently.

Reference rows preserve source order, including the default color Sistem at ID 1.
The original 3-hour and 6-hour notification labels still store 86,400 seconds.
Review this in Step 11 before enabling deliveries. Test-only users, contest,
submissions, pages and marks roll back with their test. No mail or jobs run.

### Recovery

On failure, check the reported database name, service logs and migration history.
An import error rolls back that database's schema transaction. Preserve failed
databases for inspection. To inspect a backup, restore only into a new database.
In a fresh shell, set ARCHIVE to the printed backup directory, then run

```bash
export PATH="/usr/lib/postgresql/18/bin:$PATH"
export PGHOST="$HOME/.local/share/ktom-upgrade/socket"
recovery="kontes_terbuka_upgrade_restore$(openssl rand -hex 3)_development"
createdb -O ktom_app "$recovery" &&
  pg_restore --exit-on-error --single-transaction --no-owner --no-acl \
    -U ktom_app -d "$recovery" "${ARCHIVE:?Set the backup directory}/development.dump" &&
  psql -X -U ktom_app -d "$recovery" -c '\dt public.*'
```

Confirm the expected tables and records before any switch. Keep the backup until
the development application and tests have been independently verified.

## Local contest workflow (Steps 6–10)

Use the existing private schema and the setup above. Use synthetic accounts only. A verified panitia with global admin can create a contest from /contests. Enter times in the account's local zone. Join via the rules screen. Problem admins manage problems. Participants answer and upload private files. Assign markers through Bagi koreksian, save temporary marks, then enter final grades through Diskusi. The admin adds a feedback question, waits for the end and checks the release box. Release is manual. The original SQL interval is displayed as hh:mm:ss.

Private files are under storage/<environment>/contest_files and storage/<environment>/system. Preserve metadata and files together. Never point public assets at storage. The server needs Python 3 with zipfile. Print rendering uses the existing browser-51 Playwright environment and TeX uses the extracted tex-10 runtime. Set KTOM_TOOLS to the parent of both directories (default $HOME/codex-ws). See bin/setup-tex for rebuilding the local runtime on the development Ubuntu host. No system installation or external delivery is needed. Test assets come from fcf48b95 test/support. Results are regenerated at download. File format and historical import acceptance remain staging tasks.

## Step 10.5 — Homepages

Visit / for the public KTOM welcome. After login, / redirects to /home. Use the username in the navigation bar to open your profile. The dashboard links to the relevant contest, the last eight completed contests and the contest directory. See [homepage parity notes](docs/step-10.5-parity.md).
