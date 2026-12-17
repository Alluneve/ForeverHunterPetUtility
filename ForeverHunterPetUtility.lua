local _, ns = ...
if not ns.IsClass("HUNTER") then return end

local log = ns.Log
local events = CreateFrame("Frame")
local db, initialized, reconfigure
local popup, feeding, gate, message
local feedingEnabled, request, retry, displayed

local function AfterCombat()
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
end

local function StopFeeding()
    request, displayed, retry = nil, nil, false
    ns.FoodSelection.Cancel()
    events:UnregisterEvent("BAG_UPDATE_DELAYED")
    if popup and popup.IsShown() then
        if InCombatLockdown() then
            request = "close"
            AfterCombat()
        else
            popup.Hide()
        end
    end
end

local function UpdateFeedingPopup()
    if not request then return end
    if InCombatLockdown() then
        AfterCombat()
        return
    end
    local preview = request == "preview"
    if not db.feeding.enabled or request == "close" or
        (not preview and not ns.Happiness.IsHungry()) then
        StopFeeding()
        return
    end

    local ready, bag, slot, pending = feeding.Update(db.feeding.blacklist, retry)
    if pending then
        log.Debug("Waiting for food metadata", request)
        return
    end
    if ready then
        log.Debug("Feeding ready", "bag", bag, "slot", slot)
        message:SetText("Your pet is hungry, feed it!")
    else
        log.Debug("No usable food selected")
        if not preview then StopFeeding(); return end
        message:SetText("No eligible food available.")
    end
    displayed, request, retry = request, nil, false
    popup.Show()
    events:RegisterEvent("BAG_UPDATE_DELAYED")
end

local function RequestFeeding(kind)
    if not feedingEnabled or not db.feeding.enabled then return end
    ns.FoodSelection.Cancel()
    request, retry = kind, false
    UpdateFeedingPopup()
end

local function RefreshSelection()
    if displayed or request == "hungry" or request == "preview" then
        RequestFeeding(request or displayed)
    end
end

local function OnHungry()
    log.Debug("Pet hunger warning")
    RequestFeeding("hungry")
end

local function OnFoodReady()
    if request ~= "hungry" and request ~= "preview" then return end
    retry = true
    log.Debug("Retrying food selection")
    UpdateFeedingPopup()
end

local function OnFed()
    log.Info("Feed Pet effect detected")
    StopFeeding()
end

local function BuildFeeding()
    -- The driver hides the parent during combat without undoing manual dismissal.
    gate = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
    gate:SetAllPoints(UIParent)
    gate:EnableMouse(false)
    popup = ns.CreatePopup("Pet Hungry", 280, 160, gate)
    local canvas = popup.Canvas()
    message = canvas:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    message:SetPoint("TOP", 0, -4)
    feeding = ns.CreateFeedingButton(canvas, 64)
    feeding.SetPoint("CENTER", 0, -12)
    feeding.OnFed(OnFed)
    canvas:HookScript("OnHide", function()
        if not popup.IsShown() then StopFeeding() end
    end)
end

local function ConfigureFeeding(value)
    if feedingEnabled == value then return end
    feedingEnabled = value
    if value then
        if not popup then BuildFeeding() end
        ns.FoodSelection.OnReady(OnFoodReady)
        RegisterStateDriver(gate, "visibility", "[combat] hide; show")
        ns.Happiness.Enable(true, OnHungry, StopFeeding)
    elseif popup then
        ns.Happiness.Enable(false)
        ns.FoodSelection.OnReady(nil)
        StopFeeding()
        UnregisterStateDriver(gate, "visibility")
        gate:Hide()
    end
end

local function Configure(section)
    if section then log.Debug("Settings changed", section) end
    if InCombatLockdown() then
        reconfigure = true
        AfterCombat()
        return
    end
    reconfigure = false
    ConfigureFeeding(db.feeding.enabled)
    ns.PetAlert.Enable(db.petAlert.enabled, db.petAlert.disableWithLoneWolf)
    ns.Growl.Enable(db.growl.enabled, db.cower.enabled)
    if section == "blacklist" then RefreshSelection() end
end

events:SetScript("OnEvent", function(self, event)
    if event == "BAG_UPDATE_DELAYED" then
        RefreshSelection()
        return
    end
    self:UnregisterEvent(event)
    if not initialized then
        if InCombatLockdown() then AfterCombat(); return end
        db = ns.Config.Initialize(Configure)
        initialized = true
        Configure()
        log.Info("Initialized")
    else
        if reconfigure then Configure() end
        UpdateFeedingPopup()
    end
end)
events:RegisterEvent("PLAYER_LOGIN")

SLASH_FHPU1 = "/fhpu"
SlashCmdList.FHPU = function()
    if initialized then ns.Config.Toggle() end
end