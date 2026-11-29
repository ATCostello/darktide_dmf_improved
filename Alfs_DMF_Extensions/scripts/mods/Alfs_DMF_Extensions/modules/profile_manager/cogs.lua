local mod = get_mod("Alfs_DMF_Extensions")

local UIWidget = require("scripts/managers/ui/ui_widget")

local Core = mod._profile_core
local Constants = mod._profile_constants
local Styles = mod._profile_panel_styles

local Cogs = mod._profile_cogs or {}
mod._profile_cogs = Cogs

local mod_cog_tooltip_text
local global_cog_tooltip_text

local function get_mod_cog_tooltip()
	if not mod_cog_tooltip_text then
		mod_cog_tooltip_text = mod:localize("profile_manager_tooltip")
	end

	return mod_cog_tooltip_text
end

local function get_global_cog_tooltip()
	if not global_cog_tooltip_text then
		global_cog_tooltip_text = mod:localize("profile_manager_global_tooltip")
	end

	return global_cog_tooltip_text
end

local function cog_pass_template(size)
	return {
		{
			pass_type = "hotspot",
			content_id = "hotspot",
			content = { use_is_focused = true },
		},
		{
			pass_type = "texture",
			style_id = "icon",
			value = Constants.COG_MATERIAL,
			style = {
				color = Styles.copy_color(Constants.COLORS.normal),
				offset = { 0, 0, 2 },
				size = size,
			},
			change_function = function(content, style)
				local hotspot = content.hotspot
				local highlighted = hotspot and (hotspot.is_hover or hotspot.is_focused)

				Styles.set_color(style.color, highlighted and Constants.COLORS.hover or Constants.COLORS.normal)
			end,
		},
	}
end

local function add_global_cog_definitions(definitions)
	if definitions._alfs_global_profile_cog then
		return
	end

	definitions._alfs_global_profile_cog = true

	local size = { Constants.COG_SIZE, Constants.COG_SIZE }

	definitions.scenegraph_definition[Constants.GLOBAL_COG_ID] = {
		parent = "title_divider",
		horizontal_alignment = "left",
		vertical_alignment = "bottom",
		size = size,
		position = { 340, Constants.GLOBAL_COG_Y, 2 },
	}

	definitions.widget_definitions[Constants.GLOBAL_COG_ID] =
		UIWidget.create_definition(cog_pass_template(size), Constants.GLOBAL_COG_ID, {
			visible = true,
			tooltip_text = get_global_cog_tooltip(),
		}, size)
end

local function add_mod_cog_definitions(definitions)
	if definitions.scenegraph_definition[Constants.MOD_COG_ID] then
		return
	end

	local size = { Constants.COG_SIZE, Constants.COG_SIZE }

	definitions.scenegraph_definition[Constants.MOD_COG_ID] = {
		parent = "panel",
		horizontal_alignment = "left",
		vertical_alignment = "top",
		size = size,
		position = { 0, Constants.COG_Y, 4 },
	}

	definitions.widget_definitions[Constants.MOD_COG_ID] =
		UIWidget.create_definition(cog_pass_template(size), Constants.MOD_COG_ID, {
			visible = false,
			tooltip_text = get_mod_cog_tooltip(),
		}, size)
end

local function is_options_header(self)
	local cached = self._alfs_is_options_header

	if cached ~= nil then
		return cached
	end

	local class_table = getmetatable(self)

	return class_table and class_table.__class_name == "ViewElementOptionsHeader"
end

local function mod_cog_content(self)
	local widget = self and self._widgets_by_name and self._widgets_by_name[Constants.MOD_COG_ID]

	return widget and widget.content or nil
end

local function sync_mod_cog(self)
	local content = mod_cog_content(self)

	if not content then
		return nil, nil
	end

	local category_entry = self._category_entry
	local mod_name = category_entry and category_entry.mod_name
	local cached_name = self._alfs_cog_mod_name

	if cached_name ~= mod_name then
		self._alfs_cog_mod_name = mod_name
		self._alfs_cog_mod_exists = mod_name ~= nil and get_mod(mod_name) ~= nil
	end

	local visible = Core.profiles_enabled()
		and mod_name ~= nil
		and not category_entry.is_toggle_mods_category
		and self._alfs_cog_mod_exists == true

	content.visible = visible

	local tooltip_text = get_mod_cog_tooltip()

	if content.tooltip_text ~= tooltip_text then
		content.tooltip_text = tooltip_text
	end

	local hotspot = content.hotspot

	if hotspot then
		hotspot.use_is_focused = true
	end

	return content, category_entry
end

