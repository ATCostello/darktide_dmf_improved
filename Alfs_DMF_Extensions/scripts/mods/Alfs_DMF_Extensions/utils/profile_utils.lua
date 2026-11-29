local mod = get_mod("Alfs_DMF_Extensions")

local InputUtils = require("scripts/managers/input/input_utils")

local Utils = mod._profile_utils or {}
mod._profile_utils = Utils

local setting_metadata_cache = {}
local profile_details_cache = setmetatable({}, { __mode = "k" })

Utils.clear_profile_setting_cache = function()
	setting_metadata_cache = {}
	profile_details_cache = setmetatable({}, { __mode = "k" })
end

Utils.values_equal = function(left, right, depth)
	if left == right then
		return true
	end

	if type(left) == "number" and type(right) == "number" then
		return left == right
	end

	if type(left) == "boolean" or type(right) == "boolean" then
		return false
	end

	if type(left) ~= "table" or type(right) ~= "table" or (depth or 0) >= 8 then
		return false
	end

	for key, value in pairs(left) do
		if not Utils.values_equal(value, right[key], (depth or 0) + 1) then
			return false
		end
	end

	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end

	return true
end

Utils.get_current_setting_value = function(mod_name, setting_id)
	if not mod_name or not setting_id then
		return nil
	end

	local dmf = Utils.get_dmf()

	if dmf and type(dmf._get_setting_value) == "function" then
		return dmf._get_setting_value(mod_name, setting_id)
	end

	local target_mod = get_mod(mod_name)

	if target_mod and type(target_mod.get) == "function" then
		return target_mod:get(setting_id)
	end

	return nil
end

Utils.clone = function(value)
	if type(value) ~= "table" then
		return value
	end

	local result = {}

	for key, child in pairs(value) do
		result[key] = Utils.clone(child)
	end

	return result
end

Utils.trim = function(value)
	return tostring(value or ""):match("^%s*(.-)%s*$") or ""
end

Utils.unit_is_alive = function(unit)
	if unit == nil then
		return true
	end

	if type(Unit) ~= "table" or type(Unit.alive) ~= "function" then
		return false
	end

	return Unit.alive(unit) or false
end

Utils.notify = function(text, notification_type)
	local event_manager = Managers and Managers.event

	if not event_manager or type(event_manager.trigger) ~= "function" then
		return false
	end

	event_manager:trigger(
		"event_add_notification_message",
		notification_type or "default",
		tostring(text or ""),
		nil,
		nil
	)

	return true
end

Utils.get_dmf = function()
	return mod.dmf or get_mod("DMF")
end

Utils.resolve_mod_name = function(value)
	if not value then
		return nil
	end

	if get_mod(value) then
		return value
	end

	if mod._category_mod_map and mod._category_mod_map[value] then
		return mod._category_mod_map[value]
	end

	local dmf = Utils.get_dmf()

	if dmf then
		local widgets_data = dmf.options_widgets_data or {}

		for index = 1, #widgets_data do
			local mod_widgets = widgets_data[index]
			local header = mod_widgets and mod_widgets[1]

			if header and (header.mod_name == value or header.readable_mod_name == value) then
				return header.mod_name or value
			end
		end
	end

	return value
end

Utils.get_target_mod_name = function(category)
	return Utils.resolve_mod_name(category)
end

Utils.get_display_mod_name = function(target_mod_name)
	local mod_name = Utils.resolve_mod_name(target_mod_name)
	local dmf = Utils.get_dmf()

	if dmf then
		local widgets_data = dmf.options_widgets_data or {}

		for index = 1, #widgets_data do
			local mod_widgets = widgets_data[index]
			local header = mod_widgets and mod_widgets[1]

			if header and header.mod_name == mod_name then
				return header.readable_mod_name or header.mod_name or mod_name
			end
		end
	end

	if mod_name then
		local target_mod = get_mod(mod_name)

		if target_mod and type(target_mod.get_readable_name) == "function" then
			return target_mod:get_readable_name() or mod_name
		end
	end

	return mod_name or ""
end

