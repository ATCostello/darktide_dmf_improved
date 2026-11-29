local mod = get_mod("Alfs_DMF_Extensions")

local Utils = mod._profile_utils
local Core = mod._profile_core
local Constants = mod._profile_constants

local Popups = mod._profile_popups or {}
mod._profile_popups = Popups

local active_popups = {}
Popups.active_popups = active_popups

local function clear_view_popup_id(view, id)
	if view and view._popup_id == id then
		view._popup_id = nil
	end
end

Popups.untrack = function(id, view)
	if id then
		active_popups[id] = nil
	end

	clear_view_popup_id(view, id)
end

Popups.dismiss = function(id, view)
	local event_manager = Managers and Managers.event

	if id and event_manager and type(event_manager.trigger) == "function" then
		event_manager:trigger("event_remove_ui_popup", id)
	end

	Popups.untrack(id, view)
end

Popups.dismiss_for_view = function(view)
	if not view then
		return
	end

	local ids = {}
	local seen = {}
	local id = view._popup_id

	if id then
		ids[#ids + 1] = id
		seen[id] = true
	end

	for popup_id, owner in pairs(active_popups) do
		if owner == view and not seen[popup_id] then
			ids[#ids + 1] = popup_id
			seen[popup_id] = true
		end
	end

	for _, popup_id in ipairs(ids) do
		Popups.dismiss(popup_id, view)
	end

	view._popup_id = nil
end

Popups.dismiss_all = function()
	local entries = {}

	for id, owner in pairs(active_popups) do
		entries[#entries + 1] = {
			id = id,
			view = type(owner) == "table" and owner or nil,
		}
	end

	for _, entry in ipairs(entries) do
		Popups.dismiss(entry.id, entry.view)
	end
end

Popups.install_state_change_hook = function()
	if mod._profile_popup_state_hook_target or type(mod.hook_safe) ~= "function" then
		return
	end

	local class_registry = rawget(_G, "CLASS") or rawget(_G, "CLASSES")

	if type(class_registry) ~= "table" then
		return
	end

	local ui_manager = class_registry.UIManager or class_registry.ui_manager

	if type(ui_manager) ~= "table" or type(ui_manager.cb_on_game_state_change) ~= "function" then
		return
	end

	mod._profile_popup_state_hook_target = ui_manager

	mod:hook_safe(ui_manager, "cb_on_game_state_change", function()
		local popups = mod._profile_popups

		if popups and type(popups.dismiss_all) == "function" then
			popups.dismiss_all()
		end
	end)
end

Popups.install_state_change_hook()
mod._install_profile_popup_hooks = Popups.install_state_change_hook

mod._dismiss_profile_popup = function(id, view)
	Popups.dismiss(id, view)
end

mod._dismiss_profile_popup_for_view = function(view)
	Popups.dismiss_for_view(view)
end

Popups.show_popup = function(view, context)
	if type(context) ~= "table" then
		return
	end

	local event_manager = Managers and Managers.event

	if not event_manager or type(event_manager.trigger) ~= "function" then
		return
	end

	context.type = context.type or "default"

	local popup_ref = { id = nil }

	local function untrack_this_popup()
		local id = popup_ref.id

		if id then
			active_popups[id] = nil
			clear_view_popup_id(view, id)
		end
	end

	for _, option in ipairs(context.options or {}) do
		if type(option.callback) == "function" then
			local original_callback = option.callback

			option.callback = function(...)
				untrack_this_popup()
				return original_callback(...)
			end
		end
	end

	event_manager:trigger("event_show_ui_popup", context, function(id)
		popup_ref.id = id
		active_popups[id] = view or true

		if view then
			view._popup_id = id
		end
	end)
end

Popups.show_message = function(view, title, text)
	Popups.show_popup(view, {
		title_text_unlocalized = tostring(title or mod:localize("profile_manager_title")),
		description_text_unlocalized = tostring(text or ""),
		type = "default",
		options = {
			{
				text = "loc_popup_button_close",
				close_on_pressed = true,
				hotkey = "back",
			},
		},
	})
end

mod._show_profile_message = function(view, title, text)
	Popups.show_message(view, title, text)
end

Popups.copy_json_to_clipboard = function(view, json)
	local clipboard = rawget(_G, "Clipboard") or rawget(_G, "clipboard")

	if not clipboard or type(clipboard.put) ~= "function" then
		Popups.show_message(
			view,
			mod:localize("profile_manager_copy_failed_title"),
			mod:localize("profile_manager_copy_failed_description")
		)
		return false
	end

	clipboard.put(json)
	Popups.show_message(
		view,
		mod:localize("profile_manager_copied_title"),
		mod:localize("profile_manager_copied_description")
	)

	return true
end

Popups.show_confirmation = function(view, title, description, on_confirm)
	if type(on_confirm) ~= "function" then
		return
	end

	Popups.show_popup(view, {
		title_text_unlocalized = tostring(title or mod:localize("profile_manager_confirm_title")),
		description_text_unlocalized = tostring(description or ""),
		type = "default",
		options = {
			{
				text = "loc_popup_button_confirm",
				close_on_pressed = true,
				callback = function()
					on_confirm()
				end,
			},
			{
				text = "loc_popup_button_cancel_settings_reset_default",
				template_type = "terminal_button_small",
				close_on_pressed = true,
				hotkey = "back",
			},
		},
	})
end

Popups.refresh_profile_panel = function(view)
	local ui = Managers and Managers.ui
	local instance = nil

	if ui and type(ui.view_instance) == "function" then
		instance = ui:view_instance(Constants.PROFILE_PANEL_VIEW)
	end

	if instance and type(instance._rebuild) == "function" then
		instance:_rebuild()
	elseif view and type(view._rebuild) == "function" then
		view:_rebuild()
	end
end

Popups.refresh_profile_panel_selection = function(view)
	local ui = Managers and Managers.ui
	local instance = nil

	if ui and type(ui.view_instance) == "function" then
		instance = ui:view_instance(Constants.PROFILE_PANEL_VIEW)
	end

	instance = instance or (view and type(view._update_profile_selection) == "function" and view or nil)

	if not instance then
		return
	end

	if type(instance._update_profile_selection) == "function" then
		instance:_update_profile_selection()
	end

	if type(instance._update_selected_text) == "function" then
		instance:_update_selected_text()
	end
end

mod._profile_panel_refresh = function(view)
	Popups.refresh_profile_panel(view)
end

local function export_options(view, json)
	local options = {}
	local clipboard = rawget(_G, "Clipboard") or rawget(_G, "clipboard")

	if clipboard and type(clipboard.put) == "function" then
		options[#options + 1] = {
			text = mod:localize("profile_manager_copy_to_clipboard"),
			no_localization = true,
			close_on_pressed = true,
			callback = function()
				Popups.copy_json_to_clipboard(view, json)
			end,
		}
	end

	options[#options + 1] = {
		template_type = "text",
		no_localization = true,
		text = json,
	}

	options[#options + 1] = {
		text = "loc_popup_button_close",
		template_type = "terminal_button_small",
		close_on_pressed = true,
		hotkey = "back",
	}

	return options
end

Popups.show_export = function(view, name, settings, target_mod_name)
	local json = Utils.encode_json(Core.build_payload(name, settings, target_mod_name))
	local options = export_options(view, json)
	local description = mod:localize("profile_manager_share_description", Utils.get_display_mod_name(target_mod_name))

	Popups.show_popup(view, {
		title_text_unlocalized = mod:localize("profile_manager_export_json_title"),
		description_text_unlocalized = description,
		type = "default",
		options = options,
	})
end

Popups.show_global_export = function(view, name, mods)
	local json = Utils.encode_json(Core.build_global_payload(name, mods))
	local options = export_options(view, json)
	local description = mod:localize("profile_manager_share_description", mod:localize("profile_manager_all_mods"))

	Popups.show_popup(view, {
		title_text_unlocalized = mod:localize("profile_manager_export_global_json_title"),
		description_text_unlocalized = description,
		type = "default",
		options = options,
	})
end

Popups.copy_per_mod_selected_json = function(view, name, settings, target_mod_name)
	return Popups.copy_json_to_clipboard(view, Utils.encode_json(Core.build_payload(name, settings, target_mod_name)))
end

Popups.copy_global_selected_json = function(view, name, mods)
	return Popups.copy_json_to_clipboard(view, Utils.encode_json(Core.build_global_payload(name, mods)))
end

Popups.copy_per_mod_current_json = function(view, settings, target_mod_name)
	return Popups.copy_json_to_clipboard(
		view,
		Utils.encode_json(
			Core.build_payload(mod:localize("profile_manager_current_settings"), settings, target_mod_name)
		)
	)
end

Popups.copy_global_current_json = function(view, mods)
	return Popups.copy_json_to_clipboard(
		view,
		Utils.encode_json({
			format = Constants.GLOBAL_PROFILE_FORMAT,
			name = mod:localize("profile_manager_current_settings"),
			mods = mods,
		})
	)
end

Popups.show_import = function(view, category, target_mod_name)
	target_mod_name = Utils.resolve_mod_name(target_mod_name)

	if not target_mod_name then
		Popups.show_message(
			view,
			mod:localize("profile_manager_import_failed_title"),
			mod:localize("profile_manager_target_mod_missing")
		)
		return
	end

	local options = {
		{
			template_type = "terminal_input_field",
			keyboard_title = mod:localize("profile_manager_profile_json_title"),
		},
		{
			text = mod:localize("profile_manager_import_button"),
			no_localization = true,
			close_on_pressed = true,
			callback = function(json_text)
				local ok, decoded = Utils.decode_json(json_text)

				if not ok or type(decoded) ~= "table" then
					Popups.show_message(
						view,
						mod:localize("profile_manager_import_failed_title"),
						mod:localize("profile_manager_json_unreadable")
					)
					return
				end

				if decoded.format ~= Constants.PROFILE_FORMAT and decoded.format ~= Constants.LEGACY_PROFILE_FORMAT then
					Popups.show_message(
						view,
						mod:localize("profile_manager_import_failed_title"),
						mod:localize("profile_manager_invalid_profile_string")
					)
					return
				end

				if Utils.resolve_mod_name(decoded.mod_name) ~= Utils.resolve_mod_name(target_mod_name) then
					Popups.show_message(
						view,
						mod:localize("profile_manager_import_failed_title"),
						mod:localize(
							"profile_manager_wrong_mod",
							Utils.get_display_mod_name(decoded.mod_name),
							Utils.get_display_mod_name(target_mod_name)
						)
					)
					return
				end

				if type(decoded.settings) ~= "table" then
					Popups.show_message(
						view,
						mod:localize("profile_manager_import_failed_title"),
						mod:localize("profile_manager_no_profile_settings")
					)
					return
				end

				local name = Utils.trim(decoded.name)

				if name == "" then
					name = mod:localize("profile_manager_imported_name")
				end

				Popups.show_confirmation(
					view,
					mod:localize("profile_manager_import_title"),
					mod:localize("profile_manager_import_confirm", name, Utils.get_display_mod_name(target_mod_name)),
					function()
						local profiles, mod_profiles = Core.get_mod_profile_bucket(target_mod_name, true)

						mod_profiles[name] = Core.preserve_assignment_fields(mod_profiles[name], {
							settings = decoded.settings,
							imported = true,
						})
						Core.save_profile_store(profiles)
						Core.backup_mod_settings(target_mod_name, name)
						Core.apply_settings(view, target_mod_name, decoded.settings, name)
						Popups.refresh_profile_panel(view)
					end
				)
			end,
		},
		{
			text = "loc_popup_button_cancel_settings_reset_default",
			template_type = "terminal_button_small",
			close_on_pressed = true,
			hotkey = "back",
		},
	}

	Popups.show_popup(view, {
		title_text_unlocalized = mod:localize("profile_manager_import_json_title"),
		description_text_unlocalized = mod:localize("profile_manager_import_json_description"),
		type = "default",
		options = options,
	})
end

Popups.show_global_import = function(view)
	local options = {
		{
			template_type = "terminal_input_field",
			keyboard_title = mod:localize("profile_manager_global_json_title"),
		},
		{
			text = mod:localize("profile_manager_import_button"),
			no_localization = true,
			close_on_pressed = true,
			callback = function(json_text)
				local ok, decoded = Utils.decode_json(json_text)

				if not ok or type(decoded) ~= "table" then
					Popups.show_message(
						view,
						mod:localize("profile_manager_import_failed_title"),
						mod:localize("profile_manager_json_unreadable")
					)
					return
				end

				if
					decoded.format ~= Constants.GLOBAL_PROFILE_FORMAT
					and decoded.format ~= Constants.LEGACY_GLOBAL_PROFILE_FORMAT
				then
					Popups.show_message(
						view,
						mod:localize("profile_manager_import_failed_title"),
						mod:localize("profile_manager_invalid_global_string")
					)
					return
				end

				local mods = Core.normalize_global_mods(decoded.mods)

				if not mods then
					Popups.show_message(
						view,
						mod:localize("profile_manager_import_failed_title"),
						mod:localize("profile_manager_no_mod_settings")
					)
					return
				end

				local name = Utils.trim(decoded.name)

				if name == "" then
					name = mod:localize("profile_manager_imported_global_name")
				end

				Popups.show_confirmation(
					view,
					mod:localize("profile_manager_import_global_title"),
					mod:localize(
						"profile_manager_import_global_confirm",
						name,
						mod:localize("profile_manager_all_mods")
					),
					function()
						local profiles = Core.get_global_profile_store()

						profiles[name] = Core.preserve_assignment_fields(profiles[name], {
							mods = mods,
							imported = true,
						})
						Core.save_global_profile_store(profiles)
						Core.backup_global_settings(name)
						Core.apply_global_settings(view, mods, name)
						Popups.refresh_profile_panel(view)
					end
				)
			end,
		},
		{
			text = "loc_popup_button_cancel_settings_reset_default",
			template_type = "terminal_button_small",
			close_on_pressed = true,
			hotkey = "back",
		},
	}

	Popups.show_popup(view, {
		title_text_unlocalized = mod:localize("profile_manager_import_global_json_title"),
		description_text_unlocalized = mod:localize("profile_manager_import_global_json_description"),
		type = "default",
		options = options,
	})
end

Popups.show_save = function(view, category, target_mod_name)
	target_mod_name = Utils.resolve_mod_name(target_mod_name)

	if not target_mod_name then
		Popups.show_message(
			view,
			mod:localize("profile_manager_save_failed_title"),
			mod:localize("profile_manager_target_mod_missing")
		)
		return
	end

	local options = {
		{
			template_type = "terminal_input_field",
			max_length = 60,
			keyboard_title = mod:localize("profile_manager_profile_name_title"),
		},
		{
			text = mod:localize("profile_manager_save_button"),
			no_localization = true,
			close_on_pressed = true,
			callback = function(name_text)
				local name = Utils.trim(name_text)

				if name == "" then
					Popups.show_message(
						view,
						mod:localize("profile_manager_save_failed_title"),
						mod:localize("profile_manager_enter_name")
					)
					return
				end

				local function do_save()
					local settings = Core.capture_settings(target_mod_name)

					if not settings then
						Popups.show_message(
							view,
							mod:localize("profile_manager_save_failed_title"),
							mod:localize("profile_manager_target_mod_missing")
						)
						return
					end

					local profiles, mod_profiles = Core.get_mod_profile_bucket(target_mod_name, true)

					mod_profiles[name] = Core.preserve_assignment_fields(mod_profiles[name], {
						settings = settings,
					})
					Core.save_profile_store(profiles)
					Popups.refresh_profile_panel(view)
					Popups.show_message(
						view,
						mod:localize("profile_manager_saved_title"),
						mod:localize("profile_manager_saved", name)
					)
				end

				local _, mod_profiles = Core.get_mod_profile_bucket(target_mod_name, false)

				if mod_profiles and mod_profiles[name] then
					Popups.show_confirmation(
						view,
						mod:localize("profile_manager_overwrite_title"),
						mod:localize("profile_manager_overwrite", name),
						do_save
					)
				else
					do_save()
				end
			end,
		},
		{
			text = "loc_popup_button_cancel_settings_reset_default",
			template_type = "terminal_button_small",
			close_on_pressed = true,
			hotkey = "back",
		},
	}

	Popups.show_popup(view, {
		title_text_unlocalized = mod:localize("profile_manager_save_title"),
		description_text_unlocalized = mod:localize("profile_manager_save_description"),
		type = "default",
		options = options,
	})
end

Popups.show_global_save = function(view)
	local options = {
		{
			template_type = "terminal_input_field",
			max_length = 60,
			keyboard_title = mod:localize("profile_manager_global_name_title"),
		},
		{
			text = mod:localize("profile_manager_save_button"),
			no_localization = true,
			close_on_pressed = true,
			callback = function(name_text)
				local name = Utils.trim(name_text)

				if name == "" then
					Popups.show_message(
						view,
						mod:localize("profile_manager_save_failed_title"),
						mod:localize("profile_manager_enter_name")
					)
					return
				end

				local function do_save()
					local mods = Core.capture_all_settings()

					if not mods then
						Popups.show_message(
							view,
							mod:localize("profile_manager_save_failed_title"),
							mod:localize("profile_manager_no_settings_to_save")
						)
						return
					end

					local profiles = Core.get_global_profile_store()

					profiles[name] = Core.preserve_assignment_fields(profiles[name], {
						mods = mods,
					})
					Core.save_global_profile_store(profiles)
					Popups.refresh_profile_panel(view)
					Popups.show_message(
						view,
						mod:localize("profile_manager_saved_title"),
						mod:localize("profile_manager_saved_global", name)
					)
				end

				local profiles = Core.get_global_profile_store()

				if profiles[name] then
					Popups.show_confirmation(
						view,
						mod:localize("profile_manager_overwrite_title"),
						mod:localize("profile_manager_overwrite_global", name),
						do_save
					)
				else
					do_save()
				end
			end,
		},
		{
			text = "loc_popup_button_cancel_settings_reset_default",
			template_type = "terminal_button_small",
			close_on_pressed = true,
			hotkey = "back",
		},
	}

	Popups.show_popup(view, {
		title_text_unlocalized = mod:localize("profile_manager_save_global_title"),
		description_text_unlocalized = mod:localize(
			"profile_manager_save_global_description",
			mod:localize("profile_manager_all_mods")
		),
		type = "default",
		options = options,
	})
end

Popups.show_profile_options = function(view, category, target_mod_name, name)
	local _, mod_profiles = Core.get_mod_profile_bucket(target_mod_name, false)
	local profile = mod_profiles and mod_profiles[name] or nil

	if type(profile) ~= "table" or type(profile.settings) ~= "table" then
		Popups.show_message(
			view,
			mod:localize("profile_manager_error_title"),
			mod:localize("profile_manager_not_found", tostring(name))
		)
		return
	end

	local options = {
		{
			text = mod:localize("profile_manager_apply_option", name),
			no_localization = true,
			close_on_pressed = true,
			callback = function()
				Popups.show_confirmation(
					view,
					mod:localize("profile_manager_apply_title"),
					mod:localize("profile_manager_apply_confirm", name, Utils.get_display_mod_name(target_mod_name)),
					function()
						Core.apply_settings(view, target_mod_name, profile.settings, name)
					end
				)
			end,
		},
		{
			text = mod:localize("profile_manager_export_option", name),
			no_localization = true,
			close_on_pressed = true,
			callback = function()
				Popups.show_export(view, name, profile.settings, target_mod_name)
			end,
		},
		{
			text = mod:localize("profile_manager_delete_option", name),
			no_localization = true,
			close_on_pressed = true,
			callback = function()
				Popups.show_confirmation(
					view,
					mod:localize("profile_manager_delete_title"),
					mod:localize("profile_manager_delete_confirm", name),
					function()
						local current_profiles, current_mod_profiles =
							Core.get_mod_profile_bucket(target_mod_name, false)

						if current_mod_profiles then
							current_mod_profiles[name] = nil
							Core.save_profile_store(current_profiles)
						end

						Popups.refresh_profile_panel(view)
					end
				)
			end,
		},
		{
			text = "loc_view_back",
			template_type = "terminal_button_small",
			close_on_pressed = true,
			hotkey = "back",
			callback = function()
				mod.open_profile_manager(view, category)
			end,
		},
	}

	Popups.show_popup(view, {
		title_text_unlocalized = tostring(name),
		description_text_unlocalized = mod:localize(
			"profile_manager_description",
			Utils.get_display_mod_name(target_mod_name)
		),
		type = "default",
		options = options,
	})
end

Popups.show_global_profile_options = function(view, name)
	local profiles = Core.get_global_profile_store()
	local profile = profiles[name]
	local mods = type(profile) == "table" and Core.normalize_global_mods(profile.mods) or nil

	if not mods then
		Popups.show_message(
			view,
			mod:localize("profile_manager_error_title"),
			mod:localize("profile_manager_global_not_found", tostring(name))
		)
		return
	end

	local options = {
		{
			text = mod:localize("profile_manager_apply_option", name),
			no_localization = true,
			close_on_pressed = true,
			callback = function()
				Popups.show_confirmation(
					view,
					mod:localize("profile_manager_apply_global_title"),
					mod:localize("profile_manager_apply_global_confirm", name, mod:localize("profile_manager_all_mods")),
					function()
						Core.apply_global_settings(view, mods, name)
					end
				)
			end,
		},
		{
			text = mod:localize("profile_manager_export_option", name),
			no_localization = true,
			close_on_pressed = true,
			callback = function()
				Popups.show_global_export(view, name, mods)
			end,
		},
		{
			text = mod:localize("profile_manager_delete_option", name),
			no_localization = true,
			close_on_pressed = true,
			callback = function()
				Popups.show_confirmation(
					view,
					mod:localize("profile_manager_delete_title"),
					mod:localize("profile_manager_delete_global_confirm", name),
					function()
						local current_profiles = Core.get_global_profile_store()

						current_profiles[name] = nil
						Core.save_global_profile_store(current_profiles)
						Popups.refresh_profile_panel(view)
					end
				)
			end,
		},
		{
			text = "loc_view_back",
			template_type = "terminal_button_small",
			close_on_pressed = true,
			hotkey = "back",
			callback = function()
				mod.open_global_profile_manager(view)
			end,
		},
	}

	Popups.show_popup(view, {
		title_text_unlocalized = tostring(name),
		description_text_unlocalized = mod:localize("profile_manager_global_description"),
		type = "default",
		options = options,
	})
end

mod.decode_global_profile_settings = function(data)
	local decoded = data

	if type(data) == "string" then
		local ok

		ok, decoded = Utils.decode_json(data)

		if not ok then
			return nil
		end
	end

	if type(decoded) ~= "table" then
		return nil
	end

	if
		decoded.format
		and decoded.format ~= Constants.GLOBAL_PROFILE_FORMAT
		and decoded.format ~= Constants.LEGACY_GLOBAL_PROFILE_FORMAT
	then
		return nil
	end

	return Core.normalize_global_mods(decoded.mods or decoded.settings or decoded)
end

mod.apply_global_profile_settings = function(mods, name)
	if type(mods) ~= "table" or not next(mods) then
		return false
	end

	Core.backup_global_settings(name)
	Core.apply_global_settings(nil, mods, nil)

	return true
end