local function clear_global_cog_tooltip(view, proxy)
	if not proxy or not view._tooltip_data or view._tooltip_data.widget ~= proxy then
		return
	end

	view._tooltip_data = nil

	local tooltip = view._widgets_by_name and view._widgets_by_name.tooltip

	if tooltip then
		tooltip.content.visible = false
	end
end

local function global_cog_tooltip_proxy(view, content)
	local proxy = view._alfs_global_cog_tooltip_proxy

	if not proxy then
		proxy = {
			offset = { 0, 0, 0 },
			content = {
				entry = { tooltip_text = get_global_cog_tooltip() },
				size = { 520, 0 },
				hotspot = content.hotspot,
			},
		}
		view._alfs_global_cog_tooltip_proxy = proxy
	end

	proxy.content.hotspot = content.hotspot
	proxy.content.entry.tooltip_text = content.tooltip_text or get_global_cog_tooltip()

	return proxy
end

local function update_global_cog_tooltip_proxy(view, proxy)
	if type(view._scenegraph_world_position) ~= "function" then
		return false
	end

	local starting_point = view:_scenegraph_world_position("settings_grid_start")
	local cog_position = view:_scenegraph_world_position(Constants.GLOBAL_COG_ID)

	if not starting_point or not cog_position then
		return false
	end

	local scroll_addition = 0
	local grid = view._settings_content_grid

	if grid and type(grid.length_scrolled) == "function" then
		scroll_addition = grid:length_scrolled() or 0
	end

	proxy.offset[1] = cog_position[1] - starting_point[1]
	proxy.offset[2] = cog_position[2] - starting_point[2] + scroll_addition

	return true
end

local function position_global_cog_tooltip(view)
	local tooltip = view._widgets_by_name and view._widgets_by_name.tooltip
	local cog_position = type(view._scenegraph_world_position) == "function"
			and view:_scenegraph_world_position(Constants.GLOBAL_COG_ID)
		or nil

	if not tooltip or not tooltip.offset or not cog_position then
		return
	end

	local size = tooltip.content and tooltip.content.size
	local height = size and size[2] or 0

	tooltip.offset[1] = cog_position[1] + Constants.COG_SIZE + Constants.COG_GAP
	tooltip.offset[2] = math.max(20, cog_position[2] + (Constants.COG_SIZE - height) * 0.5)
end

local function handle_global_profile_cog(view)
	if not view or view.view_name ~= "dmf_options_view" or view._popup_id then
		return
	end

	local widget = view._widgets_by_name and view._widgets_by_name[Constants.GLOBAL_COG_ID]
	local content = widget and widget.content
	local proxy = view._alfs_global_cog_tooltip_proxy

	if content then
		local visible = Core.profiles_enabled()

		if content.visible ~= visible then
			content.visible = visible
		end
	end

	if not content or not content.visible then
		clear_global_cog_tooltip(view, proxy)
		return
	end

	local hotspot = content.hotspot

	if hotspot and (hotspot.is_hover or hotspot.is_focused) then
		proxy = global_cog_tooltip_proxy(view, content)

		if update_global_cog_tooltip_proxy(view, proxy) and type(view._set_tooltip_data) == "function" then
			view:_set_tooltip_data(proxy, "")
			position_global_cog_tooltip(view)
		end
	else
		clear_global_cog_tooltip(view, proxy)
	end

	if hotspot and hotspot.on_pressed then
		hotspot.on_pressed = nil
		mod.open_global_profile_manager(view)
	end
end

mod._handle_global_profile_cog = handle_global_profile_cog

mod._prepare_global_profile_cog = function(definitions, settings)
	if
		settings
		and settings.name == "dmf_options_view"
		and type(definitions) == "table"
		and type(definitions.scenegraph_definition) == "table"
		and type(definitions.widget_definitions) == "table"
	then
		add_global_cog_definitions(definitions)
	end
end

local function position_mod_cog(self)
	local content = mod_cog_content(self)

	if not content or not content.visible then
		return
	end

	local title_width = self:_scenegraph_size("title") or 0
	local cog_x = title_width + Constants.COG_GAP
	local cog_y = Constants.COG_Y

	if self._has_pin then
		local pin_position = type(self.scenegraph_position) == "function" and self:scenegraph_position("pin") or nil
		local pin_x = pin_position and pin_position[1] or (title_width + Constants.COG_GAP)
		local pin_y = pin_position and pin_position[2]
			or (Constants.COG_Y - (Constants.PIN_SIZE - Constants.COG_SIZE) * 0.5)

		cog_x = pin_x + Constants.PIN_SIZE + Constants.COG_GAP
		cog_y = pin_y + (Constants.PIN_SIZE - Constants.COG_SIZE) * 0.5 + Constants.PIN_COG_Y_OFFSET
	end

	if self._alfs_cog_x == cog_x and self._alfs_cog_y == cog_y then
		return
	end

	self._alfs_cog_x = cog_x
	self._alfs_cog_y = cog_y
	self:_set_scenegraph_position(Constants.MOD_COG_ID, cog_x, cog_y)
	self:_force_update_scenegraph()
