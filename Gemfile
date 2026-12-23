# frozen_string_literal: true

# KTOM REVIEW 2.1.1 | Select Ruby, Rails, PostgreSQL and Puma (.ruby-version and Gemfile.lock pin the exact versions)
source 'https://rubygems.org'
git_source(:github) { |name| "https://github.com/#{name}.git" }

### BASICS

# Ruby version
ruby '~> 3.4.0'
# Rails version
gem 'rails', '~> 8.1.0'
# Use postgres as database
gem 'pg', '~> 1.5'
gem 'puma', '~> 7.0'

### END BASICS

# KTOM REVIEW 2.1.2 | Keep the original asset and template stack
### VIEWS, ASSETS, FRONTEND STUFF

# HAML makes your life easier
gem 'haml-rails', '~> 3.0'
# Use SCSS for stylesheets
gem 'sassc-rails', '~> 2.1'
# Use jQuery
gem 'jquery-rails', '~> 4.6'
# Use Bootstrap, the CSS framework (getbootstrap.com)
gem 'bootstrap-sass', '~> 3.4.1'
# Markdown parser
gem 'redcarpet', '~> 3.6'
# Sprockets
gem 'sprockets-rails', '~> 3.5'

### END ASSETS

# KTOM REVIEW 2.1.3 | Keep pagination, roles and password checks
### UTILITIES

# Add pagination
gem 'will_paginate', '~> 4.0'
gem 'csv', '~> 3.3'
gem 'ostruct', '~> 0.6', require: false

### END UTILITIES

### SECURITY

# Adds roles
gem 'rolify', '~> 6.0'
# Adds privileges
gem 'cancancan', '~> 3.6'
# Adds hashes for passwords.
gem 'bcrypt', '~> 3.1'

### END SECURITY
