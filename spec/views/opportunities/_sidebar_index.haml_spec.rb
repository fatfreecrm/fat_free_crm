# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require File.expand_path(File.dirname(__FILE__) + '/../../spec_helper')

describe "opportunities/_sidebar_index" do
  include OpportunitiesHelper

  before do
    login
    assign :stage, Setting.unroll(:opportunity_stage)
    assign :opportunity_stage_total, Hash.new(0).merge(proposal: 2, all: 3)
  end

  it "should show the weighted amount of each stage and the open pipeline" do
    assign :opportunity_stage_weighted, Hash.new(0).merge(proposal: 450, won: 5000, open: 960)

    render
    expect(rendered).to have_css("span.weighted_amount", text: "$450")
    expect(rendered).to have_css("span.weighted_amount", text: "$5,000")
    expect(rendered).to include("$960")
  end

  it "should render without weighted amounts when they are not assigned" do
    render
    expect(rendered).to have_no_css("span.weighted_amount")
  end
end
