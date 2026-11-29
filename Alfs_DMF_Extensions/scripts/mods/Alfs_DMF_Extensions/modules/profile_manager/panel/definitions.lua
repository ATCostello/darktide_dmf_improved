local mod = get_mod("Alfs_DMF_Extensions")

local DropdownPassTemplates = require("scripts/ui/pass_templates/dropdown_pass_templates")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIFontSettings = require("scripts/managers/ui/ui_font_settings")
local TextInputPassTemplates = require("scripts/ui/pass_templates/text_input_pass_templates")

local Styles = mod._profile_panel_styles
local Blueprints = mod._profile_panel_blueprints
local Portraits = mod._profile_panel_portraits

local Definitions = mod._profile_panel_definitions or {}
mod._profile_panel_definitions = Definitions

local POPUP_WIDTH = 1180
local POPUP_HEIGHT = 780
local POPUP_BORDER_WIDTH = POPUP_WIDTH + 10
local POPUP_BORDER_HEIGHT = POPUP_HEIGHT + 30
local POPUP_BACKING_WIDTH = POPUP_BORDER_WIDTH
local POPUP_BACKING_HEIGHT = POPUP_BORDER_HEIGHT
local SCOPE_DROPDOWN_WIDTH = 504
local SCOPE_ROW_HEIGHT = 30
local SCOPE_MAX_VISIBLE_OPTIONS = 6
local ACTIONS_LIST_HEIGHT = 499
local ACTIONS_PIVOT_Y = 166
local CHARACTERS_ACTIONS_PIVOT_Y = 104
local CHARACTERS_ACTIONS_HEIGHT = ACTIONS_LIST_HEIGHT + ACTIONS_PIVOT_Y - CHARACTERS_ACTIONS_PIVOT_Y
local DETAIL_DROPDOWN_Y = 414
local DETAIL_PROFILE_GAP = 24
local DETAIL_UPPER_HEIGHT = DETAIL_DROPDOWN_Y - DETAIL_PROFILE_GAP - CHARACTERS_ACTIONS_PIVOT_Y
local DETAIL_AVAILABLE_Y = DETAIL_DROPDOWN_Y + SCOPE_ROW_HEIGHT + 24
local DETAIL_AVAILABLE_HEIGHT = ACTIONS_PIVOT_Y + ACTIONS_LIST_HEIGHT - DETAIL_AVAILABLE_Y
local PANEL_MARGIN = 40
local ACTIONS_PIVOT_MARGIN = 16
local ACTIONS_FRAME_TOP_PADDING = 16
local FULL_ACTIONS_PIVOT_WIDTH = POPUP_WIDTH - PANEL_MARGIN * 2 - ACTIONS_PIVOT_MARGIN
local TAB_WIDTH = 360
local TAB_HEIGHT = 52
local TAB_GAP = 20
local TAB_DIVIDER_WIDTH = 320
local PROFILE_TAB_X = 40
local CHARACTERS_TAB_X = PROFILE_TAB_X + TAB_WIDTH + TAB_GAP
local PROFILE_VIEW_TOOLS_Y = 106
local PROFILE_VIEW_TOOLS_HEIGHT = 36
local PROFILE_VIEW_HEADER_HEIGHT = 24
local PROFILE_VIEW_HEADER_Y = PROFILE_VIEW_TOOLS_Y + PROFILE_VIEW_TOOLS_HEIGHT + 4
local PROFILE_VIEW_FRAME_TOP = PROFILE_VIEW_HEADER_Y + PROFILE_VIEW_HEADER_HEIGHT + 4
local PROFILE_VIEW_ACTIONS_Y = PROFILE_VIEW_FRAME_TOP + ACTIONS_FRAME_TOP_PADDING
local PROFILE_VIEW_ACTIONS_HEIGHT = ACTIONS_PIVOT_Y + ACTIONS_LIST_HEIGHT - PROFILE_VIEW_ACTIONS_Y - ACTIONS_FRAME_TOP_PADDING
local PROFILE_VIEW_SEARCH_WIDTH = 560
local PROFILE_VIEW_COMPARE_WIDTH = 300