end

local function position_cog_tooltip(self)
	local tooltip = self._widgets_by_name and self._widgets_by_name.tooltip
	local cog_widget = self._widgets_by_name and self._widgets_by_name[Constants.MOD_COG_ID]

	if not tooltip or not cog_widget then
		return
	end

	local tooltip_width = self:_scenegraph_size("tooltip") or 0
	local cog_position = self:scenegraph_position(Constants.MOD_COG_ID) or { 0, 0, 0 }
	local widget_x = cog_position[1] + (cog_widget.offset and cog_widget.offset[1] or 0)
	local widget_y = cog_position[2] + (cog_widget.offset and cog_widget.offset[2] or 0)

	tooltip.offset[1] = widget_x + (Constants.COG_SIZE - tooltip_width) * 0.5
	tooltip.offset[2] = widget_y + Constants.COG_SIZE + Constants.COG_GAP
end

mod._install_profile_cog_hooks = function()
	if mod._profile_cog_hooks_installed or type(mod.hook) ~= "function" or type(mod.hook_safe) ~= "function" then
		return
	end

	local classes = rawget(_G, "CLASSES") or rawget(_G, "CLASS")

	if type(classes) ~= "table" then
		return
	end

	local view_element_base = classes.ViewElementBase

	if type(view_element_base) ~= "table" then
		return
	end

	mod._profile_cog_hooks_installed = true

	mod:hook(view_element_base, "init", function(func, self, parent, draw_layer, start_scale, definitions, ...)
		local is_header = is_options_header(self)

		self._alfs_is_options_header = is_header

		if is_header and type(definitions) == "table" then
			add_mod_cog_definitions(definitions)
		end

		return func(self, parent, draw_layer, start_scale, definitions, ...)
	end)

	mod:hook_safe(view_element_base, "update", function(self, ...)
		if not is_options_header(self) then
			return
		end

		local content, category_entry = sync_mod_cog(self)
		local hotspot = content and content.hotspot

		position_mod_cog(self)

		if hotspot and content.visible and hotspot.on_pressed and self._parent then
			hotspot.on_pressed = nil
			mod.open_profile_manager(self._parent, category_entry and category_entry.mod_name)
		end
	end)

	local header_class = classes.ViewElementOptionsHeader

	if type(header_class) ~= "table" then
		return
	end

	if type(header_class._position_tooltip) == "function" then
		mod:hook(header_class, "_position_tooltip", function(func, self, hovered_widget)
			local widgets_by_name = self._widgets_by_name

			if hovered_widget and widgets_by_name and hovered_widget == widgets_by_name[Constants.MOD_COG_ID] then
				position_cog_tooltip(self)
				return
			end

			func(self, hovered_widget)
		end)
	end

	if type(header_class._update_text_layout) == "function" then
		mod:hook_safe(header_class, "_update_text_layout", function(self)
			position_mod_cog(self)
		end)
	end

	if type(header_class._update_tooltip) == "function" then
		mod:hook_safe(header_class, "_update_tooltip", function(self)
			local content = mod_cog_content(self)
			local widgets_by_name = self._widgets_by_name
			local cog_widget = widgets_by_name and widgets_by_name[Constants.MOD_COG_ID]

			if not content or not content.visible then
				local tooltip = widgets_by_name and widgets_by_name.tooltip

				if tooltip and self._hovered_tooltip_widget == cog_widget then
					tooltip.content.visible = false
					self._hovered_tooltip_widget = nil
				end

				return
			end

			local hotspot = content.hotspot

			if not hotspot or not (hotspot.is_hover or hotspot.is_focused) then
				return
			end

			local tooltip = widgets_by_name and widgets_by_name.tooltip

			if not tooltip or not cog_widget then
				return
			end

			local tooltip_text = content.tooltip_text or get_mod_cog_tooltip()

			if
				self._hovered_tooltip_widget ~= cog_widget
				or tooltip.content.text ~= tooltip_text
				or tooltip.content.mod_name_text ~= ""
			then
				self._hovered_tooltip_widget = cog_widget
				self._tooltip_layout_dirty = true
			end

			tooltip.content.visible = true
			tooltip.content.text = tooltip_text
			tooltip.content.mod_name_text = ""
			self:_position_tooltip(cog_widget)
		end)
	end
end
