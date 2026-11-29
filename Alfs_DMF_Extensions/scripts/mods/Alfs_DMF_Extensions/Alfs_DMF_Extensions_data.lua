local mod = get_mod("Alfs_DMF_Extensions")

local legacy_profiles_enabled = mod:get("enable_presets")

if mod:get("enable_profiles") == nil and legacy_profiles_enabled ~= nil then
	mod:set("enable_profiles", legacy_profiles_enabled)
end

local legacy_notification_enabled = mod:get("enable_preset_load_notification")

if mod:get("enable_profile_load_notification") == nil and legacy_notification_enabled ~= nil then
	mod:set("enable_profile_load_notification", legacy_notification_enabled)
end

mod.default_tab = Localize("loc_settings_menu_group_other_settings") or mod:localize("default_tab") or "Other"

mod.settings_widgets = {}

local rgb_widget_styles = {
	{
		text = "rgb_replacement_argb_sliders",
		value = "argb_sliders",
	},
	{
		text = "rgb_replacement_color_widget",
		value = "color_widget",
	},
	{
		text = "rgb_replacement_disabled",
		value = "disabled",
	},
}

local _get_keybind_list = function()
	local list = {}
	for _, action in ipairs(mod._available_aliases) do
		list[#list + 1] = { text = action, value = action }
	end
	return list
end

table.insert(mod.settings_widgets, {
	setting_id = "general_settings",
	type = "group",
	sub_widgets = {
		{
			setting_id = "mod_name_pizazz_toggle",
			type = "checkbox",
			default_value = true,
			tooltip = "mod_name_pizazz_tooltip",
		},
		{
			setting_id = "enable_profiles",
			type = "checkbox",
			default_value = true,
			tooltip = "enable_profiles_tooltip",
			on_activated = function(value)
				if value == false and type(mod._close_profile_panel_if_open) == "function" then
					mod._close_profile_panel_if_open()
				end
			end,
		},
		{
			setting_id = "enable_profile_load_notification",
			type = "checkbox",
			default_value = true,
			tooltip = "enable_profile_load_notification_tooltip",
		},
		{
			setting_id = "enable_mod_tabs",
			type = "checkbox",
			default_value = true,
			tooltip = "enable_mod_tabs_tooltip",
		},
		{
			setting_id = "enable_generalised_mod_tabs",
			type = "checkbox",
			default_value = true,
			tooltip = "enable_generalised_mod_tabs_tooltip",
		},
		{
			setting_id = "enable_RGB_widget",
			type = "dropdown",
			default_value = "argb_sliders",
			tooltip = "enable_RGB_widget_tooltip",
			options = rgb_widget_styles,
		},
		{
			setting_id = "enable_font_support",
			type = "checkbox",
			default_value = true,
			tooltip = "enable_font_support_tooltip",
		},
		{
			setting_id = "enable_scrollable_dropdown",
			type = "checkbox",
			default_value = true,
			tooltip = "enable_scrollable_dropdown_tooltip",
		},
		{
			setting_id = "enable_tab_reset",
			type = "checkbox",
			default_value = true,
			tooltip = "enable_tab_reset_tooltip",
		},
		{
			setting_id = "keybind_reset_tab",
			type = "dropdown",
			default_value = "hotkey_menu_special_1",
			options = _get_keybind_list(),
			tooltip = "keybind_reset_tab_tooltip",
		},
	},
})

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = mod.settings_widgets,
	},
}
