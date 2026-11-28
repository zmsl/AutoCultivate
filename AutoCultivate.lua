-- AutoCultivate: while a herb node's tooltip is up and Cultivation is off cooldown, right-click (shift+right-click when
-- you have Herbalism) casts Cultivation on release. Holding the button still turns the camera. The click is yours; the
-- addon only rebinds the button, like fishing addons do.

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

-- Off cooldown (the GCD counts as ready). A secret answer counts as not ready, so we never take the click blindly.
local function ready()
    if not C_SpellBook.IsSpellKnown(SPELL_ID) then return false end
    local cd = C_Spell.GetSpellCooldown(SPELL_ID)
    if not cd or issecretvalue(cd.isActive) or issecretvalue(cd.isOnGCD) then return false end
    return not cd.isActive or cd.isOnGCD == true
end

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

local function update()
    if InCombatLockdown() or held then return end
    local key = nil
    if tooltipIsHerb() and ready() then
        key = hasHerbalism() and "SHIFT-BUTTON2" or "BUTTON2"
    end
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

local function enter() hovering = true; update() end
local function leave() hovering = false; update() end

GameTooltip:HookScript("OnShow", enter)
GameTooltip:HookScript("OnHide", leave)
hooksecurefunc(GameTooltip, "FadeOut", leave) -- the mouse left: the tooltip lingers while fading, the binding must not
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, function(tooltip)
    if tooltip == GameTooltip then enter() end
end)

frame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:RegisterEvent("CURSOR_CHANGED")
frame:SetScript("OnEvent", function(_, event, isDefault)
    if event == "CURSOR_CHANGED" then
        -- Back to the plain pointer: the mouse is off the herb (the gather cursor is gone).
        if not issecretvalue(isDefault) and isDefault == true then leave() end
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
SlashCmdList.AUTOCULTIVATE = function()
    debug = not debug
    print("|cff7fd47fAutoCultivate|r debug", debug and "on" or "off", "| known:", C_SpellBook.IsSpellKnown(SPELL_ID),
        "ready:", ready(), "herbalism:", hasHerbalism(), "bound:", bound or "none")
end
