-- AutoCultivate: while a herb node's tooltip is up and Cultivation is off cooldown, the chosen click (default
-- shift+right-click) casts Cultivation on release. Holding the button still turns the camera. The click is yours; the
-- addon only rebinds the button, like fishing addons do.

local _, ns = ...
local SPELL_ID = 20552 -- Cultivation
local HERBALISM = 182  -- Herbalism skill line

local frame = CreateFrame("Frame")
local bound -- the key currently overridden, or nil
local debug = false
local hovering = false -- the tooltip is live for what is under the mouse (false once it starts fading)
local held = false     -- the bound button is down: keep the binding until it comes back up
local pressedAt = 0
local HOLD = 0.3 -- shortcut: a press held this long is a camera drag, not a click; tune if clicks feel missed or eager

-- Casts on release (useOnKeyDown false); "type" is set only for a short press, so a drag casts nothing.
-- Configured on the first bind, which is always out of combat (a /reload in combat must not touch it).
local button = CreateFrame("Button", "AutoCultivateButton", UIParent, "SecureActionButtonTemplate")
local configured = false
local function configure()
    button:RegisterForClicks("AnyDown", "AnyUp")
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("spell", SPELL_ID)
    configured = true
end

-- The herbs the settings list, by Herbalism skill. Names are English until the client sends the localized item name;
-- a herb node carries its herb's name, so the tooltip's first line finds the entry.
ns.HERBS = {
    { id = 2447, name = "Peacebloom" }, { id = 765, name = "Silverleaf" }, { id = 2449, name = "Earthroot" },
    { id = 785, name = "Mageroyal" }, { id = 2450, name = "Briarthorn" }, { id = 3820, name = "Stranglekelp" },
    { id = 2453, name = "Bruiseweed" }, { id = 3355, name = "Wild Steelbloom" }, { id = 3369, name = "Grave Moss" },
    { id = 3356, name = "Kingsblood" }, { id = 3357, name = "Liferoot" }, { id = 3818, name = "Fadeleaf" },
    { id = 3821, name = "Goldthorn" }, { id = 3358, name = "Khadgar's Whisker" }, { id = 3819, name = "Wintersbite" },
    { id = 4625, name = "Firebloom" }, { id = 8831, name = "Purple Lotus" }, { id = 8836, name = "Arthas' Tears" },
    { id = 8838, name = "Sungrass" }, { id = 8839, name = "Blindweed" }, { id = 8845, name = "Ghost Mushroom" },
    { id = 8846, name = "Gromsblood" }, { id = 13464, name = "Golden Sansam" }, { id = 13463, name = "Dreamfoil" },
    { id = 13465, name = "Mountain Silversage" }, { id = 13466, name = "Plaguebloom" }, { id = 13467, name = "Icecap" },
    { id = 13468, name = "Black Lotus" },
}
local herbByName = {}
for _, h in ipairs(ns.HERBS) do herbByName[h.name] = h.id end

local db -- AutoCultivateDB: castWith ("shift", "right" or "auto") and off[itemID] = true for unchecked herbs

local function log(...)
    if debug then print("|cff7fd47fAutoCultivate|r", ...) end
end

local function isHerbalism(index)
    return index ~= nil and select(7, GetProfessionInfo(index)) == HERBALISM
end

local function hasHerbalism()
    local p1, p2 = GetProfessions()
    return isHerbalism(p1) or isHerbalism(p2)
end

-- Seconds until Cultivation is ready: 0 when ready (the GCD counts as ready), nil when unknown (not known, or the
-- answer is secret), which counts as not ready, so we never take the click blindly.
local function cooldownLeft()
    if not C_SpellBook.IsSpellKnown(SPELL_ID) then return nil end
    local cd = C_Spell.GetSpellCooldown(SPELL_ID)
    if not cd or issecretvalue(cd.isActive) or issecretvalue(cd.isOnGCD) then return nil end
    if not cd.isActive or cd.isOnGCD == true then return 0 end
    if issecretvalue(cd.startTime) or issecretvalue(cd.duration) then return nil end
    return math.max(cd.startTime + cd.duration - GetTime(), 0)
end

local function ready() return cooldownLeft() == 0 end

-- A world tooltip (anchored to UIParent) with a line naming Herbalism: "Herbalism" or "Requires Herbalism (N)".
local function tooltipIsHerb()
    if not hovering or not GameTooltip:IsShown() or GameTooltip:GetOwner() ~= UIParent then return false end
    local name = C_TradeSkillUI.GetTradeSkillDisplayName(HERBALISM)
    if not name or name == "" then name = "Herbalism" end -- shortcut: English fallback before trade skill data loads
    for i = 2, GameTooltip:NumLines() do
        local line = _G["GameTooltipTextLeft" .. i]
        local text = line and line:GetText()
        if not issecretvalue(text) and text and text:find(name, 1, true) then return true end
    end
    return false
