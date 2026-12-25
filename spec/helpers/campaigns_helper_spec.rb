# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require File.expand_path(File.dirname(__FILE__) + '/../spec_helper')

describe CampaignsHelper do
  # Delete this example and add some real ones or delete this file
  it "should be included in the object returned by #helper" do
    included_modules = (class << helper; self; end).send :included_modules
    expect(included_modules).to include(CampaignsHelper)
  end

  describe "#performance" do
    it "keeps the decimal of the difference between whole numbers" do
      expect(helper.performance(250, 300)).to eq('<span class="warn">(-16.7%)</span>')
      expect(helper.performance(350, 300)).to eq('<span class="cool">(+16.7%)</span>')
    end

    it "is empty without a target or an actual value" do
      expect(helper.performance(3, nil)).to eq("")
      expect(helper.performance(3, 0)).to eq("")
      expect(helper.performance(nil, 3)).to eq("")
      expect(helper.performance(0, 3)).to eq("")
    end
  end
end
