# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require 'spec_helper'

describe "admin/fields/_form" do
  before do
    login_admin
    assign(:field, CustomField.new(field_group_id: create(:field_group).id, as: "string"))
  end

  it "renders the field type select with the select2 class and without a duplicated id" do
    render

    expect(rendered).to have_tag("select.select2[name='field[as]']")
    expect(rendered).not_to have_tag("select#field_as")
  end
end