Definitions.POPUP_WIDTH = POPUP_WIDTH
Definitions.POPUP_HEIGHT = POPUP_HEIGHT
Definitions.POPUP_BORDER_WIDTH = POPUP_BORDER_WIDTH
Definitions.POPUP_BORDER_HEIGHT = POPUP_BORDER_HEIGHT
Definitions.SCOPE_DROPDOWN_SIZE = { SCOPE_DROPDOWN_WIDTH, SCOPE_ROW_HEIGHT }
Definitions.SCOPE_MAX_VISIBLE_OPTIONS = SCOPE_MAX_VISIBLE_OPTIONS
Definitions.SCOPE_DROPDOWN_ROWS = SCOPE_MAX_VISIBLE_OPTIONS
Definitions.ACTIONS_FRAME_TOP_PADDING = ACTIONS_FRAME_TOP_PADDING
Definitions.CHARACTERS_ACTIONS_PIVOT_Y = CHARACTERS_ACTIONS_PIVOT_Y
Definitions.CHARACTERS_ACTIONS_HEIGHT = CHARACTERS_ACTIONS_HEIGHT
Definitions.PROFILE_VIEW_ACTIONS_Y = PROFILE_VIEW_ACTIONS_Y
Definitions.PROFILE_VIEW_ACTIONS_HEIGHT = PROFILE_VIEW_ACTIONS_HEIGHT
Definitions.DETAIL_UPPER_HEIGHT = DETAIL_UPPER_HEIGHT
Definitions.DETAIL_PROFILE_GAP = DETAIL_PROFILE_GAP
Definitions.DETAIL_DROPDOWN_Y = DETAIL_DROPDOWN_Y
Definitions.DETAIL_AVAILABLE_Y = DETAIL_AVAILABLE_Y
Definitions.DETAIL_AVAILABLE_HEIGHT = DETAIL_AVAILABLE_HEIGHT
Definitions.DETAIL_DROPDOWN_X = 48
Definitions.DEFAULT_DROPDOWN_X = 40
Definitions.DEFAULT_DROPDOWN_Y = 96
Definitions.DEFAULT_SCOPE_LABEL_Y = 126
Definitions.DETAIL_SCOPE_LABEL_Y = DETAIL_DROPDOWN_Y + SCOPE_ROW_HEIGHT + 2

local function ease(progress)
	return math.easeCubic and math.easeCubic(progress) or progress
end

local function clone_pass_template(template)
	local utils = mod._profile_utils

	if utils and type(utils.clone) == "function" then
		return utils.clone(template)
	end

	return template
end

local function text_style(font_size, offset, text_color, alignment, size)
	return Styles.make_text_style(font_size, offset, text_color, alignment, size)
end

