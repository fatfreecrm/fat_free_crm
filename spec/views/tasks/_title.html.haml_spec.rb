# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require 'spec_helper'

describe "tasks/_title" do
  before do
    login
    assign(:view, "pending")
  end

  it "renders the create task link as a Bootstrap button" do
    render

    expect(rendered).to have_tag("a.btn.btn-sm.btn-primary", text: I18n.t(:create_task))
  end
end
