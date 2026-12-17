# frozen_string_literal: true

# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
require "csv"

module FatFreeCRM
  class ExportCSV
    # CSV export. Based on to_csv Rails plugin by Ary Djmal
    # https://github.com/arydjmal/to_csv
    #----------------------------------------------------------------------------
    def self.from_array(items = [])
      return '' if items.empty?

      # Infer column types from the first item in the array
      klass = items.first.class
      columns = klass.columns.map(&:name).reject { |column| column =~ /password|token/ }
      if klass.respond_to?(:exportable_extra_columns)
        extra_columns = klass.exportable_extra_columns
        entries = extra_columns.is_a?(Hash) ? extra_columns : extra_columns.map { |column| [column, nil] }
        entries.each do |column, anchor|
          position = anchor && columns.index(anchor)
          position ? columns.insert(position + 1, column) : columns << column
        end
      end
      columns << 'tags' if klass.taggable?
      CSV.generate do |csv|
        csv << columns.map { |column| klass.human_attribute_name(column) }
        items.each do |item|
          csv << columns.map do |column|
            if column == 'tags'
              item.tags.join(' ')
            elsif item.respond_to?("#{column}_full_name")
              # Associations such as user_id/assigned_to/completed_by are exported
              # as the same readable name used by the XLS/ATOM exports.
              item.send("#{column}_full_name")
            else
              item.send(column)
            end
          end
        end
      end
    end
  end
end