local scenegraph_definition = {
	screen = {
		scale = "fit",
		size = { 1920, 1080 },
		position = { 0, 0, 100 },
	},
	popup = {
		parent = "screen",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { POPUP_WIDTH, POPUP_HEIGHT },
		position = { 0, -8, 101 },
	},
	popup_backing_box = {
		parent = "popup",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { POPUP_BACKING_WIDTH, POPUP_BACKING_HEIGHT },
		position = { 0, 0, -3 },
	},
	popup_background = {
		parent = "popup",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { POPUP_BORDER_WIDTH, POPUP_BORDER_HEIGHT },
		position = { 0, 0, -2 },
	},
	popup_frame = {
		parent = "popup",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { POPUP_BORDER_WIDTH, POPUP_BORDER_HEIGHT },
		position = { 0, 0, -1 },
	},
	title_divider = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { TAB_DIVIDER_WIDTH, 26 },
		position = { PROFILE_TAB_X + (TAB_WIDTH - TAB_DIVIDER_WIDTH) * 0.5, 75, 2 },
	},
	title_tab_profiles = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { TAB_WIDTH, TAB_HEIGHT },
		position = { PROFILE_TAB_X, 20, 2 },
	},
	title_tab_characters = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { TAB_WIDTH, TAB_HEIGHT },
		position = { CHARACTERS_TAB_X, 20, 2 },
	},
	header_rule = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "center",
		size = { 1100, 1 },
		position = { 0, 142, 2 },
	},
	bottom_rule = {
		parent = "popup",
		vertical_alignment = "bottom",
		horizontal_alignment = "center",
		size = { 1100, 1 },
		position = { 0, -100, 2 },
	},
	scope_dropdown = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { SCOPE_DROPDOWN_WIDTH, SCOPE_ROW_HEIGHT },
		position = { 40, 96, 4 },
	},
	scope_label = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { SCOPE_DROPDOWN_WIDTH, 16 },
		position = { 40, 126, 2 },
	},
	selected_profile_text = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "right",
		size = { 260, 40 },
		position = { -40, 96, 2 },
	},
	profile_view_tools = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { FULL_ACTIONS_PIVOT_WIDTH, PROFILE_VIEW_TOOLS_HEIGHT },
		position = { 48, PROFILE_VIEW_TOOLS_Y, 4 },
	},
	profile_view_search = {
		parent = "profile_view_tools",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { PROFILE_VIEW_SEARCH_WIDTH, PROFILE_VIEW_TOOLS_HEIGHT },
		position = { 0, 0, 0 },
	},
	profile_view_compare = {
		parent = "profile_view_tools",
		vertical_alignment = "top",
		horizontal_alignment = "right",
		size = { PROFILE_VIEW_COMPARE_WIDTH, PROFILE_VIEW_TOOLS_HEIGHT },
		position = { 0, 0, 0 },
	},
	profile_view_header = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { FULL_ACTIONS_PIVOT_WIDTH, PROFILE_VIEW_HEADER_HEIGHT },
		position = { 48, PROFILE_VIEW_HEADER_Y, 4 },
	},
	list_frame = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { 420, 531 },
		position = { 40, 150, 2 },
	},
	actions_frame = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "right",
		size = { 660, 531 },
		position = { -40, 150, 2 },
	},
	profile_list_pivot = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { 404, 499 },
		position = { 48, 166, 2 },
	},
	actions_pivot = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "right",
		size = { 644, ACTIONS_LIST_HEIGHT },
		position = { -48, ACTIONS_PIVOT_Y, 2 },
	},
	available_pivot = {
		parent = "popup",
		vertical_alignment = "top",
		horizontal_alignment = "right",
		size = { FULL_ACTIONS_PIVOT_WIDTH, DETAIL_AVAILABLE_HEIGHT },
		position = { -48, DETAIL_AVAILABLE_Y, 2 },
	},
	bottom_actions = {
		parent = "popup",
		vertical_alignment = "bottom",
		horizontal_alignment = "left",
		size = { 1100, 56 },
		position = { 40, -38, 2 },
	},
	bottom_save = {
		parent = "bottom_actions",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { 260, 48 },
		position = { 0, 0, 1 },
	},
	bottom_import = {
		parent = "bottom_actions",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { 260, 48 },
		position = { 280, 0, 1 },
	},
	bottom_export_current = {
		parent = "bottom_actions",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { 260, 48 },
		position = { 560, 0, 1 },
	},
	bottom_close = {
		parent = "bottom_actions",
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = { 260, 48 },
		position = { 840, 0, 1 },
	},
}

local tabs = {
	{
		name = "title_tab_profiles",
		action = "profiles",
		text_key = "profile_manager_tab_profiles",
		tooltip_key = "profile_manager_profiles_tab_tooltip",
		x = PROFILE_TAB_X,
	},
	{
		name = "title_tab_characters",
		action = "characters_overview",
		text_key = "profile_manager_tab_characters",
		tooltip_key = "profile_manager_characters_view_tooltip",
		x = CHARACTERS_TAB_X,
	},
}

local bottom_buttons = {
	{
		name = "bottom_save",
		action = "save",
		text_key = "profile_manager_save",
		tooltip_key = "profile_manager_save_tooltip",
		size = { 260, 48 },
	},
	{
		name = "bottom_import",
		action = "import",
		text_key = "profile_manager_import",
		tooltip_key = "profile_manager_import_tooltip",
		size = { 260, 48 },
	},
	{
		name = "bottom_export_current",
		action = "export_current",
		text_key = "profile_manager_export_current",
		tooltip_key = "profile_manager_export_current_tooltip",
		size = { 260, 48 },
	},
	{
		name = "bottom_close",
		action = "close_back",
		text_key = "profile_manager_close",
		tooltip_key = "profile_manager_close_tooltip",
		size = { 260, 48 },
	},
}

local widget_draw_order = {
	"popup_backing_box",
	"popup_background",
	"popup_frame",
	"list_frame",
	"actions_frame",
	"title_divider",
	"title_tab_profiles",
	"title_tab_characters",
	"header_rule",
	"bottom_rule",
	"scope_dropdown",
	"scope_label",
	"selected_profile_text",
	"profile_view_search",
	"profile_view_compare",
	"profile_view_header",
	"bottom_save",
	"bottom_import",
	"bottom_export_current",
	"bottom_close",
}

