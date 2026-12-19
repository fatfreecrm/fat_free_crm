# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require 'spec_helper'
require 'csv'

describe FatFreeCRM::ExportCSV do
  describe ".from_array" do
    let(:user) { create(:user, first_name: "Ada", last_name: "Lovelace") }
    let(:lead) { create(:lead, user: user, assignee: user) }

    it "exports readable full names instead of ids for association columns" do
      rows = CSV.parse(described_class.from_array([lead]))
      headers = rows.first
      values = rows.second

      expect(values[headers.index("User")]).to eq("Ada Lovelace")
      expect(values[headers.index("Assigned to")]).to eq("Ada Lovelace")
    end
  end
end
