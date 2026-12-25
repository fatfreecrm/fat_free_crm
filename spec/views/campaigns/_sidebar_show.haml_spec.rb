# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require File.expand_path(File.dirname(__FILE__) + '/../../spec_helper')

describe "campaigns/_sidebar_show" do
  before { login }

  # The counters start empty and follow the leads and opportunities that are added.
  def actual_performance(leads:, opportunities:, **targets)
    campaign = create(:campaign, leads_count: nil, opportunities_count: nil, target_leads: nil, target_conversion: nil, **targets)
    create_list(:lead, leads, campaign: campaign)
    create_list(:opportunity, opportunities, campaign: campaign)
    assign(:campaign, campaign.reload)
    render
    view.strip_tags(rendered).squish[/Actual Performance.*/]
  end

  it "shows the conversion rounded to one decimal" do
    expect(actual_performance(leads: 3, opportunities: 2)).to include("66.7% Conversion:")
  end

  it "does not report a conversion that is exactly on target as below it" do
    expect(actual_performance(leads: 8, opportunities: 1, target_conversion: 12.5)).to include("12.5% Conversion: (+0.0%)")
  end

  it "compares a conversion below 1% with its target" do
    expect(actual_performance(leads: 125, opportunities: 1, target_conversion: 2)).to include("0.8% Conversion: (-60.0%)")
  end

  it "keeps the decimal of the difference from the target number of leads" do
    expect(actual_performance(leads: 5, opportunities: 0, target_leads: 6)).to include("5 Leads: (-16.7%)")
  end

  it "shows no conversion when there are no leads" do
    expect(actual_performance(leads: 0, opportunities: 2, target_conversion: 12.5)).to include("N/A Conversion: 2 Opportunities:")
  end
end
