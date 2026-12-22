# KTOM REVIEW 3.9.3 | Inspect legacy records
# Read-only report for an isolated, sanitized copy of the original public tree.
# Never load YAML from PaperTrail or DelayedJob.
class LegacyReview
  class Version < ActiveRecord::Base
    self.table_name = 'versions'
  end

  def initialize(root)
    @root = Pathname(root).realpath
    @items = []
  end

  def report
    @items = []
    Contest.find_each do |contest|
      %i[problem_pdf problem_tex marking_scheme].each { |field| inspect_file(contest, field) }
    end
    LongProblem.find_each { |problem| inspect_file(problem, :report) }
    AboutUser.find_each { |profile| inspect_file(profile, :image) }
    SubmissionPage.find_each { |page| inspect_file(page, :submission) }
    { versions: Version.group(:item_type, :event).count, legacy_jobs: queues,
      files: @items, counts: @items.map { |item| item[:status] }.tally }
  end

  private

  def queues
    counts = Hash.new(0)
    ContestJob.group(:queue).count.each do |queue, count|
      next if queue.to_s.start_with?(ContestJob::PREFIX)

      kind = case queue
             when /\Acontest_\d+\z/ then 'contest'
             when 'destroy_if_unverified', 'send_verify_email' then 'account'
             else 'unclassified'
             end
      counts[kind] += count
    end
    counts
  end

  def inspect_file(record, field)
    name = record["#{field}_file_name"]
    return if name.blank?

    item = { record: record.class.name, id: record.id, field: field, status: 'unsupported' }
    @items << item
    path = field == :submission ? record.path : record.file_path(field)
    return unless path

    relative = path.relative_path_from(PrivateFiles.root)
    expected = @root.join(relative)
    legacy = if field == :image
               expected.dirname.join(File.basename(name))
             else
               expected.sub_ext(File.extname(name))
             end
    candidates = [expected, legacy].uniq.select { |p| p.file? && p.realpath.to_s.start_with?("#{@root}/") }
    item[:status] = 'missing' if candidates.empty?
    item[:status] = 'ambiguous' if candidates.length > 1
    return unless candidates.one?

    file = candidates.first
    item[:status] = file == expected ? 'matched' : 'rename'
    item[:target] = relative.to_s
    item[:bytes] = file.size
    item[:sha256] = Digest::SHA256.file(file).hexdigest
    size = record["#{field}_file_size"]
    item[:status] = 'size mismatch' if size && size != file.size
  rescue KeyError
    # Unknown submission MIME type. Keep the unsupported status.
    nil
  end
end
