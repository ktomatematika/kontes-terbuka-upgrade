# frozen_string_literal: true

# == Schema Information
#
# Table name: about_users
#
#  id                 :integer          not null, primary key
#  user_id            :integer
#  name               :string
#  description        :text
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  image_file_name    :string
#  image_content_type :string
#  image_file_size    :bigint(8)
#  image_updated_at   :datetime
#  is_alumni          :boolean
#
# KTOM REVIEW 3.9.1 | Manage committee portraits
require 'open3'

class AboutUser < ActiveRecord::Base
  # Associations
  belongs_to :user
  include PrivateFiles
  # Validations
  validates :name, :description, presence: true

  # KTOM REVIEW 3.9.1
  # Legacy profiles keep their private original. Only a regenerated thumbnail is public.
  def thumbnail
    original = file_path(:image)
    return unless original && image_updated_at

    original.dirname.parent.join('small', "#{image_updated_at.to_i}-#{image_updated_at.usec}.png")
  end

  def update_image!(upload)
    @old_thumbnail = thumbnail
    store_file(:image, upload, %w[image/png image/jpeg])
    build_thumbnail!
  end

  private def build_thumbnail!
    tools = ENV.fetch('KTOM_TOOLS', File.join(Dir.home, 'codex-ws'))
    python = File.join(tools, 'browser-51/runtime/venv/bin/python')
    png, _, result = Open3.capture3(python, '-I', Rails.root.join('bin/profile-thumbnail').to_s,
                                    image_content_type.delete_prefix('image/'),
                                    stdin_data: file_path(:image).binread, binmode: true)
    raise PrivateFiles::Invalid unless result.success? && png.start_with?("\x89PNG".b)

    FileUtils.mkdir_p(thumbnail.dirname, mode: 0o700)
    File.open(thumbnail, 'wb', 0o600) { |f| f.write(png) }
    @new_thumbnail = thumbnail
  end

  after_rollback { FileUtils.rm_f(@new_thumbnail) if @new_thumbnail }
  after_commit do
    FileUtils.rm_f(@old_thumbnail) if @old_thumbnail && @new_thumbnail && @old_thumbnail != @new_thumbnail
    @old_thumbnail = @new_thumbnail = nil
  end
  after_destroy_commit { FileUtils.rm_f(thumbnail) if thumbnail }

end
