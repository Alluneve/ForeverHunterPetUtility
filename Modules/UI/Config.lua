local _, ns = ...
if not ns.IsClass("HUNTER") then return end

local Config = {}
ns.Config = Config

local db, notify, panel, window, controls
local title = "Forever Hunter Pet Utility"

local defaults = {
    petAlert = {
        enabled = true,
        disableWithLoneWolf = true,
    },
    growl = {
        enabled = true,
    },
    cower = {
        enabled = false,
    },
    feeding = {
        enabled = true,
        blacklist = {},
    },
}

local function ApplyDefaults(target, source)
    for key, value in pairs(source) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = {}
            end
            ApplyDefaults(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

local function Title(parent, text, y, font)
    local label = parent:CreateFontString(
        nil, "OVERLAY", font or "GameFontNormal"
    )
    label:SetPoint("TOPLEFT", 24, y)
    label:SetText(text)
    return label
end

local function Build(f)
    local function Check(section, key, label, y, indent)
        local b = CreateFrame(
            "CheckButton", nil, f, "UICheckButtonTemplate"
        )

        b:SetSize(26, 26)
        b:SetPoint("TOPLEFT", indent or 22, y)
        b:SetChecked(db[section][key])

        local text = b:CreateFontString(
            nil, "OVERLAY", "GameFontHighlight"
        )
        text:SetPoint("LEFT", b, "RIGHT", 3, 0)
        text:SetText(label)

        b:SetHitRectInsets(0, -text:GetStringWidth() - 5, 0, 0)

        b:SetScript("OnClick", function(self)
            db[section][key] = not not self:GetChecked()
            notify(section)
        end)

        ns.ApplyCheckBoxSkin(b)

        return b, text
    end

    Title(f, "Pet controls", -42)

    local alert = Check(
        "petAlert", "enabled",
        "Show Call Pet and Revive Pet alerts", -60
    )

    local lone, loneLabel = Check(
        "petAlert", "disableWithLoneWolf",
        "Disable alerts with Lone Wolf talented", -86, 46
    )

    local function Sync()
        lone:SetEnabled(db.petAlert.enabled)
        loneLabel:SetAlpha(db.petAlert.enabled and 1 or 0.45)
    end

    alert:HookScript("OnClick", Sync)
    Sync()

    Check(
        "growl", "enabled",
        "Manage Growl (on without an assigned tank)", -112
    )

    Check(
        "cower", "enabled",
        "Manage Cower (on with an assigned tank)", -138
    )

    Title(f, "Feeding", -178)

    Check(
        "feeding", "enabled",
        "Show the feeding popup when happiness drops", -196
    )

    Title(f, "Food blacklist", -231)

    Title(
        f,
        "Drag in food your current pet can eat or Shift-click it in your bags.",
        -251, "GameFontHighlightSmall"
    )

    Title(
        f,
        "Drag out or right-click to remove. Scroll for more rows.",
        -267, "GameFontHighlightSmall"
    )

    local grid = ns.CreateItemBlacklist(f, db.feeding.blacklist)

    grid.SetPoint("TOPLEFT", f, "TOPLEFT", 24, -285)
    grid.OnChanged(function()
        notify("blacklist")
    end)
end

-- One grid and one bag hook shared between the two frame hosts.
local function Attach(host)
    if not controls then
        controls = CreateFrame("Frame", nil, host)
        controls:Hide()
        Build(controls)
    end

    controls:Hide()
    controls:ClearAllPoints()
    controls:SetParent(host)
    controls:SetAllPoints(host)
    controls:Show()
end

local function CreateWindow()
    local f = CreateFrame(
        "Frame", "FHPUOptions", UIParent,
        "BasicFrameTemplateWithInset"
    )

    window = f

    f:Hide()
    f:SetSize(475, 490)
    f:SetPoint("CENTER", -120, 0)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")

    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetScript("OnHide", f.StopMovingOrSizing)

    table.insert(UISpecialFrames, "FHPUOptions")

    local heading = f.TitleText
        or (f.TitleContainer and f.TitleContainer.TitleText)

    if not heading then
        heading = f:CreateFontString(
            nil, "OVERLAY", "GameFontNormal"
        )
        heading:SetPoint("TOP", 0, -5)
    end

    heading:SetText(title)

    ns.ApplySkin(f)
end

function Config.Toggle()
    if not window then CreateWindow() end

    if window:IsShown() then
        window:Hide()
        return
    end

    if panel:IsVisible() then
        HideUIPanel(SettingsPanel)
    end

    Attach(window)
    window:Show()
end

function Config.Initialize(onChange)
    notify = onChange

    if type(ForeverHunterPetUtilityDB) ~= "table" then
        ForeverHunterPetUtilityDB = {}
    end

    db = ForeverHunterPetUtilityDB
    ApplyDefaults(db, defaults)

    panel = CreateFrame("Frame")
    panel:Hide()

    Title(panel, title, -14, "GameFontNormalLarge")

    panel:HookScript("OnShow", function(self)
        if window then window:Hide() end
        Attach(self)
    end)

    local category = Settings.RegisterCanvasLayoutCategory(
        panel, title
    )

    Settings.RegisterAddOnCategory(category)

    return db
end