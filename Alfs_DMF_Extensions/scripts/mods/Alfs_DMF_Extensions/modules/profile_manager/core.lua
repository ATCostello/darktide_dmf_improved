local mod = get_mod("Alfs_DMF_Extensions")

local Utils = mod._profile_utils
local Constants = mod._profile_constants

local Core = mod._profile_core or {}
mod._profile_core = Core

Core.silent = false
Core.apply_change_count = 0

local setting_ids_cache = {}
local profile_store_cache = nil
local global_profile_store_cache = nil
local profiles_enabled_cache = nil

local EXCLUDED_MODS = {
	DMF = true,
}

local EXCLUDED_SETTINGS = {
	has_been_imported = true,
	settings_profile_importer_state = true,
	dmf_initialized = true,
	show_developer_console = true,
	disabled_mods_list = true,
	chat_history = true,
	[Constants.PROFILE_SETTING] = true,
	[Constants.GLOBAL_PROFILE_SETTING] = true,
	[Constants.PROFILES_SETTING] = true,
	[Constants.LEGACY_PROFILE_SETTING] = true,
	[Constants.LEGACY_GLOBAL_PROFILE_SETTING] = true,
	[Constants.LEGACY_ENABLE_PROFILES_SETTING] = true,
	[Constants.LEGACY_ENABLE_PROFILE_NOTIFICATION_SETTING] = true,
}

local DEFERRED_REFRESH_METHODS = {
	"on_settings_profile_applied",
	"on_deferred_settings_applied",
	"refresh_settings_close",
	"refresh_pickup_names",
	"refresh_templates",
	"refresh_all",
}

local REFRESH_ERROR_PREFIX = "Alfs DMF Extensions profile refresh"

local function is_excluded_setting(mod_name, setting_id)
	if not setting_id or type(setting_id) ~= "string" then
		return true
	end

	if EXCLUDED_MODS[mod_name] or EXCLUDED_SETTINGS[setting_id] then
		return true
	end

	return string.sub(setting_id, 1, 13) == "options_menu_"
		or string.sub(setting_id, 1, 16) == "profile_manager_"
		or string.sub(setting_id, 1, 14) == "preset_editor_"
end

local function values_equal(a, b, depth)
	if a == b then
		return true
	end

	if type(a) ~= "table" or type(b) ~= "table" or depth > 8 then
		return false
	end

	for key, value in pairs(a) do
		if not values_equal(value, b[key], depth + 1) then
			return false
		end
	end

	for key in pairs(b) do
		if a[key] == nil then
			return false
		end
	end

	return true
end

local function current_setting_value(target_mod, setting_id, dmf, mod_name)
	if not target_mod then
		return nil
	end

	dmf = dmf or Utils.get_dmf()

	if dmf and type(dmf._get_setting_value) == "function" then
		mod_name = mod_name or (type(target_mod.get_name) == "function" and target_mod:get_name() or nil)

		if mod_name then
			return dmf._get_setting_value(mod_name, setting_id)
		end
	end

	return target_mod:get(setting_id)
end

local function setting_needs_update(target_mod, setting_id, value, dmf, mod_name)
	return not values_equal(current_setting_value(target_mod, setting_id, dmf, mod_name), value, 0)
end

local BULK_GUARD_MOD = "Enhanced_descriptions"

local function is_bulk_reload_setting(setting_id)
	return string.find(setting_id, "enable_", 1, true) == 1
		or string.find(setting_id, "_text_colour", 1, true) ~= nil
		or setting_id == "language_override"
end

local function begin_bulk_apply()
	local bulk_mod = get_mod(BULK_GUARD_MOD)

	if not bulk_mod or bulk_mod._applying_preset then
		return nil
	end

	bulk_mod._applying_preset = true

	return bulk_mod
end

local function apply_bulk_color_preset(bulk_mod, color_preset)
	if not bulk_mod or color_preset == nil or type(bulk_mod.apply_color_preset) ~= "function" then
		return
	end

	bulk_mod.apply_color_preset(color_preset)
	bulk_mod._applying_preset = true
end

local function end_bulk_apply(bulk_mod, needs_reload)
	if not bulk_mod then
		return
	end

	bulk_mod._applying_preset = nil

	if not needs_reload then
		return
	end

	if type(bulk_mod.clear_color_cache) == "function" then
		bulk_mod.clear_color_cache()
	end

	if type(bulk_mod.reload_templates) == "function" then
		bulk_mod.reload_templates()
	end
