# frozen_string_literal: true

Rails.application.config.filter_parameters += %i[password auth_token verification salt]
