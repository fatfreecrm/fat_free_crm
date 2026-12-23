# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require File.expand_path('acceptance_helper.rb', __dir__)

feature 'Quick find', '
  In order to jump to a record from anywhere
  As a user
  I want to search the entity type I picked for the text I typed
' do
  before :each do
    do_login_if_not_already(first_name: "Bill", last_name: "Murray")
    create(:account, name: "Dolphin Manufacturer")
    create(:account, name: "Toast Bakery")
    create(:contact, first_name: "Dolphin", last_name: "Trainer")
    create(:contact, first_name: "Testy", last_name: "McTest")
  end

  scenario 'should only list records that match the typed text', :js do
    open_quick_find('Accounts')
    fill_in 'auto_complete_query', with: 'dolph'

    expect(page).to have_css('.ui-autocomplete a', text: 'Dolphin Manufacturer')
    expect(page).to have_no_css('.ui-autocomplete a', text: 'Toast Bakery')
  end

  scenario 'should refresh the results when choosing another entity type', :js do
    open_quick_find('Accounts')
    fill_in 'auto_complete_query', with: 'dolph'
    expect(page).to have_css('.ui-autocomplete a', text: 'Dolphin Manufacturer')

    within('#jumpbox_menu') { click_link 'Contacts' }

    expect(page).to have_css('.ui-autocomplete a', text: 'Dolphin Trainer')
    expect(page).to have_no_css('.ui-autocomplete a', text: 'Dolphin Manufacturer')
    expect(page).to have_no_css('.ui-autocomplete a', text: 'Testy McTest')
    expect(page).to have_field('auto_complete_query', with: 'dolph')
  end

  scenario 'should not search when choosing another entity type with nothing typed', :js do
    open_quick_find('Accounts')

    within('#jumpbox_menu') { click_link 'Contacts' }

    wait_for_ajax
    expect(page).to have_css('#jumpbox_menu a.selected', text: 'Contacts')
    expect(page).to have_no_css('.ui-autocomplete a')
  end

  def open_quick_find(entity_type)
    visit accounts_page
    click_link 'Quick find'
    within('#jumpbox_menu') { click_link entity_type }
  end
end
