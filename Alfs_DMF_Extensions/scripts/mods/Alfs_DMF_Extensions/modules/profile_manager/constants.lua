local mod = get_mod("Alfs_DMF_Extensions")

local Constants = mod._profile_constants or {}
mod._profile_constants = Constants

Constants.PROFILE_SETTING = "profile_manager_profiles"
Constants.PROFILES_SETTING = "enable_profiles"
Constants.PROFILE_FORMAT = "alfs_dmf_extensions_profile_v1"
Constants.GLOBAL_PROFILE_SETTING = "profile_manager_global_profiles"
Constants.GLOBAL_PROFILE_FORMAT = "alfs_dmf_extensions_global_profile_v1"

Constants.LEGACY_PROFILE_SETTING = "preset_editor_presets"
Constants.LEGACY_GLOBAL_PROFILE_SETTING = "preset_editor_global_presets"
Constants.LEGACY_PROFILE_FORMAT = "alfs_dmf_extensions_preset_v1"
Constants.LEGACY_GLOBAL_PROFILE_FORMAT = "alfs_dmf_extensions_global_preset_v1"
Constants.LEGACY_ENABLE_PROFILES_SETTING = "enable_presets"
Constants.LEGACY_ENABLE_PROFILE_NOTIFICATION_SETTING = "enable_preset_load_notification"

Constants.MOD_COG_ID = "profile_mod_cog"
Constants.GLOBAL_COG_ID = "global_profile_cog"
Constants.COG_SIZE = 32
Constants.COG_GAP = 6
Constants.COG_Y = 14
Constants.PIN_COG_Y_OFFSET = 4
Constants.GLOBAL_COG_Y = -30
Constants.PIN_SIZE = 44
Constants.COG_MATERIAL = "content/ui/materials/backgrounds/scanner/scanner_map_greek_14"

Constants.PROFILE_PANEL_VIEW = "alfs_profile_manager_panel_view"
Constants.PROFILE_PANEL_PATH = "Alfs_DMF_Extensions/scripts/mods/Alfs_DMF_Extensions/modules/profile_manager/panel/view"
Constants.PROFILE_PANEL_BLUR = 1.1

Constants.COG_NORMAL_COLOR = { 255, 226, 199, 126 }
Constants.COG_HOVER_COLOR = Color.ui_brown_super_light and Color.ui_brown_super_light(255, true)
	or Color.terminal_text_header_selected(nil, true)

Constants.COLORS = {
	normal = Constants.COG_NORMAL_COLOR,
	hover = Constants.COG_HOVER_COLOR,
	background = Color.terminal_background(nil, true),
	background_hover = Color.terminal_background_gradient(nil, true),
	background_selected = Color.terminal_background_gradient_selected(nil, true),
	frame = Color.terminal_corner(nil, true),
	frame_hover = Color.terminal_corner_hover(nil, true),
	frame_selected = Color.terminal_frame_selected(nil, true),
}
