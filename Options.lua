-- AutoCultivate settings: Options > AddOns > AutoCultivate (which click casts) and its Herbs page (which herbs).

local _, ns = ...

local ROW = 28
local COLUMN = 300 -- two columns: the first half of the list on the left, the rest on the right

local CAST_TIP = "Which click on a herb casts Cultivation. Any other click on the herb works as usual (gathering it, "
    .. "if you have Herbalism)."

-- The Herbs page: Select all / Deselect all over a scrolling list of [checkbox] [icon] name rows.
local function herbsPanel(db)
    local panel = CreateFrame("Frame")

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Herbs")
    local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    hint:SetText("Cultivation is cast only on the checked herbs.")

    local all = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    all:SetSize(120, 22)
    all:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -12)
    all:SetText("Select all")
    local none = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    none:SetSize(120, 22)
    none:SetPoint("LEFT", all, "RIGHT", 8, 0)
    none:SetText("Deselect all")

    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", all, "BOTTOMLEFT", 0, -12)
    scroll:SetPoint("BOTTOMRIGHT", -32, 16)
    local list = CreateFrame("Frame", nil, scroll)
    local perColumn = math.ceil(#ns.HERBS / 2)
    list:SetSize(2 * COLUMN, perColumn * ROW)
    scroll:SetScrollChild(list)

    local rows = {}
    for i, herb in ipairs(ns.HERBS) do
        local check = CreateFrame("CheckButton", nil, list, "UICheckButtonTemplate")
        check:SetSize(24, 24)
        local column, line = math.floor((i - 1) / perColumn), (i - 1) % perColumn
        check:SetPoint("TOPLEFT", column * COLUMN, -line * ROW)
        check:SetHitRectInsets(0, -(COLUMN - 40), 0, 0) -- the icon and name toggle it too
        local icon = list:CreateTexture(nil, "ARTWORK")
        icon:SetSize(22, 22)
        icon:SetPoint("LEFT", check, "RIGHT", 4, 0)
        icon:SetTexture(C_Item.GetItemIconByID(herb.id))
        local label = list:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        label:SetPoint("LEFT", icon, "RIGHT", 8, 0)
        check:SetScript("OnClick", function(self) db.off[herb.id] = (not self:GetChecked()) or nil end)
        check:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(herb.id)
            GameTooltip:Show()
        end)
        check:SetScript("OnLeave", function() GameTooltip:Hide() end)
        rows[i] = { check = check, label = label, herb = herb }
    end

    local function refresh()
        for _, row in ipairs(rows) do
            row.check:SetChecked(not db.off[row.herb.id])
            row.label:SetText(row.herb.name) -- localized once the item has loaded
        end
    end
    all:SetScript("OnClick", function() wipe(db.off); refresh() end)
    none:SetScript("OnClick", function()
        for _, herb in ipairs(ns.HERBS) do db.off[herb.id] = true end
        refresh()
    end)
    panel:SetScript("OnShow", refresh)
    return panel
end

function ns.InitOptions(db)
    if not (Settings and Settings.RegisterVerticalLayoutCategory) then return end -- no panel: /autocultivate debug only
    local category = Settings.RegisterVerticalLayoutCategory("AutoCultivate")
    local setting = Settings.RegisterAddOnSetting(category, "AutoCultivate_castWith", "castWith", db,
        Settings.VarType.String, "Cast Cultivation with", "right")
    local function options()
        local c = Settings.CreateControlTextContainer()
        c:Add("right", "Right-click")
        c:Add("shift", "Shift + Right-click")
        c:Add("auto", "Right-click, or Shift + Right-click with Herbalism")
        return c:GetData()
    end
    Settings.CreateDropdown(category, setting, options, CAST_TIP)
    Settings.RegisterCanvasLayoutSubcategory(category, herbsPanel(db), "Herbs")
    Settings.RegisterAddOnCategory(category)
    ns.category = category
end
