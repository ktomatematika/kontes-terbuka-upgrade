# KTOM REVIEW 5.1.1 | Isolate the test environment
# Run only against the disposable test restore created by bin/step2.
require_relative "../../config/environment"
require_relative "../../db/legacy/baseline"

abort "Disposable test database required" unless Rails.env.test? && ENV.fetch("KTOM_DB_PREFIX").match?(/_s2[0-9a-f]{12}\z/)
ActiveRecord::Base.connection_pool.with_connection do |db|
  LegacyBaseline.check_target!(db)
  state = lambda do
    [
      db.select_values(LegacyBaseline::INVENTORY),
      db.select_rows("SELECT * FROM public.schema_migrations ORDER BY version"),
      db.select_rows("SELECT * FROM public.ar_internal_metadata ORDER BY key")
    ]
  end
  before = state.call
  begin
    LegacyBaseline.prepare!(db) { db.execute("SELECT 1 / 0") }
    abort "Expected the injected failure to abort the import"
  rescue ActiveRecord::StatementInvalid => e
    raise unless e.cause.is_a?(PG::DivisionByZero)
  end
  abort "Rollback changed the schema or migration history" unless state.call == before
  puts "Rollback preserved original metadata and catalog"
end
