# frozen_string_literal: true

require File.expand_path(File.dirname(__FILE__) + '/../spec_helper')

describe "asset precompile list" do
  it "includes the datepicker files referenced by a name built at render time" do
    dir = Rails.root.join("vendor/assets/javascripts/jquery_ui_datepicker")
    expected = dir.children.map { |file| "jquery_ui_datepicker/#{file}" }

    expect(Rails.application.config.assets.precompile).to include(*expected)
  end
end
