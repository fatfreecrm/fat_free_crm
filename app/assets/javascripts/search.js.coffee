# Copyright (c) 2008-2013 Michael Dvorkin and contributors.
#
# Fat Free CRM is freely distributable under the terms of MIT license.
# See MIT-LICENSE file or http://www.opensource.org/licenses/mit-license.php
#------------------------------------------------------------------------------
(($) ->

  # ransack_ui 3.0 ships JavaScript written for select2 v3, while this app runs
  # select2 v4. These compatibility patches keep the advanced search widgets
  # working on v4:
  #
  # * restore the `s2id_<element id>` container ids that ransack_ui looks up
  #   before destroying or rebuilding a value widget
  # * let select2's `inputData` compatibility adapter delegate to the AJAX
  #   adapter, so association autocompletes actually query the server
  # * send the search term (not the whole select2 params object) and read the
  #   `{results: [...]}` JSON returned by fat_free_crm's auto_complete actions
  # * read multiple values from the input itself, since select2 v4 `change`
  #   events no longer carry select2 v3's `val` payload

  restore_select2_container_ids = ->
    return unless $.fn.select2?.amd?.require
    Select2 = $.fn.select2.amd.require('select2/core')
    render = Select2.prototype.render
    Select2.prototype.render = ->
      $container = render.call(this)
      element_id = this.$element.attr('id')
      $container.attr('id', "s2id_#{element_id}") if element_id
      $container

  # ransack_ui calls `.select2('data').first()`, which select2 v4 no longer
  # provides (v4 always returns a plain array).
  allow_data_array_first = ->
    return unless $.fn.select2?.amd?.require
    Select2 = $.fn.select2.amd.require('select2/core')
    data = Select2.prototype.data
    Select2.prototype.data = ->
      result = data.apply(this, arguments)
      if $.isArray(result) and not result.first?
        Object.defineProperty(result, 'first', value: -> this[0])
      result

  delegate_ajax_to_input_compat = ->
    return unless $.fn.select2?.amd?.require
    InputData = $.fn.select2.amd.require('select2/compat/inputData')
    original_current = InputData.prototype.current
    original_select = InputData.prototype.select
    original_unselect = InputData.prototype.unselect
    original_query = InputData.prototype.query

    uses_ajax = (adapter) -> adapter.options.get('ajax')?

    InputData.prototype.current = (decorated, callback) ->
      return original_current.call(this, decorated, callback) unless uses_ajax(this)

      adapter = this
      return callback(adapter._ajax_items) if adapter._ajax_items?

      initialized = false
      decorated.call this, (data) ->
        initialized = true
        adapter._ajax_items = data ? []
        callback(adapter._ajax_items)

      # initSelection does not call back when there is nothing to preselect
      callback(adapter._ajax_items = []) unless initialized

    InputData.prototype.query = (decorated, params, callback) ->
      return original_query.call(this, decorated, params, callback) unless uses_ajax(this)
      decorated.call(this, params, callback)

    InputData.prototype.select = (decorated, data) ->
      unless uses_ajax(this)
        # Avoid a leading separator when a multiple input has no value yet
        if @options.get('multiple') and @$element.val() is ''
          @$element.val(String(data.id))
          @$element.trigger('input').trigger('change')
          return
        return original_select.call(this, decorated, data)

      item =
        id: String(data.id)
        text: data.text ? String(data.id)
        selected: true

      items =
        if @options.get('multiple')
          (@_ajax_items ? []).concat([item])
        else
          [item]

      @_ajax_items = items
      @$element.val((choice.id for choice in items).join(','))
      @$element.trigger('input').trigger('change')

    InputData.prototype.unselect = (decorated, data) ->
      return original_unselect.call(this, decorated, data) unless uses_ajax(this)

      items = (@_ajax_items ? []).filter (choice) -> String(choice.id) isnt String(data.id)
      @_ajax_items = items
      @$element.val((choice.id for choice in items).join(','))
      @$element.trigger('input').trigger('change')

  # ransack_ui sometimes calls `select2('destroy')` twice on the same input
  # (the container lookup it caches is stale after the first destroy). On
  # select2 v3 that was harmless, but v4 throws when the instance is gone.
  make_select2_calls_safe = ->
    plugin = $.fn.select2
    return unless plugin?

    safe_select2 = (options) ->
      if typeof options is 'string'
        args = Array.prototype.slice.call(arguments, 1)
        result = undefined
        for element in this
          instance = $.data(element, 'select2')
          result = instance[options].apply(instance, args) if instance?
        return this if options in ['open', 'close', 'destroy']
        return result

      plugin.apply(this, arguments)

    safe_select2.amd = plugin.amd
    safe_select2.defaults = plugin.defaults
    $.fn.select2 = safe_select2

  # ransack_ui rebuilds the predicate <select> when an attribute is chosen, but
  # leaves it unselected when there was no previous predicate value. On select2
  # v4 that renders as a blank dropdown, and submitting the form without a
  # predicate silently drops the condition (ransack ignores it). Select the
  # first supported predicate so the chosen field is actually filtered.
  ensure_default_predicate = ->
    return unless $.ransack?.ransack_search_form?
    widget = $.ransack.ransack_search_form.prototype
    attribute_changed = widget.attribute_changed
    widget.attribute_changed = (e, initialize = false) ->
      result = attribute_changed.call(this, e, initialize)
      target = $(e.currentTarget)
      base_id = target.attr('id').slice(0, -8)
      predicate_select = @element.find("select##{base_id}p")
      unless predicate_select.val()
        first_option = predicate_select.find('option').first()
        if first_option.length
          predicate_select.val(first_option.val())
          predicate_select.trigger('change')
      result

  ransack_select2_v4 = ->
    return unless $.ransack?.ransack_search_form?
    widget = $.ransack.ransack_search_form.prototype

    widget.setup_select2_association = (query_input, selected_attribute, multiple = false) ->
      selected_attribute_val = selected_attribute.val()

      query_input.select2
        placeholder: "Search #{selected_attribute.data('ajax--entity')}"
        minimumInputLength: 1
        allowClear: true
        multiple: multiple
        ajax:
          url: selected_attribute.data('ajax--url')
          dataType: 'json'
          type: selected_attribute.data('ajax--type')
          data: (params) ->
            obj = {}
            obj[selected_attribute.data('ajax--key')] = params.term
            obj
          processResults: (data) ->
            results = if $.isArray(data) then data else (data?.results ? [])
            { results: results }
        initSelection: (element, callback) ->
          data = []
          unless element.val().trim() == ""
            $(element.val().split(",")).each (i, val) ->
              label = Ransack.value_field_labels[selected_attribute_val]?[val]
              if label
                data.push {id: val, text: label}
              else
                data.push {id: val, text: val}
          if data.length
            callback(multiple and data or data[0])
          else
            # If no label could be found, clear value
            element.val('')

      # Remember labels of picked items, so values can be displayed later
      query_input.off('select2:select.ransack_label')
      query_input.on 'select2:select.ransack_label', (event) ->
        item = event.params?.data
        return unless item?
        Ransack.value_field_labels[selected_attribute_val] ||= {}
        Ransack.value_field_labels[selected_attribute_val][item.id] = item.text

    widget.setup_multi_query_input = (predicate_el, query_input, multi_id, selected_attribute) ->
      base_name = predicate_el.attr('name').slice(0, -3) + '[v]'
      base_id = predicate_el.attr('id').slice(0, -1)
      width = query_input.width() * 2
      width = 200 if width < 10
      query_input.after(
        $('<input class="ransack_query_multi" id="' + multi_id + '" ' +
          'style="width:' + width + 'px;" ' +
          'data-base-name="' + base_name + '" />'))

      query_select2 = @element.find("#s2id_#{base_id}v_0_value")

      # Fetch all existing values
      inputs = @element.find('input[name^="' + base_name + '"]')
      values = $.map inputs, (el) -> el.value
      # Hide all query inputs
      inputs.hide()

      if $.fn.select2?
        multi_query = @element.find('#' + multi_id)

        # Set existing values before initializing select2, so initSelection can
        # read them and render the current selections.
        multi_query.val(values)

        # Handle association columns with AJAX autocomplete
        if selected_attribute.data('ajax--url')
          selected = query_input.select2('data')
          if query_select2.length and selected?.length
            first = selected[0]
            Ransack.value_field_labels[selected_attribute.val()] ||= {}
            Ransack.value_field_labels[selected_attribute.val()][first.id] = first.text

          @setup_select2_association(multi_query, selected_attribute, true)

        else if selected_attribute.data('select-options')
          # Setup Select2 with fixed multiple options
          @setup_select2_options(multi_query, selected_attribute, true)

        else
          # Setup Select2 with tagging support (can create options)
          multi_query.select2
            data: [], tags: true
            tokenSeparators: [',']
            language:
              noMatches: (t) ->
                "Add a search term"

    widget.multi_query_changed = (event) ->
      target = $(event.currentTarget)
      base_name = target.data('base-name')
      inputs = @element.find('input[name^="' + base_name + '"]')
      values = (target.val() ? '').split(',').filter (value) -> value isnt ''

      # Set the original query input to the first value before shifting inputs and values
      $(inputs[0]).val(values[0] ? '')

      # Rebuild extra inputs for the remaining values
      inputs.slice(1).remove()
      $.each values.slice(1), (index, value) =>
        @add_query_input(target, base_name, index + 1, value)

  restore_select2_container_ids()
  allow_data_array_first()
  delegate_ajax_to_input_compat()
  ransack_select2_v4()
  ensure_default_predicate()
  make_select2_calls_safe()

  $ ->
    $("#advanced_search").ransack_search_form()

    # For basic search, remove placeholder text on focus, restore on blur
    $('#query').focusin (e) ->
      $(this).data('placeholder', $(this).attr('placeholder')).attr('placeholder', '')
    $('#query').focusout (e) ->
      $(this).attr('placeholder', $(this).data('placeholder'))

    $(document).ajaxComplete ->
      if $('.ransack_search').length
        $("#loading").hide()
        $("#advanced_search").css('opacity', 1)

    # Search tabs
    # -----------------------------------------------------
    $(document).on 'click', '#search .tabs a', ->
      search_form = $(this).data('search-form')
      # Hide all
      $('#search .search_form').hide()
      $('#search .tabs li a').removeClass('active')
      # Show selected
      $('#' + search_form).show()
      $('a[data-search-form=' + search_form + ']').addClass('active')
      # Run search for current query
      switch search_form
        when 'basic_search'
          query_input = $('#basic_search input#query')
          if !query_input.is('.defaultTextActive')
            value = query_input.val()
          else
            value = ""
          crm.search(value, window.controller)

        when 'advanced_search'
          $('#advanced_search form input:submit').submit()

      return

    # Update URL in browser #434
    $(document).on 'click', '#advanced_search form input:submit', ->
      # history.pushState(stateObj, title, url)
      history.pushState("","",window.location.pathname + '?' + $('form.ransack_search').serialize())
      return

) jQuery
