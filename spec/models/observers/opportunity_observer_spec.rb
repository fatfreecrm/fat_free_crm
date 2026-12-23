# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require 'spec_helper'

describe OpportunityObserver do
  # 500 of revenue is already there, to check that it is adjusted rather than overwritten.
  let(:campaign) { create(:campaign, revenue: 500, opportunities_count: 0) }
  let(:other_campaign) { create(:campaign, revenue: 70, opportunities_count: 0) }

  def create_opportunity(attributes = {})
    create(:opportunity, { campaign: campaign, stage: "won", amount: 1000, discount: 100, probability: 100 }.merge(attributes))
  end

  # Load the opportunity again, as a new request would.
  def update_opportunity(opportunity, attributes)
    Opportunity.find(opportunity.id).update!(attributes)
  end

  def revenue(campaign)
    campaign.reload.revenue.to_f
  end

  describe "campaign revenue" do
    it "follows the amount and discount of a won opportunity" do
      opportunity = create_opportunity
      expect(revenue(campaign)).to eq(1400) # 500 + (1000 - 100)

      update_opportunity(opportunity, amount: 5000)
      expect(revenue(campaign)).to eq(5400) # 500 + (5000 - 100)

      update_opportunity(opportunity, discount: 1500)
      expect(revenue(campaign)).to eq(4000) # 500 + (5000 - 1500)

      update_opportunity(opportunity, amount: nil, discount: nil)
      expect(revenue(campaign)).to eq(500)
    end

    it "is counted once when the amount changes as the opportunity is won" do
      opportunity = create_opportunity(stage: "negotiation", probability: 80)
      expect(revenue(campaign)).to eq(500)

      update_opportunity(opportunity, stage: "won", amount: 2000)
      expect(revenue(campaign)).to eq(2400) # 500 + (2000 - 100)
    end

    it "takes back the original amount when the opportunity is no longer won" do
      opportunity = create_opportunity

      update_opportunity(opportunity, stage: "negotiation", amount: 9000)
      expect(revenue(campaign)).to eq(500)
    end

    it "moves with a won opportunity to another campaign" do
      opportunity = create_opportunity

      update_opportunity(opportunity, campaign_id: other_campaign.id, amount: 3000)
      expect(revenue(campaign)).to eq(500)
      expect(revenue(other_campaign)).to eq(2970) # 70 + (3000 - 100)
    end

    it "is taken back when a won opportunity is discarded from the campaign, and added when attached" do
      opportunity = create_opportunity

      campaign.reload.discard!(Opportunity.find(opportunity.id))
      expect(revenue(campaign)).to eq(500)

      other_campaign.attach!(Opportunity.find(opportunity.id))
      expect(revenue(other_campaign)).to eq(970) # 70 + (1000 - 100)
    end

    it "is taken back when a won opportunity is deleted" do
      opportunity = create_opportunity

      Opportunity.find(opportunity.id).destroy
      expect(revenue(campaign)).to eq(500)
    end

    it "ignores opportunities that are not won" do
      opportunity = create_opportunity(stage: "negotiation")
      update_opportunity(opportunity, amount: 5000)
      update_opportunity(opportunity, campaign_id: other_campaign.id)
      update_opportunity(opportunity, stage: "lost")
      Opportunity.find(opportunity.id).destroy

      expect(revenue(campaign)).to eq(500)
      expect(revenue(other_campaign)).to eq(70)
    end

    it "does not touch the campaign when an unrelated attribute changes" do
      opportunity = create_opportunity

      expect { update_opportunity(opportunity, name: "Renamed") }.not_to(change { campaign.reload.attributes })
      expect(revenue(campaign)).to eq(1400)
    end
  end

  describe "campaign opportunities count" do
    def count(campaign)
      campaign.reload.opportunities_count
    end

    it "moves with an opportunity to another campaign" do
      create_opportunity
      opportunity = create_opportunity(stage: "negotiation")
      expect(count(campaign)).to eq(2)

      update_opportunity(opportunity, campaign_id: other_campaign.id)
      expect(count(campaign)).to eq(1)
      expect(count(other_campaign)).to eq(1)

      update_opportunity(opportunity, campaign_id: nil)
      expect(count(campaign)).to eq(1)
      expect(count(other_campaign)).to eq(0)

      update_opportunity(opportunity, campaign_id: campaign.id)
      expect(count(campaign)).to eq(2)
    end

    it "is adjusted once when an opportunity is attached from another campaign, won and discarded" do
      opportunity = create_opportunity(stage: "negotiation")

      other_campaign.attach!(Opportunity.find(opportunity.id))
      expect(count(campaign)).to eq(0)
      expect(count(other_campaign)).to eq(1)

      update_opportunity(opportunity, stage: "won")
      expect(count(other_campaign)).to eq(1)

      other_campaign.discard!(Opportunity.find(opportunity.id))
      expect(count(other_campaign)).to eq(0)
    end
  end

  describe "probability" do
    it "is set to 0 when a won opportunity is lost" do
      opportunity = create_opportunity

      update_opportunity(opportunity, stage: "lost")
      expect(opportunity.reload.probability).to eq(0)
      expect(revenue(campaign)).to eq(500)
    end
  end
end
