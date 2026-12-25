# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require File.expand_path(File.dirname(__FILE__) + '/../../spec_helper')

describe "campaigns/_metrics" do
  # The counters start empty and follow the leads and opportunities that are added.
  def metrics(leads:, opportunities:)
    campaign = create(:campaign, leads_count: nil, opportunities_count: nil, target_conversion: nil)
    create_list(:lead, leads, campaign: campaign)
    create_list(:opportunity, opportunities, campaign: campaign)
    render "campaigns/metrics", campaign: campaign.reload
    view.strip_tags(rendered).squish
  end

  it "shows the conversion rounded to one decimal" do
    expect(metrics(leads: 3, opportunities: 2)).to end_with("3 leads | 2 opportunities | 66.7% conversion")
  end

  it "shows a conversion below 1%" do
    expect(metrics(leads: 125, opportunities: 1)).to end_with("125 leads | 1 opportunity | 0.8% conversion")
  end

  it "leaves the conversion out when there are no leads" do
    expect(metrics(leads: 0, opportunities: 2)).to end_with("0 leads | 2 opportunities")
  end
end