local tooltip_background_color = Styles.copy_color(Styles.COLORS.tooltip_background)
local tooltip_gradient_color = Styles.copy_color(Styles.COLORS.tooltip_gradient)
local tooltip_frame_color = Styles.copy_color(Styles.COLORS.frame)
local tooltip_text_color = Styles.copy_color(Styles.COLORS.text)
local tooltip_accent_color = Styles.copy_color(Styles.COLORS.normal)
local tooltip_cog_color = Styles.copy_color(Styles.COLORS.normal)

tooltip_cog_color[1] = 45

local function tooltip_color_change(color, visible_alpha)
	return function(content, style)
		Styles.set_color(style.color, color)
		style.color[1] = content.visible and (visible_alpha or color[1]) or 0
	end
end

local tooltip_shadow_pass = Styles.shadow_pass("tooltip_shadow", { 12, 12 }, Styles.COLORS.tooltip_shadow)
tooltip_shadow_pass.change_function = tooltip_color_change(Styles.COLORS.tooltip_shadow, 210)

local tooltip_inner_shadow_pass = Styles.inner_shadow_pass("tooltip_inner_shadow")
tooltip_inner_shadow_pass.change_function = tooltip_color_change(Styles.COLORS.inner_shadow, 150)

local tooltip_text_style = text_style(16, { 18, 0, 4 }, tooltip_text_color, "left", { 300, 30 })
tooltip_text_style.font_type = "machine_medium"

local tooltip_definitions = {
	scenegraph_definition = {
		screen = {
			scale = "fit",
			size = { 1920, 1080 },
			position = { 0, 0, 100 },
		},
		popup = {
			parent = "screen",
			horizontal_alignment = "center",
			vertical_alignment = "center",
			size = { POPUP_WIDTH, POPUP_HEIGHT },
			position = { 0, -8, 101 },
		},
		tooltip = {
			parent = "popup",
			horizontal_alignment = "right",
			vertical_alignment = "top",
			size = { 380, 44 },
			position = { -40, 28, 5 },
		},
	},
	widget_definitions = {
		tooltip = UIWidget.create_definition({
			tooltip_shadow_pass,
			{
				pass_type = "texture",
				style_id = "background",
				value = "content/ui/materials/backgrounds/default_square",
				style = {
					color = Styles.copy_color(tooltip_background_color),
					scale_to_material = true,
					offset = { 0, 0, 0 },
				},
				change_function = tooltip_color_change(tooltip_background_color, 250),
			},
			{
				pass_type = "texture",
				style_id = "gradient",
				value = "content/ui/materials/gradients/gradient_vertical",
				style = {
					color = Styles.copy_color(tooltip_gradient_color),
					scale_to_material = true,
					offset = { 0, 0, 1 },
				},
				change_function = tooltip_color_change(tooltip_gradient_color, 80),
			},
			tooltip_inner_shadow_pass,
			{
				pass_type = "texture",
				style_id = "top_line",
				value = "content/ui/materials/dividers/horizontal_dynamic_upper",
				style = {
					color = Styles.copy_color(tooltip_frame_color),
					horizontal_alignment = "center",
					vertical_alignment = "top",
					scale_to_material = true,
					size = { 380, 6 },
					offset = { 0, 0, 1 },
				},
				change_function = tooltip_color_change(tooltip_frame_color, 150),
			},
			{
				pass_type = "texture",
				style_id = "bottom_line",
				value = "content/ui/materials/dividers/horizontal_dynamic_lower",
				style = {
					color = Styles.copy_color(tooltip_frame_color),
					horizontal_alignment = "center",
					vertical_alignment = "bottom",
					scale_to_material = true,
					size = { 380, 6 },
					offset = { 0, 0, 1 },
				},
				change_function = tooltip_color_change(tooltip_frame_color, 150),
			},
			{
				pass_type = "texture",
				style_id = "frame",
				value = "content/ui/materials/frames/frame_tile_2px",
				style = {
					color = Styles.copy_color(tooltip_frame_color),
					scale_to_material = true,
					offset = { 0, 0, 2 },
				},
				change_function = tooltip_color_change(tooltip_frame_color, 255),
			},
			{
				pass_type = "texture",
				style_id = "corner",
				value = "content/ui/materials/frames/frame_corner_2px",
				style = {
					color = Styles.copy_color(tooltip_frame_color),
					scale_to_material = true,
					offset = { 0, 0, 2 },
				},
				change_function = tooltip_color_change(tooltip_frame_color, 255),
			},
			{
				pass_type = "rect",
				style_id = "accent_left",
				style = {
					color = Styles.copy_color(tooltip_accent_color),
					horizontal_alignment = "left",
					vertical_alignment = "center",
					size = { 4, 24 },
					offset = { 6, 0, 3 },
				},
				change_function = tooltip_color_change(tooltip_accent_color, 180),
			},
			{
				pass_type = "rect",
				style_id = "accent_right",
				style = {
					color = Styles.copy_color(tooltip_accent_color),
					horizontal_alignment = "right",
					vertical_alignment = "center",
					size = { 4, 24 },
					offset = { -6, 0, 3 },
				},
				change_function = tooltip_color_change(tooltip_accent_color, 180),
			},
			{
				pass_type = "slug_icon",
				style_id = "cog",
				value = "content/ui/vector_textures/symbols/cog_skull_01",
				style = {
					color = Styles.copy_color(tooltip_cog_color),
					horizontal_alignment = "right",
					vertical_alignment = "center",
					size = { 28, 28 },
					offset = { -8, 0, 4 },
				},
				change_function = tooltip_color_change(tooltip_cog_color, 45),
			},
			{
				pass_type = "text",
				value = "",
				value_id = "tooltip_text",
				style_id = "tooltip_text",
				style = tooltip_text_style,
				change_function = function(content, style)
					Styles.set_color(style.text_color, tooltip_text_color)
					style.text_color[1] = content.visible and 255 or 0
				end,
			},
		}, "tooltip"),
	},
}

