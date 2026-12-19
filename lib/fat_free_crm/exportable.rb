# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
module FatFreeCRM
  module Exportable
    def self.included(base)
      base.extend(ClassMethods)
    end

    module ClassMethods
      def exportable(options = {})
        if options.key?(:extra_columns)
          @exportable_extra_columns =
            case options[:extra_columns]
            when Hash
              options[:extra_columns].transform_keys(&:to_s).transform_values(&:to_s)
            else
              Array(options[:extra_columns]).map(&:to_s)
            end
        end

        unless included_modules.include?(InstanceMethods)
          include InstanceMethods
          extend SingletonMethods
        end
      end

      def exportable_extra_columns
        @exportable_extra_columns || []
      end
    end

    module InstanceMethods
      def user_id_full_name
        user = self.user
        user ? user.full_name : ''
      end

      def self.included(base)
        if base.instance_methods.include?(:assignee) || base.instance_methods.include?('assignee')
          define_method :assigned_to_full_name do
            user = assignee
            user ? user.full_name : ''
          end
        end

        if base.instance_methods.include?(:completor) || base.instance_methods.include?('completor')
          define_method :completed_by_full_name do
            user = completor
            user ? user.full_name : ''
          end
        end

        if base.instance_methods.include?(:account) || base.instance_methods.include?('account')
          define_method :account_full_name do
            account = self.account
            account ? account.name : ''
          end
        end
      end
    end

    module SingletonMethods
    end
  end
end

ActiveRecord::Base.include FatFreeCRM::Exportable