end

-- The herb under the mouse is checked in the settings. A herb not in the list (or an unreadable name) is allowed.
local function herbAllowed()
    local text = GameTooltipTextLeft1 and GameTooltipTextLeft1:GetText()
    if issecretvalue(text) or not text then return true end
    local id = herbByName[text]
    return not (id and db.off[id])
end

local function castKey()
    if db.castWith == "right" then return "BUTTON2" end
    if db.castWith == "auto" then return hasHerbalism() and "SHIFT-BUTTON2" or "BUTTON2" end
    return "SHIFT-BUTTON2"
end

local function update()
    if not db or InCombatLockdown() or held then return end
    local key = nil
    if tooltipIsHerb() and herbAllowed() and ready() then key = castKey() end
    if key == bound then return end
    ClearOverrideBindings(frame)
    if key and not configured then configure() end
    if key then SetOverrideBindingClick(frame, true, key, "AutoCultivateButton") end
    bound = key
    log(key and ("bound " .. key) or "cleared")
end

-- The press starts the camera turn the override took away (right-drag is mouselook); the release stops it.
button:SetScript("PreClick", function(self, _, down)
    if down then
        held, pressedAt = true, GetTime()
        if not InCombatLockdown() then self:SetAttribute("type", nil) end
        MouselookStart()
    else
        held = false
        MouselookStop()
        if GetTime() - pressedAt < HOLD and not InCombatLockdown() then self:SetAttribute("type", "spell") end
    end
end)
button:SetScript("PostClick", function(self, _, down)
    if not down and not InCombatLockdown() then
        self:SetAttribute("type", nil)
        update() -- the tooltip hid while the cursor was captured, so this usually clears the binding
    end
end)

-- One status line per tooltip show; cleared with the tooltip, so the OnShow and Object hooks don't both add it.
local annotated = false
local function annotate()
    if not db or annotated or not tooltipIsHerb() or not herbAllowed() then return end
    local left = cooldownLeft()
    if not left then return end
    annotated = true
    local name = C_Spell.GetSpellName(SPELL_ID)
    if left == 0 then
        GameTooltip:AddLine(name .. ": Ready", 0.25, 1, 0.25)
    else
        GameTooltip:AddLine(string.format("%s: %d:%02d", name, left / 60, left % 60), 1, 0.25, 0.25)
    end
    GameTooltip:Show() -- resize to fit the new line (already shown, so OnShow does not fire again)
end

local function enter() hovering = true; annotate(); update() end
local function leave() hovering = false; update() end

GameTooltip:HookScript("OnShow", enter)
GameTooltip:HookScript("OnHide", leave)
GameTooltip:HookScript("OnTooltipCleared", function() annotated = false end)
hooksecurefunc(GameTooltip, "FadeOut", leave) -- the mouse left: the tooltip lingers while fading, the binding must not
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, function(tooltip)
    if tooltip == GameTooltip then enter() end
end)

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:RegisterEvent("CURSOR_CHANGED")
frame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= "AutoCultivate" then return end
        frame:UnregisterEvent("ADDON_LOADED")
        AutoCultivateDB = AutoCultivateDB or {}
        db = AutoCultivateDB
        db.castWith = db.castWith or "shift"
        db.off = db.off or {}
        for _, h in ipairs(ns.HERBS) do -- the localized name, once the client has the item
            local item = Item:CreateFromItemID(h.id)
            item:ContinueOnItemLoad(function()
                local name = item:GetItemName()
                if name and name ~= "" then h.name = name; herbByName[name] = h.id end
            end)
        end
        ns.InitOptions(db)
    elseif event == "CURSOR_CHANGED" then
        -- Back to the plain pointer: the mouse is off the herb (the gather cursor is gone).
        if not issecretvalue(arg1) and arg1 == true then leave() end -- arg1: isDefault
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Last moment before lockdown: drop the override so combat right-clicks stay normal.
        if held then held = false; MouselookStop() end
        ClearOverrideBindings(frame)
        bound = nil
    else
        update()
    end
end)

SLASH_AUTOCULTIVATE1 = "/autocultivate"
SlashCmdList.AUTOCULTIVATE = function(msg)
    if msg ~= "debug" then
        if ns.category then Settings.OpenToCategory(ns.category:GetID()) end
        return
    end
    debug = not debug
    print("|cff7fd47fAutoCultivate|r debug", debug and "on" or "off", "| known:", C_SpellBook.IsSpellKnown(SPELL_ID),
        "ready:", ready(), "herbalism:", hasHerbalism(), "bound:", bound or "none")
end
