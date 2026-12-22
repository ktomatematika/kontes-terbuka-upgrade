# frozen_string_literal: true

require 'ostruct'

Social = JSON.parse(File.read(Rails.root.join('app/assets/social.json')),
                    object_class: OpenStruct)