end

Core.set_silent = function(value)
	Core.silent = value == true
end

local function message(view, title, text)
	if Core.silent then
		return
	end

	local popups = mod._profile_popups

	if popups and type(popups.show_message) == "function" then
		popups.show_message(view, title, text)
	end
end

Core.get_profile_store = function()
	if profile_store_cache then
		return profile_store_cache
	end

	local profiles = mod:get(Constants.PROFILE_SETTING)

	if type(profiles) ~= "table" then
		local legacy = mod:get(Constants.LEGACY_PROFILE_SETTING)

		if type(legacy) == "table" then
			Core.save_profile_store(legacy)
			return legacy
		end

		profiles = {}
	end

	profile_store_cache = profiles

	return profiles
end

Core.save_profile_store = function(profiles)
	profile_store_cache = profiles
	mod:set(Constants.PROFILE_SETTING, profiles)

	local dmf = Utils.get_dmf()

	if dmf and type(dmf.save_unsaved_settings_to_file) == "function" then
		dmf.save_unsaved_settings_to_file()
	end
end

Core.get_global_profile_store = function()
	if global_profile_store_cache then
		return global_profile_store_cache
	end

	local profiles = mod:get(Constants.GLOBAL_PROFILE_SETTING)

	if type(profiles) ~= "table" then
		local legacy = mod:get(Constants.LEGACY_GLOBAL_PROFILE_SETTING)

		if type(legacy) == "table" then
			Core.save_global_profile_store(legacy)
			return legacy
		end

		profiles = {}
	end

	global_profile_store_cache = profiles

	return profiles
end

Core.save_global_profile_store = function(profiles)
	global_profile_store_cache = profiles
	mod:set(Constants.GLOBAL_PROFILE_SETTING, profiles)

	local dmf = Utils.get_dmf()

	if dmf and type(dmf.save_unsaved_settings_to_file) == "function" then
		dmf.save_unsaved_settings_to_file()
	end
end

Core.get_config_setting_ids = function(target_mod_name)
	local resolved = Utils.resolve_mod_name(target_mod_name) or target_mod_name

	if not resolved or EXCLUDED_MODS[resolved] then
		return {}, 0
	end

	local ids = {}
	local count = 0
	local seen = {}
	local application = rawget(_G, "Application")
	local all_settings = application
			and type(application.user_setting) == "function"
			and application.user_setting("mods_settings")
		or nil
	local namespace = type(all_settings) == "table" and all_settings[resolved] or nil

	if type(namespace) ~= "table" then
		namespace = type(all_settings) == "table" and all_settings[target_mod_name] or nil
	end

	if type(namespace) == "table" then
		for setting_id, value in pairs(namespace) do
			if not is_excluded_setting(resolved, setting_id) and value ~= nil and not seen[setting_id] then
				seen[setting_id] = true
				count = count + 1
				ids[count] = setting_id
			end
		end
	end

	local target_mod = get_mod(resolved)
	local get_extra_ids = target_mod
			and (
				(type(target_mod.get_profile_setting_ids) == "function" and target_mod.get_profile_setting_ids)
				or (type(target_mod.get_preset_setting_ids) == "function" and target_mod.get_preset_setting_ids)
			)
		or nil

	if get_extra_ids then
		local extra_ids, extra_count = get_extra_ids(target_mod)

		extra_ids = extra_ids or {}

		for index = 1, extra_count or #extra_ids do
			local setting_id = extra_ids and extra_ids[index]

			if not is_excluded_setting(resolved, setting_id) and not seen[setting_id] then
				seen[setting_id] = true
				count = count + 1
				ids[count] = setting_id
			end
		end
	end

	return ids, count
end

