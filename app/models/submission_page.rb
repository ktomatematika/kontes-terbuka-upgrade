# frozen_string_literal: true

# KTOM REVIEW 3.5.3 | Store long answers and pages
require 'marcel'

# == Schema Information
#
# Table name: submission_pages
#
#  id                      :integer          not null, primary key
#  page_number             :integer          not null
#  long_submission_id      :integer          not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  submission_file_name    :string
#  submission_content_type :string
#  submission_file_size    :integer
#  submission_updated_at   :datetime
#
# Indexes
#
#  index_submission_pages_on_page_number_and_long_submission_id  (page_number,long_submission_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (long_submission_id => long_submissions.id) ON DELETE => cascade
#
class SubmissionPage < ActiveRecord::Base
  # KTOM REVIEW 3.5.3
  # Associations
  belongs_to :long_submission

  # Attachments
  attr_reader :submission
  validates :page_number, numericality: { only_integer: true, greater_than: 0 }
  validates :submission_file_name, presence: true
  after_create :store_submission
  after_rollback :remove_submission, on: :create
  before_destroy { @stored_path = path }
  after_destroy_commit :remove_submission

  # KTOM REVIEW 3.5.3
  TYPES = {
    'application/pdf' => 'pdf', 'image/png' => 'png', 'image/jpeg' => 'jpg',
    'application/msword' => 'doc', 'application/zip' => 'zip',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document' => 'docx'
  }.freeze

  def submission=(upload)
    return unless upload.is_a?(ActionDispatch::Http::UploadedFile)

    @submission = upload
    type = Marcel::MimeType.for(upload.tempfile)
    return unless TYPES.key?(type)

    self.submission_content_type = type
    self.submission_file_name = File.basename(upload.original_filename)
    self.submission_file_size = upload.size
    self.submission_updated_at = Time.current
  end

  # KTOM REVIEW 3.5.3
  def path
    problem = long_submission.long_problem
    cid = problem.contest_id
    no = problem.problem_no
    uid = long_submission.user_contest_id
    extension = TYPES.fetch(submission_content_type)
    long_submission.location.join("kontes#{cid}_no#{no}_peserta#{uid}_hal#{page_number}.#{extension}")
  end

  # KTOM REVIEW 3.5.3
  private

  def store_submission
    target = path
    FileUtils.mkdir_p(target.dirname, mode: 0o700)
    File.open(target, 'wbx', 0o600) do |file|
      @stored_path = target
      submission.rewind
      IO.copy_stream(submission.tempfile, file)
    end
  end

  # KTOM REVIEW 3.5.3
  def remove_submission
    FileUtils.rm_f(@stored_path) if @stored_path
  end
end
