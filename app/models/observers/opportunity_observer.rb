# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
class OpportunityObserver < ActiveRecord::Observer
  observe :opportunity

  @@opportunities = {}

  def after_create(item)
    update_campaign_revenue(item.campaign, won_revenue(item))
  end

  def before_update(item)
    @@opportunities[item.id] = Opportunity.find(item.id).freeze
  end

  def after_update(item)
    original = @@opportunities.delete(item.id)
    if original
      move_campaign_opportunities_count(original, item)
      move_campaign_revenue(original, item)

      if original.stage != "won" && item.stage == "won"
        item.update_attribute(:probability, 100) # Set probability to 100% if won
        log_activity(item, :won)
      elsif original.stage != "lost" && item.stage == "lost"
        item.update_attribute(:probability, 0) # Set probability to 0% if lost
      end
    end
  end

  def after_destroy(item)
    update_campaign_revenue(item.campaign, -won_revenue(item))
  end

  private

  def log_activity(item, event)
    item.send(item.class.versions_association_name).create(event: event, whodunnit: PaperTrail.request.whodunnit)
  end

  # The counts for created and deleted opportunities are kept by the Opportunity model.
  def move_campaign_opportunities_count(original, item)
    return if original.campaign_id == item.campaign_id

    Campaign.decrement_counter(:opportunities_count, original.campaign_id) if original.campaign_id
    Campaign.increment_counter(:opportunities_count, item.campaign_id) if item.campaign_id
  end

  # What the opportunity adds to the actual revenue of its campaign.
  def won_revenue(opportunity)
    opportunity.stage == "won" ? opportunity.amount.to_f - opportunity.discount.to_f : 0
  end

  # Replace what the original opportunity added to its campaign with what the updated one adds.
  def move_campaign_revenue(original, item)
    if original.campaign_id == item.campaign_id
      update_campaign_revenue(item.campaign, won_revenue(item) - won_revenue(original))
    else
      update_campaign_revenue(original.campaign, -won_revenue(original))
      update_campaign_revenue(item.campaign, won_revenue(item))
    end
  end

  def update_campaign_revenue(campaign, revenue)
    return if campaign.nil? || revenue.zero?

    campaign.update_attribute(:revenue, campaign.revenue.to_f + revenue)
  end

  ActiveSupport.run_load_hooks(:fat_free_crm_opportunity_observer, self)
end