Core.get_setting_ids = function(target_mod_name)
	if not target_mod_name then
		return {}, 0
	end

	local dmf = Utils.get_dmf()
	local widgets_data = dmf and dmf.options_widgets_data
	local widgets_count = widgets_data and #widgets_data or 0
	local cached = setting_ids_cache[target_mod_name]

	if cached then
		if cached.widgets_data == widgets_data and cached.widgets_count == widgets_count then
			if not cached.index or (widgets_data and widgets_data[cached.index] == cached.widgets) then
				return cached.ids, cached.count
			end
		end

		setting_ids_cache[target_mod_name] = nil
	end

	local widget_ids, widget_count = {}, 0
	local cached_index, cached_widgets = nil, nil

	if widgets_data then
		for index = 1, #widgets_data do
			local mod_widgets = widgets_data[index]
			local header = mod_widgets and mod_widgets[1]

			if header and header.mod_name == target_mod_name then
				local seen = {}
				local count = 0

				for i = 2, #mod_widgets do
					local widget = mod_widgets[i]
					local setting_id = widget and widget.setting_id

					if setting_id and widget.type ~= "group" and widget.type ~= "button" and not seen[setting_id] then
						seen[setting_id] = true
						count = count + 1
						widget_ids[count] = setting_id
					end
				end

				widget_count = count
				cached_index = index
				cached_widgets = mod_widgets
				break
			end
		end
	end

	local config_ids, config_count = Core.get_config_setting_ids(target_mod_name)
	local ids, count, seen = {}, 0, {}

	for i = 1, widget_count do
		local setting_id = widget_ids[i]

		if not seen[setting_id] then
			seen[setting_id] = true
			count = count + 1
			ids[count] = setting_id
		end
	end

	for i = 1, config_count do
		local setting_id = config_ids[i]

		if not seen[setting_id] then
			seen[setting_id] = true
			count = count + 1
			ids[count] = setting_id
		end
	end

	setting_ids_cache[target_mod_name] = {
		ids = ids,
		count = count,
		index = cached_index,
		widgets = cached_widgets,
		widgets_data = widgets_data,
		widgets_count = widgets_count,
	}

	return ids, count
end

Core.capture_settings = function(target_mod_name, filter)
	local mod_name = Utils.resolve_mod_name(target_mod_name)
	local target_mod = mod_name and get_mod(mod_name) or nil

	if not target_mod then
		return nil
	end

	Core.invalidate_setting()

	local settings = {}

	if type(filter) == "table" then
		for setting_id in pairs(filter) do
			if not is_excluded_setting(mod_name, setting_id) then
				local value = target_mod:get(setting_id)

				if value ~= nil then
					settings[setting_id] = value
				end
			end
		end

		return settings
	end

	local ids, count = Core.get_setting_ids(mod_name)

	for i = 1, count do
		local setting_id = ids[i]

		if not is_excluded_setting(mod_name, setting_id) then
			local value = target_mod:get(setting_id)

			if value ~= nil then
				settings[setting_id] = value
			end
		end
	end

	return settings
end

Core.capture_all_settings = function()
	local dmf = Utils.get_dmf()

	if not dmf then
		return nil
	end

	local mods = {}
	local seen = {}
	local widgets_data = dmf.options_widgets_data or {}

	for index = 1, #widgets_data do
		local mod_widgets = widgets_data[index]
		local header = mod_widgets and mod_widgets[1]
		local mod_name = header and header.mod_name

		if mod_name and #mod_widgets > 1 and get_mod(mod_name) then
			local settings = Core.capture_settings(mod_name)
			local resolved = Utils.resolve_mod_name(mod_name) or mod_name

			if settings and next(settings) then
				mods[resolved] = settings
				seen[resolved] = true
			end
		end
	end

	local application = rawget(_G, "Application")
	local all_settings = application
			and type(application.user_setting) == "function"
			and application.user_setting("mods_settings")
		or nil

	if type(all_settings) == "table" then
		for mod_name, namespace in pairs(all_settings) do
			local resolved = Utils.resolve_mod_name(mod_name) or mod_name

			if type(namespace) == "table" and not seen[resolved] and get_mod(resolved) then
				local settings = Core.capture_settings(mod_name)

				if settings and next(settings) then
					mods[resolved] = settings
					seen[resolved] = true
				end
			end
		end
	end

	if not next(mods) then
		return nil
	end

	return mods
end

local function capture_global_profile_settings(mods)
	if type(mods) ~= "table" then
		return nil
	end

	local captured = {}

	for mod_name, settings in pairs(mods) do
		local mod_settings = Core.capture_settings(mod_name, settings)

		if mod_settings and next(mod_settings) then
			captured[Utils.resolve_mod_name(mod_name) or mod_name] = mod_settings
		end
	end

	if not next(captured) then
		return nil
	end

	return captured
end

