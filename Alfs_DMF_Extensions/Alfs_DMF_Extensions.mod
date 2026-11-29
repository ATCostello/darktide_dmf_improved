return {
    packages = {
        "packages/ui/views/options_view/options_view",
        "packages/ui/views/system_view/system_view",
        "packages/ui/hud/interaction/interaction",
        "content/levels/ui/inventory/inventory",
        "content/levels/ui/crafting_view_sacrifice/world",
        "content/levels/ui/store/store",
        "content/levels/ui/penances/world",
        "content/levels/ui/character_create/character_create",
        "content/levels/ui/expedition/world",
        "packages/ui/views/character_appearance_view/character_appearance_view",
        "packages/ui/views/cosmetics_inspect_view/cosmetics_inspect_view",
        "packages/ui/views/scanner_display_view/scanner_display_view"
    },
    run = function ()fassert(rawget(_G, "new_mod"), "`Alfs_DMF_Extensions` encountered an error loading the Darktide Mod Framework.")new_mod("Alfs_DMF_Extensions", {
        mod_data = "Alfs_DMF_Extensions/scripts/mods/Alfs_DMF_Extensions/Alfs_DMF_Extensions_data",
        mod_localization = "Alfs_DMF_Extensions/scripts/mods/Alfs_DMF_Extensions/Alfs_DMF_Extensions_localization",
        mod_script = "Alfs_DMF_Extensions/scripts/mods/Alfs_DMF_Extensions/Alfs_DMF_Extensions",
    })end,
	
	 load_after = {
		"dmf",
	},
  
}
