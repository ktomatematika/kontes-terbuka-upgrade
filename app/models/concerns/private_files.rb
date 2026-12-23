# KTOM REVIEW 3.7.1 | Store contest files privately
require 'marcel'

# Keep legacy filenames below an environment-specific private root.
module PrivateFiles
  extend ActiveSupport::Concern

  def self.root
    Rails.configuration.x.ktom_storage || Rails.root.join('storage', Rails.env)
  end

  class Invalid < StandardError; end

  TYPES = { 'application/pdf' => 'pdf', 'image/jpeg' => 'jpg', 'image/png' => 'png',
            'text/x-tex' => 'tex', 'application/zip' => 'zip' }.freeze

  included do
    after_rollback :restore_files
    after_commit :finish_files
    before_destroy :remember_files
    after_destroy_commit :delete_files
  end

  def store_file(field, upload, allowed)
    raise Invalid unless upload.is_a?(ActionDispatch::Http::UploadedFile)
    raise Invalid unless upload.size.between?(1, 16.megabytes)

    type = Marcel::MimeType.for(upload.tempfile)
    raise Invalid unless allowed.include?(type)

    upload.rewind
    write_file(field, upload.original_filename, type, upload.read)
  end

  def write_file(field, name, type, data)
    old = file_path(field)
    previous = old if old&.file?
    update!("#{field}_file_name" => File.basename(name), "#{field}_content_type" => type,
            "#{field}_file_size" => data.bytesize, "#{field}_updated_at" => Time.current)
    path = file_path(field)
    FileUtils.mkdir_p(path.dirname, mode: 0o700)
    Tempfile.create('upload', path.dirname, binmode: true) do |file|
      file.write(data)
      file.close
      backup = previous && Pathname.new("#{previous}.#{SecureRandom.hex}.bak")
      File.rename(previous, backup) if backup
      (@changes_to_files ||= []) << [path, previous, backup]
      File.rename(file.path, path)
    end
  end

  def file_path(field)
    type = self["#{field}_content_type"]
    return unless TYPES.key?(type)

    base = PrivateFiles.root
    suffix = TYPES.fetch(type)
    case field
    when :problem_pdf, :problem_tex
      base.join('contest_files', 'problems', id.to_s, "soal.#{suffix}")
    when :marking_scheme
      base.join('contest_files', 'problems', id.to_s, "ms.#{suffix}")
    when :report
      base.join('contest_files', 'reports', contest_id.to_s, "lap#{contest_id}-#{problem_no}.#{suffix}")
    when :image
      base.join('system', 'about_users', 'images', *format('%09d', id).scan(/.../), 'original', "image.#{suffix}")
    end
  end

  private

  def restore_files
    Array(@changes_to_files).reverse_each do |path, previous, backup|
      FileUtils.rm_f(path)
      File.rename(backup, previous) if backup
    end
    @changes_to_files = []
  end

  def finish_files
    Array(@changes_to_files).each { |_, _, backup| FileUtils.rm_f(backup) if backup }
    @changes_to_files = []
  end

  def remember_files
    @paths = %i[problem_pdf problem_tex marking_scheme report image].filter_map do |field|
      file_path(field) if has_attribute?("#{field}_content_type")
    end
  end

  def delete_files
    @paths.each { |file| FileUtils.rm_f(file) }
  end
end