Core.make_backup_name = function(name, profiles)
	local profile_name = name

	if not profile_name or profile_name == "" then
		profile_name = mod:localize("profile_manager_imported_name")
	end

	local base = mod:localize("profile_manager_backup_prefix", profile_name, tostring(os.date("%Y-%m-%d %H-%M-%S")))

	if type(profiles) ~= "table" then
		profiles = {}
	end

	local backup_name = base
	local index = 2

	while profiles[backup_name] do
		backup_name = string.format("%s (%d)", base, index)
		index = index + 1
	end

	return backup_name
end

Core.backup_global_settings = function(name)
	local mods = Core.capture_all_settings()

	if not mods then
		return false
	end

	local profiles = Core.get_global_profile_store()

	profiles[Core.make_backup_name(name, profiles)] = {
		mods = mods,
		backup = true,
	}
	Core.save_global_profile_store(profiles)

	return true
end

Core.backup_mod_settings = function(target_mod_name, name)
	local settings = Core.capture_settings(target_mod_name)

	if not settings or not next(settings) then
		return false
	end

	local store, profiles = Core.get_mod_profile_bucket(target_mod_name, true)

	if type(profiles) ~= "table" then
		return false
	end

	profiles[Core.make_backup_name(name, profiles)] = {
		settings = settings,
		backup = true,
	}
	Core.save_profile_store(store)

	return true
end

Core.make_mod_scope = function(mod_name, category)
	return {
		kind = "mod",
		mod_name = mod_name,
		category = category or mod_name,
	}
end

Core.make_global_scope = function()
	return {
		kind = "global",
	}
end

Core.is_global_scope = function(scope)
	return not scope or scope.kind == "global" or scope.mod_name == nil
end

Core.profile_store_key = function(scope)
	if Core.is_global_scope(scope) then
		return nil
	end

	local store = Core.get_profile_store()
	local raw_name = scope.mod_name
	local mod_name = Utils.resolve_mod_name(raw_name) or raw_name

	if not mod_name then
		return nil
	end

	if type(store[mod_name]) == "table" then
		return mod_name
	end

	if raw_name and type(store[raw_name]) == "table" then
		return raw_name
	end

	local display_name = Utils.get_display_mod_name(mod_name)

	if display_name and display_name ~= "" and type(store[display_name]) == "table" then
		return display_name
	end

	for key, profiles in pairs(store) do
		if type(profiles) == "table" and Utils.resolve_mod_name(key) == mod_name then
			return key
		end
	end

	return mod_name
end

Core.get_mod_profile_bucket = function(target_mod_name, create)
	local store = Core.get_profile_store()
	local key = Core.profile_store_key(Core.make_mod_scope(target_mod_name))
	local profiles = key and store[key] or nil

	if type(profiles) ~= "table" and create and key then
		profiles = {}
		store[key] = profiles
	end

	return store, type(profiles) == "table" and profiles or nil, key
end

Core.scope_key = function(scope)
	if Core.is_global_scope(scope) then
		return "global"
	end

	return "mod:" .. (Utils.resolve_mod_name(scope.mod_name) or scope.mod_name)
end

Core.scope_display_name = function(scope)
	if Core.is_global_scope(scope) then
		return mod:localize("profile_manager_all_mods")
	end

	return Utils.get_display_mod_name(scope.mod_name)
end

Core.get_scope_profiles = function(scope)
	if Core.is_global_scope(scope) then
		return Core.get_global_profile_store()
	end

	local store = Core.get_profile_store()
	local key = Core.profile_store_key(scope)
	local profiles = key and store[key] or nil

	return type(profiles) == "table" and profiles or {}
end

Core.save_scope_profiles = function(scope, profiles)
	if type(profiles) ~= "table" then
		return
	end

	if Core.is_global_scope(scope) then
		Core.save_global_profile_store(profiles)
		return
	end

	local store = Core.get_profile_store()
	local key = Core.profile_store_key(scope) or Utils.resolve_mod_name(scope.mod_name) or scope.mod_name

	store[key] = profiles
	Core.save_profile_store(store)
end

Core.get_scope_profile = function(scope, name)
	local profiles = Core.get_scope_profiles(scope)
	local profile = name and profiles[name]

	return type(profile) == "table" and profile or nil
end

Core.normalize_global_mods = function(mods)
	if type(mods) ~= "table" then
		return nil
	end

	local normalized = {}

	for mod_name, settings in pairs(mods) do
		local resolved_name = Utils.resolve_mod_name(mod_name)

		if type(resolved_name) == "string" and type(settings) == "table" and get_mod(resolved_name) then
			normalized[resolved_name] = settings
		end
	end

	if not next(normalized) then
		return nil
	end

	return normalized