local function tab_text_style()
	local style = table.clone(UIFontSettings.header_2 or UIFontSettings.header_1 or UIFontSettings.button_primary or {})

	style.font_size = 40
	style.font_type = "machine_medium"
	style.text_horizontal_alignment = "center"
	style.text_vertical_alignment = "center"
	style.horizontal_alignment = "center"
	style.vertical_alignment = "center"
	style.offset = { 0, 0, 2 }
	style.size = { TAB_WIDTH, TAB_HEIGHT }
	style.text_fit_with = true
	style.text_color = Styles.copy_color(Styles.COLORS.muted)
	style.rest_color = Styles.copy_color(Styles.COLORS.muted)
	style.hover_color = Styles.copy_color(Styles.COLORS.text_hover)
	style.selected_color = Styles.copy_color(Styles.COLORS.title)

	return style
end

local function tab_passes()
	return {
		{
			pass_type = "hotspot",
			content_id = "hotspot",
			content = { use_is_focused = true },
		},
		{
			pass_type = "text",
			value = "",
			value_id = "text",
			style_id = "text",
			style = tab_text_style(),
			change_function = function(content, style)
				Styles.state_color(content, style)
			end,
		},
	}
end

local function compare_checkbox_passes()
	local passes = Styles.button_passes("left", 18, { 38, 0, 6 })
	local checkbox_bg = Styles.copy_color(Styles.COLORS.background)

	checkbox_bg[1] = 220

	passes[#passes + 1] = {
		pass_type = "rect",
		style_id = "checkbox_box",
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "center",
			size = { 20, 20 },
			offset = { 10, 0, 5 },
			color = Styles.copy_color(checkbox_bg),
		},
		change_function = function(content, style)
			local base = content.checked and Styles.COLORS.gradient_selected or checkbox_bg

			Styles.set_color(style.color, base)
		end,
	}
	passes[#passes + 1] = {
		pass_type = "texture",
		style_id = "checkbox_frame",
		value = Styles.materials.frame_tile,
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "center",
			size = { 20, 20 },
			offset = { 10, 0, 6 },
			color = Styles.copy_color(Styles.COLORS.line),
		},
		change_function = function(content, style)
			Styles.set_color(style.color, content.checked and Styles.COLORS.normal or Styles.COLORS.line)
		end,
	}
	local check_mark_style = Styles.make_text_style(
		20,
		{ 10, 0, 7 },
		Styles.COLORS.normal,
		"center",
		{ 20, PROFILE_VIEW_TOOLS_HEIGHT }
	)
	check_mark_style.horizontal_alignment = "left"

	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "check_mark",
		value = "\226\156\147",
		style = check_mark_style,
		visibility_function = function(content)
			return content.checked == true
		end,
	}

	return passes
