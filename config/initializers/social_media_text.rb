# frozen_string_literal: true

# KTOM REVIEW 2.4.5 | Load dates and social text
require 'ostruct'

Social = JSON.parse(File.read(Rails.root.join('app/assets/social.json')),
                    object_class: OpenStruct)