local function pretty_key_name(value)
	if not value then
		return nil
	end

	local text = tostring(value):gsub("^mouse ", ""):gsub("^keyboard_", "")
	text = text:gsub("[_-]", " "):gsub("%s+", " ")
	text = text:match("^%s*(.-)%s*$") or ""

	if text == "" then
		return nil
	end

	return (text:gsub("(%a)([%w']*)", function(first, rest)
		return first:upper() .. rest
	end))
end

local function localize_key(key)
	if not key then
		return nil
	end

	if type(InputUtils.key_axis_locale) == "function" then
		local localized = InputUtils.key_axis_locale(key)

		if localized and localized ~= "" and localized ~= "[]" then
			return tostring(localized)
		end
	end

	return pretty_key_name(key)
end

local function keybind_text(value)
	if type(value) ~= "table" then
		return nil
	end

	local key_info
	local raw_keys = {}

	if value.main then
		key_info = value
		raw_keys[1] = value.main

		for _, key in ipairs(value.enablers or {}) do
			raw_keys[#raw_keys + 1] = key
		end

		for _, key in ipairs(value.disablers or {}) do
			raw_keys[#raw_keys + 1] = key
		end
	else
		raw_keys = value
		local dmf = Utils.get_dmf()

		if dmf and type(dmf.local_keys_to_keywatch_result) == "function" then
			key_info = dmf.local_keys_to_keywatch_result(value)
		end
	end

	if not key_info or not key_info.main then
		return pretty_key_name(raw_keys[1])
	end

	local prefix = {}

	for _, key in ipairs(key_info.enablers or {}) do
		local text = localize_key(key)

		if text then
			prefix[#prefix + 1] = text
		end
	end

	local main_text = localize_key(key_info.main) or pretty_key_name(raw_keys[1])

	if not main_text then
		return nil
	end

	local text = table.concat(prefix, "+")

	if text ~= "" then
		text = text .. "+"
	end

	text = text .. main_text

	local suffix = {}

	for _, key in ipairs(key_info.disablers or {}) do
		local text = localize_key(key)

		if text then
			suffix[#suffix + 1] = text
		end
	end

	if #suffix > 0 then
		text = text .. "-" .. table.concat(suffix, "-")
	end

	return text
end

local function decode_json_value(value)
	if type(value) ~= "string" then
		return nil
	end

	local text = Utils.trim(value)

	if #text < 2 then
		return nil
	end

	local first = string.sub(text, 1, 1)
	local last = string.sub(text, #text)

	if not ((first == "{" and last == "}") or (first == "[" and last == "]")) then
		return nil
	end

	if not string.find(text, '"', 1, true) then
		return nil
	end

	if not cjson then
		return nil
	end

	local dmf = Utils.get_dmf()

	if not dmf or type(dmf.safe_call) ~= "function" then
		return nil
	end

	local ok, decoded = dmf.safe_call(mod, { "" }, cjson.decode, text)

	if ok and decoded ~= nil then
		return decoded
	end

	return nil
end

local function value_text(target_mod_name, metadata, value, depth)
	local options = metadata and metadata.options

	if type(options) == "table" then
		for _, option in ipairs(options) do
			local matches = type(option) == "table"
				and (
					option.value == value
					or (type(option.value) ~= type(value) and tostring(option.value) == tostring(value))
				)

			if matches then
				return tostring(option.text or option.value)
			end
		end
	end

	if (metadata and metadata.type == "keybind") or (type(value) == "table" and value.main) then
		return keybind_text(value) or mod:localize("profile_manager_value_unassigned")
	end

	if type(value) == "boolean" then
		return mod:localize(value and "profile_manager_value_enabled" or "profile_manager_value_disabled")
	end

	if type(value) == "string" then
		local decoded = depth < 2 and decode_json_value(value) or nil

		if decoded ~= nil then
			return value_text(target_mod_name, nil, decoded, depth + 1)
		end

		local dmf = Utils.get_dmf()
		local target_mod = target_mod_name and get_mod(target_mod_name)

		if dmf and target_mod and type(dmf.quick_localize) == "function" then
			local localized = dmf.quick_localize(target_mod, value)

			if localized then
				return tostring(localized)
			end
		end

		if string.sub(value, 1, 4) == "loc_" and type(Localize) == "function" then
			local localized = Localize(value)

			if localized and localized ~= value then
				return tostring(localized)
			end
		end
	end

	if type(value) == "number" then
		return string.format("%.2f", value)
	end

	if type(value) == "string" then
		return value
	end

	if type(value) == "table" then
		if depth >= 2 then
			return "..."
		end

		local parts = {}

		for key, child in pairs(value) do
			parts[#parts + 1] = tostring(key) .. ": " .. value_text(target_mod_name, nil, child, depth + 1)
		end

		table.sort(parts)

		return "{ " .. table.concat(parts, ", ") .. " }"
	end

	return tostring(value)
end

Utils.get_setting_value_text = function(target_mod_name, setting_id, value)
	local resolved = Utils.resolve_mod_name(target_mod_name) or target_mod_name
	local metadata = Utils.get_setting_metadata(resolved)

	return value_text(resolved, metadata[setting_id], value, 0)
end

Utils.get_setting_metadata = function(target_mod_name, cache)
	local resolved = Utils.resolve_mod_name(target_mod_name) or target_mod_name
	cache = cache or setting_metadata_cache

	if cache and cache[resolved] then
		return cache[resolved][1], cache[resolved][2]
	end

	local dmf = Utils.get_dmf()
	local metadata = {}
	local order = {}
	local seen = {}

	for _, mod_widgets in ipairs(dmf and dmf.options_widgets_data or {}) do
		local header = mod_widgets and mod_widgets[1]
		local widget_mod_name = header and header.mod_name
		local header_name = widget_mod_name and (Utils.resolve_mod_name(widget_mod_name) or widget_mod_name)

		if
			widget_mod_name
			and (widget_mod_name == target_mod_name or widget_mod_name == resolved or header_name == resolved)
		then
			for _, widget in ipairs(mod_widgets) do
				local setting_id = widget and widget.setting_id

				if
					setting_id
					and widget.type ~= "group"
					and widget.type ~= "button"
					and not seen[setting_id]
				then
					seen[setting_id] = true
					order[#order + 1] = setting_id
					metadata[setting_id] = widget
				end
			end

			break
		end
	end

	if cache and resolved then
		cache[resolved] = { metadata, order }
	end

	return metadata, order
end

Utils.get_profile_setting_details = function(target_mod_name, settings, cache)
	if type(settings) ~= "table" then
		return {}
	end

	if profile_details_cache[settings] then
		return profile_details_cache[settings]
	end

	local resolved = Utils.resolve_mod_name(target_mod_name) or target_mod_name
	local metadata, order = Utils.get_setting_metadata(resolved, cache)
	local details = {}
	local seen = {}

	for _, setting_id in ipairs(order) do
		local value = settings[setting_id]

		if value ~= nil then
			local widget = metadata[setting_id]

			details[#details + 1] = {
				id = setting_id,
				name = tostring(widget and widget.title or setting_id),
				raw_value = value,
				value = value_text(resolved, widget, value, 0),
			}
			seen[setting_id] = true
		end
	end

	local remaining = {}

	for setting_id in pairs(settings) do
		if not seen[setting_id] then
			remaining[#remaining + 1] = setting_id
		end
	end

	table.sort(remaining, function(left, right)
		return tostring(left) < tostring(right)
	end)

	for _, setting_id in ipairs(remaining) do
		details[#details + 1] = {
			id = setting_id,
			name = tostring(setting_id),
			raw_value = settings[setting_id],
			value = value_text(resolved, nil, settings[setting_id], 0),
		}
	end

	profile_details_cache[settings] = details

	return details
end

Utils.encode_json = function(data)
	if ScriptCJson and type(ScriptCJson.encode_lua_to_json_for_lua) == "function" then
		return ScriptCJson.encode_lua_to_json_for_lua(data)
	end

	return cjson.encode(data)
end

Utils.decode_json = function(text)
	if not cjson then
		return false, nil
	end

	local dmf = Utils.get_dmf()

	if dmf and type(dmf.safe_call) == "function" then
		return dmf.safe_call(mod, { mod:localize("profile_manager_invalid_json") }, cjson.decode, text)
	end

	return true, cjson.decode(text)
end
