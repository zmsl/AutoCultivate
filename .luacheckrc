-- Lint for AutoCultivate (WoW Forever, Lua 5.1).
std = "lua51"
max_line_length = false
codes = true

exclude_files = { ".lua/", ".release/", ".luacheckrc" }

ignore = {
    "11./SLASH_.*", -- slash command globals
    "212",          -- unused arguments (event and script handler signatures)
}

-- The addon's own globals (written and read).
globals = { "SlashCmdList", "AutoCultivateDB" }

-- Game API, FrameXML and client Lua extensions the addon reads.
read_globals = {
    "issecretvalue", "CreateFrame", "UIParent", "InCombatLockdown", "hooksecurefunc", "GetTime",
    "GetProfessions", "GetProfessionInfo", "C_Spell", "C_SpellBook", "C_TradeSkillUI", "Enum",
    "GameTooltip", "TooltipDataProcessor", "ClearOverrideBindings", "SetOverrideBindingClick",
    "MouselookStart", "MouselookStop", "Settings", "Item", "C_Item", "wipe", "GameTooltipTextLeft1",
}