end

local selected_text_style = text_style(18, { 0, 0, 2 }, Styles.COLORS.normal, "right", { 260, 40 })

local profile_view_header_style = text_style(
	18,
	{ 0, 0, 2 },
	Styles.COLORS.normal,
	"left",
	{ FULL_ACTIONS_PIVOT_WIDTH, PROFILE_VIEW_HEADER_HEIGHT }
)
profile_view_header_style.text_fit_with = true

local scope_label_style = text_style(14, { 0, 0, 2 }, Styles.COLORS.normal, "left", { SCOPE_DROPDOWN_WIDTH, 16 })
scope_label_style.text_fit_with = true

local dropdown_passes = Styles.customize_dropdown(
	DropdownPassTemplates.settings_dropdown(
		SCOPE_DROPDOWN_WIDTH,
		SCOPE_ROW_HEIGHT,
		SCOPE_DROPDOWN_WIDTH,
		SCOPE_MAX_VISIBLE_OPTIONS,
		false
	)
)

local popup_background_style = {
	horizontal_alignment = "center",
	vertical_alignment = "center",
	scale_to_material = true,
	offset = { 0, 0, 0 },
	size = { POPUP_BORDER_WIDTH, POPUP_BORDER_HEIGHT },
	size_addition = { 18, 24 },
	color = Color.terminal_grid_background(255, true),
}

local backing_solid_color = Color.terminal_background and Color.terminal_background(255, true)
	or Color.terminal_grid_background(255, true)
local backing_gradient_color = Color.terminal_background_gradient and Color.terminal_background_gradient(0, true)
	or Color.terminal_grid_background(0, true)
local backing_cog_color = Styles.copy_color(Styles.COLORS.normal)

backing_cog_color[1] = 25

local popup_backing_passes = {
	Styles.shadow_pass("popup_shadow", { 24, 24 }, Styles.COLORS.popup_shadow),
	{
		pass_type = "rect",
		style_id = "solid",
		style = {
			horizontal_alignment = "center",
			vertical_alignment = "center",
			offset = { 0, 0, 0 },
			color = backing_solid_color,
		},
	},
	{
		pass_type = "texture",
		style_id = "gradient",
		value = "content/ui/materials/masks/gradient_horizontal_sides_dynamic_02",
		style = {
			horizontal_alignment = "center",
			vertical_alignment = "center",
			scale_to_material = true,
			size_addition = { 150, -2 },
			offset = { -20, 0, 1 },
			color = backing_gradient_color,
		},
	},
	Styles.inner_shadow_pass("popup_inner_shadow"),
	{
		pass_type = "slug_icon",
		style_id = "settings_cog",
		value = "content/ui/vector_textures/symbols/cog_skull_01",
		style = {
			horizontal_alignment = "right",
			vertical_alignment = "center",
			size = { 360, 360 },
			offset = { -40, 0, 2 },
			color = backing_cog_color,
		},
	},
}

for _, pass in
	ipairs(Styles.frame_passes("content/ui/materials/frames/frame_tile_2px", Styles.COLORS.frame, Styles.COLORS.corner))
