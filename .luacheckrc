-- luacheck: WoW runs Lua 5.1 and hands addons its API as globals, so every one the addon reads is
-- listed below; a name that isn't (a typo, an API that doesn't exist) is reported. Add a global
-- here when the code starts using a new one.
std = "lua51"
max_line_length = false
ignore = { "212/self" }   -- callbacks take `self` whether they use it or not

-- Globals the addon writes: its saved data, its key binding and its slash command.
globals = {
    "SurPlaceDB", "SurPlace_Suivant", "BINDING_HEADER_SURPLACE", "BINDING_NAME_SURPLACE_SUIVANT",
    "SlashCmdList", "SLASH_SURPLACE1",
}

-- The game's API and UI, read only.
read_globals = {
    "C_Map", "C_QuestLog", "C_SuperTrack", "C_Timer", "Constants", "CreateFrame", "Enum",
    "GameFontHighlightSmall", "GameFontNormalSmall", "GameTooltip",
    "GameTooltip_AddInstructionLine", "GameTooltip_AddNormalLine", "GameTooltip_Hide",
    "GameTooltip_SetTitle", "GetInstanceInfo", "GetQuestUiMapID", "GetRealZoneText", "GetTime",
    "GetZoneText", "InCombatLockdown", "IsInInstance", "Menu", "MenuUtil", "ObjectiveTrackerFrame",
    "QuestUtil", "UIParent", "issecretvalue", "strtrim",
}
