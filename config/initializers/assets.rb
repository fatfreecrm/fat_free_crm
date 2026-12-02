# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# Version of your assets, change this if you want to expire all your assets.
Rails.application.config.assets.version = '1.0'

# Add additional assets to the asset load path.
# Rails.application.config.assets.paths << Emoji.images_path
# Add Yarn node_modules folder to the asset load path.
Rails.application.config.assets.paths << Rails.root.join('node_modules')

# Precompile additional assets.
# application.js, application.css, and all non-JS/CSS in the app/assets
# folder are already added.
Rails.application.config.assets.precompile += %w[print.css]

# Referenced by a name built at render time in layouts/application.html.haml, so Sprockets cannot see them.
datepicker_dir = Rails.root.join("vendor/assets/javascripts/jquery_ui_datepicker")
Rails.application.config.assets.precompile += datepicker_dir.children
                                                            .map { |file| "jquery_ui_datepicker/#{file}" }