end

Core.get_profile_settings = function(scope, profile)
	if type(profile) ~= "table" then
		return nil
	end

	if Core.is_global_scope(scope) then
		return Core.normalize_global_mods(profile.mods)
	end

	return type(profile.settings) == "table" and profile.settings or nil
end

Core.get_profile_names = function(scope)
	local names = {}
	local profiles = Core.get_scope_profiles(scope)

	for name, profile in pairs(profiles) do
		if Core.get_profile_settings(scope, profile) then
			names[#names + 1] = name
		end
	end

	table.sort(names)

	return names
end

Core.scope_capture_settings = function(scope, profile_settings)
	if Core.is_global_scope(scope) then
		return type(profile_settings) == "table" and capture_global_profile_settings(profile_settings)
			or Core.capture_all_settings()
	end

	return Core.capture_settings(scope.mod_name, profile_settings)
end

Core.extend_snapshot = function(snapshot, scope, profile_settings)
	if type(snapshot) ~= "table" or type(profile_settings) ~= "table" then
		return snapshot
	end

	local additions = Core.scope_capture_settings(scope, profile_settings)

	if not additions then
		return snapshot
	end

	if Core.is_global_scope(scope) then
		for mod_name, settings in pairs(additions) do
			local snapshot_mod = snapshot[mod_name]

			if type(snapshot_mod) ~= "table" then
				snapshot_mod = {}
				snapshot[mod_name] = snapshot_mod
			end

			for setting_id, value in pairs(settings) do
				if snapshot_mod[setting_id] == nil then
					snapshot_mod[setting_id] = value
				end
			end
		end

		return snapshot
	end

	for setting_id, value in pairs(additions) do
		if snapshot[setting_id] == nil then
			snapshot[setting_id] = value
		end
	end

	return snapshot
end

Core.build_payload = function(name, settings, target_mod_name)
	return {
		format = Constants.PROFILE_FORMAT,
		mod_name = target_mod_name,
		name = name,
		settings = settings,
	}
end

Core.build_global_payload = function(name, mods)
	return {
		format = Constants.GLOBAL_PROFILE_FORMAT,
		name = name,
		mods = mods,
	}
end

Core.preserve_assignment_fields = function(existing, profile)
	if type(existing) ~= "table" or type(profile) ~= "table" then
		return profile
	end

	if type(existing.characters) == "table" then
		profile.characters = Utils.clone(existing.characters)
	end

	if type(existing.character_names) == "table" then
		profile.character_names = Utils.clone(existing.character_names)
	end

	return profile
end

Core.refresh_options_view = function(view, target_mod_name)
	if not view then
		return
	end

	mod._tab_inject_state = {}
	mod._gen_tabs_toggle_widgets = {}
	mod._profile_manager_widgets = {}

	local dmf = Utils.get_dmf()

	if
		dmf
		and target_mod_name
		and view._options_templates
		and type(dmf.update_mod_options_visibility) == "function"
	then
		dmf:update_mod_options_visibility(view._options_templates, target_mod_name)
	end

	if type(view._refresh_dynamic_options) == "function" then
		view:_refresh_dynamic_options()
	elseif type(view._reset_options_view) == "function" then
		view:_reset_options_view(false)
	elseif type(mod.filter_settings) == "function" and view._selected_category then
		mod.filter_settings(view, view._selected_category, true)
	end
end

Core.refresh_deferred_settings = function(mods)
	if type(mods) ~= "table" then
		return
	end

	local dmf = Utils.get_dmf()

	if not dmf or type(dmf.safe_call_nr) ~= "function" then
		return
	end

	for mod_name in pairs(mods) do
		local resolved_name = type(mod_name) == "string" and Utils.resolve_mod_name(mod_name) or mod_name

		if type(resolved_name) == "string" then
			local target_mod = get_mod(resolved_name)

			if target_mod then
				for i = 1, #DEFERRED_REFRESH_METHODS do
					local method_name = DEFERRED_REFRESH_METHODS[i]
					local refresh = target_mod[method_name]

					if type(refresh) == "function" then
						dmf.safe_call_nr(target_mod, REFRESH_ERROR_PREFIX, refresh, target_mod, mods)
						break
					end
				end
			end
		end
	end
end

Core.apply_settings = function(view, target_mod_name, settings, target_label, defer_flush)
	local mod_name = Utils.resolve_mod_name(target_mod_name)
	local target_mod = mod_name and get_mod(mod_name) or nil

	if not target_mod or type(settings) ~= "table" then
		message(view, mod:localize("profile_manager_error_title"), mod:localize("profile_manager_target_mod_missing"))
		return
	end

	local bulk_mod = begin_bulk_apply()
	local bulk_needs_reload = false
	local dmf = Utils.get_dmf()

	if bulk_mod and mod_name == BULK_GUARD_MOD then
		apply_bulk_color_preset(bulk_mod, settings.color_preset)
	end

	for setting_id, value in pairs(settings) do
		if
			not is_excluded_setting(mod_name, setting_id)
			and value ~= nil
			and setting_needs_update(target_mod, setting_id, value, dmf, mod_name)
		then
			target_mod:set(setting_id, value, true)
			Core.apply_change_count = Core.apply_change_count + 1

			if bulk_mod and mod_name == BULK_GUARD_MOD and is_bulk_reload_setting(setting_id) then
				bulk_needs_reload = true
			end
		end
	end

	end_bulk_apply(bulk_mod, bulk_needs_reload)

	if not defer_flush then
		Core.flush_settings()
		Core.refresh_options_view(view, mod_name)
	end

	Core.refresh_deferred_settings({ [mod_name] = settings })

	if target_label then
		message(
			view,
			mod:localize("profile_manager_applied_title"),
			mod:localize("profile_manager_applied", tostring(target_label))
		)
	end
end

Core.apply_global_settings = function(view, mods, target_label, defer_flush)
	if type(mods) ~= "table" then
		message(view, mod:localize("profile_manager_error_title"), mod:localize("profile_manager_global_unreadable"))
		return
	end

	local bulk_mod = begin_bulk_apply()
	local bulk_needs_reload = false
	local dmf = Utils.get_dmf()

	if bulk_mod then
		for mod_name, settings in pairs(mods) do
			if (Utils.resolve_mod_name(mod_name) or mod_name) == BULK_GUARD_MOD and type(settings) == "table" then
				apply_bulk_color_preset(bulk_mod, settings.color_preset)
			end
		end
	end

	for mod_name, settings in pairs(mods) do
		local resolved_name = Utils.resolve_mod_name(mod_name)
		local target_mod = resolved_name and get_mod(resolved_name) or nil

		if target_mod and type(settings) == "table" then
			for setting_id, value in pairs(settings) do
				if
					not is_excluded_setting(resolved_name, setting_id)
					and value ~= nil
					and setting_needs_update(target_mod, setting_id, value, dmf, resolved_name)
				then
					target_mod:set(setting_id, value, true)
					Core.apply_change_count = Core.apply_change_count + 1

					if bulk_mod and resolved_name == BULK_GUARD_MOD and is_bulk_reload_setting(setting_id) then
						bulk_needs_reload = true
					end
				end
			end
		end
	end

	end_bulk_apply(bulk_mod, bulk_needs_reload)

	if not defer_flush then
		Core.flush_settings()
		Core.refresh_options_view(view)
	end

	Core.refresh_deferred_settings(mods)

	if target_label then
		message(
			view,
			mod:localize("profile_manager_applied_title"),
			mod:localize("profile_manager_applied_global", tostring(target_label))
		)
	end
end

Core.apply_scope_settings = function(scope, settings, target_label, view, show_message, defer_flush)
	if Core.is_global_scope(scope) then
		Core.apply_global_settings(view, settings, show_message and target_label or nil, defer_flush)
	else
		Core.apply_settings(view, scope.mod_name, settings, show_message and target_label or nil, defer_flush)
	end
end

Core.flush_settings = function()
	local dmf = Utils.get_dmf()

	if dmf and type(dmf.save_unsaved_settings_to_file) == "function" then
		dmf.save_unsaved_settings_to_file()
	end
end

Core.invalidate_setting = function(setting_id)
	if setting_id == Constants.PROFILES_SETTING then
		profiles_enabled_cache = nil
	end

	table.clear(setting_ids_cache)
end

Core.profiles_enabled = function()
	if profiles_enabled_cache == nil then
		profiles_enabled_cache = mod:get(Constants.PROFILES_SETTING) ~= false
	end

	return profiles_enabled_cache
end
