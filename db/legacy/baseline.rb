# frozen_string_literal: true

# KTOM REVIEW 2.3.1 | Compare the database catalog
# One-time bridge from Step 1. Keep this snapshot independent of future migrations.
module LegacyBaseline
  SQL = File.read(Rails.root.join("db/structure.sql"))
  SOURCE_SHA256 = "e6956c0951fec09150dac390aeb085700843eb3eb013262e0a5be488603dee05"
  VERSIONS = SQL.scan(/INSERT INTO schema_migrations \(version\) VALUES \('(\d+)'\)/).flatten.sort
  INVENTORY = File.read(__dir__ + "/inventory.sql")
  EXPECTED = File.readlines(__dir__ + "/inventory.txt", chomp: true)

  RELATIONS = EXPECTED.filter_map { |line| line[/\A(?:columns|sequence) (\w+):/, 1] }

  def self.verify!(db)
    actual = db.select_values(INVENTORY)
    unless actual == EXPECTED
      raise "Schema mismatch. Missing: #{(EXPECTED - actual).take(3)}; unexpected: #{(actual - EXPECTED).take(3)}"
    end
    versions = db.select_values("SELECT version FROM public.schema_migrations ORDER BY version")
    raise "Unexpected migration history" unless versions == VERSIONS && versions.size == 124
  end

  def self.check_target!(db)
    prefix = ENV.fetch("KTOM_DB_PREFIX", "kontes_terbuka_upgrade")
    name = "#{prefix}_#{Rails.env}"
    config = db.pool.db_config.configuration_hash
    raise "Local development/test only" unless %w[development test].include?(Rails.env)
    raise "Wrong database" unless db.current_database == name && name.match?(/\Akontes_terbuka_upgrade(?:_[a-z0-9]{1,16})?_(development|test)\z/)
    raise "Wrong socket" unless config[:host] == File.join(Dir.home, ".local/share/ktom-upgrade/socket")
    safe = db.select_value(<<~SQL)
      SELECT inet_server_addr() IS NULL AND current_user = 'ktom_app'
        AND session_user = current_user AND NOT rolsuper AND NOT rolcreatedb
        AND datdba = pg_roles.oid
      FROM pg_database, pg_roles WHERE datname = current_database() AND rolname = current_user
    SQL
    raise "Unexpected database owner, connection or privileges" unless safe
    raise "Review changes to the source SQL before running the bootstrap" unless OpenSSL::Digest::SHA256.hexdigest(SQL) == SOURCE_SHA256
  end

  def self.prepare!(db)
    check_target!(db)
    db.transaction do
      db.execute("SET LOCAL lock_timeout = '5s'")
      db.execute("SET LOCAL search_path = public")
      db.execute("SELECT pg_advisory_xact_lock(20261221, 2)")
      objects = db.select_values(<<~SQL)
        SELECT relname FROM pg_class WHERE relnamespace = 'public'::regnamespace
          AND relkind IN ('r','p','S','v','m','f') ORDER BY relname
      SQL
      extras = objects - RELATIONS - ["ar_internal_metadata"]
      raise "Unexpected objects: #{extras.join(', ')}" if extras.any?
      metadata = db.pool.internal_metadata
      if objects.include?("ar_internal_metadata")
        env = metadata[:environment]
        raise "Wrong Rails environment: #{env}" if env && env != Rails.env
      end

      case objects
      when []
        load_sql(db)
      when %w[ar_internal_metadata schema_migrations]
        db.execute("LOCK TABLE public.schema_migrations IN ACCESS EXCLUSIVE MODE")
        raise "Existing migrations found" unless db.select_value("SELECT count(*) FROM public.schema_migrations").zero?
        raise "Unexpected Step 1 metadata" unless db.columns("schema_migrations").map(&:name) == ["version"]
        # This table is empty and the source dump recreates it with the legacy unique index.
        db.execute("DROP TABLE public.schema_migrations")
        load_sql(db)
      else
        # A complete database must pass the same comparison. Never repair partial data automatically.
        raise "Unknown or incomplete database" unless objects.include?("schema_migrations")
      end

      verify!(db)
      yield if block_given?
      metadata.create_table_and_set_flags(Rails.env.to_s, OpenSSL::Digest::SHA1.hexdigest(SQL))
    end
  end

  def self.load_sql(db)
    # The original dump is plain SQL. Multi-statement execution stays on this transaction's connection.
    db.raw_connection.exec(SQL).clear
    db.execute("SET LOCAL search_path = public")
    db.schema_cache.clear!
  end
end