do
	popup_backing_passes[#popup_backing_passes + 1] = pass
end

local function divider_pass(material, vertical_alignment, height, offset_y)
	return {
		pass_type = "texture",
		style_id = "frame_" .. vertical_alignment,
		value = material,
		style = {
			horizontal_alignment = "center",
			vertical_alignment = vertical_alignment,
			scale_to_material = true,
			size = { POPUP_BORDER_WIDTH + 120, height + 70 },
			size_addition = { 0, 0 },
			offset = { 0, offset_y, 3 },
		},
	}
end

local widget_definitions = {
	popup_backing_box = UIWidget.create_definition(
		popup_backing_passes,
		"popup_backing_box",
		nil,
		{ POPUP_BACKING_WIDTH, POPUP_BACKING_HEIGHT }
	),
	popup_background = UIWidget.create_definition({
		{
			pass_type = "texture",
			style_id = "terminal",
			value = "content/ui/materials/backgrounds/terminal_basic",
			style = popup_background_style,
		},
		divider_pass("content/ui/materials/frames/premium_store/details_upper", "top", 66, -102),
		divider_pass("content/ui/materials/frames/premium_store/details_lower_basic", "bottom", 82, 48),
	}, "popup_background"),
	popup_frame = UIWidget.create_definition(
		Styles.frame_passes("content/ui/materials/frames/frame_tile_2px", Styles.COLORS.line, Styles.COLORS.corner),
		"popup_frame"
	),
	list_frame = UIWidget.create_definition(
		Styles.frame_passes("content/ui/materials/frames/frame_tile_2px", Styles.COLORS.line, Styles.COLORS.corner),
		"list_frame"
	),
	actions_frame = UIWidget.create_definition(
		Styles.frame_passes("content/ui/materials/frames/frame_tile_2px", Styles.COLORS.line, Styles.COLORS.corner),
		"actions_frame"
	),
	title_divider = UIWidget.create_definition({
		{
			pass_type = "texture",
			value = "content/ui/materials/effects/wide_upward_glow",
			style_id = "glow",
			style = {
				color = Color.ui_terminal(210, true),
				horizontal_alignment = "center",
				vertical_alignment = "bottom",
				scale_to_material = true,
				size = { TAB_DIVIDER_WIDTH, 0 },
				size_addition = { -5, 0 },
				offset = { 0, -23, 1 },
			},
			change_function = function(content, style)
				local progress = content.anim_select_progress or 1
				local eased = math.easeOutCubic and math.easeOutCubic(progress) or progress

				style.color[1] = 210 * eased
				style.size_addition[2] = 72 * progress
			end,
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/dividers/skull_rendered_center_03",
			style_id = "divider",
			style = {
				color = Styles.copy_color(Styles.COLORS.title),
				horizontal_alignment = "center",
				vertical_alignment = "center",
				scale_to_material = true,
				size = { TAB_DIVIDER_WIDTH, 26 },
				offset = { 0, 0, 3 },
			},
		},
	}, "title_divider", { anim_select_progress = 1 }, { TAB_DIVIDER_WIDTH, 26 }),
	header_rule = UIWidget.create_definition({
		Styles.rule_pass("rule"),
	}, "header_rule"),
	bottom_rule = UIWidget.create_definition({
		Styles.rule_pass("rule"),
	}, "bottom_rule"),
	scope_dropdown = UIWidget.create_definition(dropdown_passes, "scope_dropdown", {
		options = {},
		options_by_value = {},
		num_visible_options = SCOPE_MAX_VISIBLE_OPTIONS,
		selected_index = nil,
		exclusive_focus = false,
		grow_downwards = true,
		value_text = "",
		internal_value = "global",
		disabled = false,
	}, Definitions.SCOPE_DROPDOWN_SIZE),
	scope_label = UIWidget.create_definition(
		{
			{
				pass_type = "text",
				value = "",
				value_id = "scope_label",
				style_id = "scope_label",
				style = scope_label_style,
			},
		},
		"scope_label",
		{
			scope_label = "",
		}
	),
	selected_profile_text = UIWidget.create_definition({
		{
			pass_type = "text",
			value = "",
			value_id = "selected_text",
			style_id = "selected_text",
			style = selected_text_style,
		},
	}, "selected_profile_text"),
	profile_view_search = UIWidget.create_definition(
		clone_pass_template(TextInputPassTemplates.terminal_input_field),
		"profile_view_search",
		{
			input_text = "",
			placeholder_text = mod:localize("profile_manager_view_search_placeholder"),
			is_writing = false,
			caret_position = 1,
			hotspot = { use_is_focused = true },
		},
		{ PROFILE_VIEW_SEARCH_WIDTH, PROFILE_VIEW_TOOLS_HEIGHT }
	),
	profile_view_compare = UIWidget.create_definition(compare_checkbox_passes(), "profile_view_compare", {
		text = mod:localize("profile_manager_view_compare"),
		original_text = mod:localize("profile_manager_view_compare"),
		tooltip_text = mod:localize("profile_manager_view_compare_tooltip"),
		checked = false,
		hotspot = {},
	}, { PROFILE_VIEW_COMPARE_WIDTH, PROFILE_VIEW_TOOLS_HEIGHT }),
	profile_view_header = UIWidget.create_definition(
		{
			{
				pass_type = "text",
				value = "",
				value_id = "text",
				style_id = "text",
				style = profile_view_header_style,
			},
		},
		"profile_view_header",
		{
			text = "",
		}
	),
}

for _, tab in ipairs(tabs) do
	widget_definitions[tab.name] = UIWidget.create_definition(tab_passes(), tab.name, {
		text = mod:localize(tab.text_key),
		tooltip_text = mod:localize(tab.tooltip_key),
		hotspot = {},
	}, { TAB_WIDTH, TAB_HEIGHT })
end

for _, button in ipairs(bottom_buttons) do
	local passes = Styles.button_passes("center", 20)

	if button.action == "save" then
		local glow_pass = Styles.glow_pass("save_pulse", { 20, 20 }, Styles.COLORS.accent_edge)

		glow_pass.visibility_function = function(content)
			return content.pulse_save == true
		end
		glow_pass.change_function = function(content, style)
			Styles.set_color(style.color, Styles.COLORS.accent_edge)
			style.color[1] = math.floor(52 + (content.save_pulse_progress or 0) * 42)
		end
		table.insert(passes, 2, glow_pass)
	end

	widget_definitions[button.name] = UIWidget.create_definition(passes, button.name, {
		text = mod:localize(button.text_key),
		original_text = mod:localize(button.text_key),
		tooltip_text = mod:localize(button.tooltip_key),
		hotspot = {},
		pulse_save = false,
		save_pulse_progress = 0,
	}, button.size)
end

local function grid_settings(width, height, visual_margin)
	local inner_width = math.max(1, width - 16)
	local inner_height = math.max(1, height - 32)

	return {
		scrollbar_width = 6,
		scrollbar_vertical_margin = -40,
		no_resource_rendering = true,
		use_terminal_background = false,
		hide_background = true,
		hide_dividers = true,
		ignore_divider_height = true,
		title_height = 0,
		top_padding = 0,
		bottom_chin = 0,
		widget_visual_margin = visual_margin or -8,
		grid_spacing = { 6, 6 },
		grid_size = { inner_width, inner_height },
		mask_size = { inner_width, inner_height },
		edge_padding = 0,
	}
end

Definitions.scenegraph_definition = scenegraph_definition
Definitions.widget_definitions = widget_definitions
Definitions.widget_draw_order = widget_draw_order
Definitions.tooltip_definitions = tooltip_definitions
Definitions.blueprints = Blueprints
Definitions.tabs = tabs
Definitions.bottom_buttons = bottom_buttons
Definitions.TAB_WIDTH = TAB_WIDTH
Definitions.TAB_DIVIDER_WIDTH = TAB_DIVIDER_WIDTH
Definitions.FULL_ACTIONS_PIVOT_WIDTH = FULL_ACTIONS_PIVOT_WIDTH
Definitions.ACTIONS_PIVOT_MARGIN = ACTIONS_PIVOT_MARGIN
Definitions.list_grid_settings = grid_settings(420, 531)
Definitions.actions_grid_settings = grid_settings(660, ACTIONS_LIST_HEIGHT + 32, -64)
Definitions.available_grid_settings = grid_settings(FULL_ACTIONS_PIVOT_WIDTH, DETAIL_AVAILABLE_HEIGHT + 32, -64)
Definitions.legend_inputs = {
	{
		input_action = "back",
		on_pressed_callback = "_on_back_pressed",
		display_name = "loc_class_selection_button_back",
		alignment = "left_alignment",
	},
}
Definitions.animations = {
	on_enter = {
		{
			name = "fade_in",
			start_time = 0,
			end_time = 0.0,
			init = function(parent)
				parent._render_settings.alpha_multiplier = 0
			end,
			update = function(parent, _, _, _, progress)
				parent._render_settings.alpha_multiplier = ease(progress)
			end,
			on_complete = function(parent)
				parent._render_settings.alpha_multiplier = 1
			end,
		},
	},
	on_exit = {
		{
			name = "fade_out",
			start_time = 0,
			end_time = 0.0,
			init = function(parent)
				parent._render_settings.alpha_multiplier = 1
			end,
			update = function(parent, _, _, _, progress)
				parent._render_settings.alpha_multiplier = 1 - ease(progress)
			end,
			on_complete = function(parent)
				parent._render_settings.alpha_multiplier = 0
			end,
		},
	},
}

Definitions.portraits = Portraits
Definitions.styles = Styles

return Definitions
