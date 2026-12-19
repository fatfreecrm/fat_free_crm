# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require 'spec_helper'
require 'csv'

describe FatFreeCRM::Exportable do
  describe "extra columns" do
    it "registers the opportunity account column anchored after assigned_to" do
      expect(Opportunity.exportable_extra_columns).to eq("account" => "assigned_to")
    end

    it "inserts the account column right after assigned_to in the opportunities CSV header" do
      opportunity = create(:opportunity, account: create(:account, name: "Acme"))
      headers = CSV.parse(FatFreeCRM::ExportCSV.from_array([opportunity])).first

      expect(headers).to include("Account")
      expect(headers.index("Account")).to eq(headers.index("Assigned to") + 1)
    end

    it "renders the account name instead of the raw Account object in the opportunities CSV" do
      opportunity = create(:opportunity, account: create(:account, name: "Acme"))
      rows = CSV.parse(FatFreeCRM::ExportCSV.from_array([opportunity]))
      headers = rows.first

      expect(rows.second[headers.index("Account")]).to eq("Acme")
    end
  end

  describe "#account_full_name" do
    it "returns the account name when the opportunity has an account" do
      opportunity = create(:opportunity, account: create(:account, name: "Acme"))

      expect(opportunity.account_full_name).to eq("Acme")
    end

    it "returns an empty string when the opportunity has no account" do
      expect(create(:opportunity, account: nil).account_full_name).to eq("")
    end
  end
end
