local _, ns = ...
if not ns.IsClass("HUNTER") then return end

local PetAlert = {}
ns.PetAlert = PetAlert

local CALL, REVIVE, DISMISS, LONE_WOLF = 883, 982, 2641, 415370

local events = CreateFrame("Frame")
local button, popup, gate
local enabled, suppress, active

local function Known(id)
    return (IsPlayerSpell and IsPlayerSpell(id)) or
        (IsSpellKnown and IsSpellKnown(id)) or
        (C_SpellBook and C_SpellBook.IsSpellKnown and
            C_SpellBook.IsSpellKnown(id))
end

local function MakeButton()
    gate = CreateFrame(
        "Frame", nil, UIParent,
        "SecureHandlerStateTemplate"
    )
    gate:SetAllPoints(UIParent)
    gate:EnableMouse(false)
    gate:Hide()

    popup = ns.CreatePopup("Pet Alert", 180, 140, gate)

    local b = CreateFrame(
        "Button", "FHPUPetAction", UIParent,
        "SecureActionButtonTemplate,SecureHandlerStateTemplate"
    )

    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetAttribute("useOnKeyDown", false)

    b:SetAttribute("callSpell", C_Spell.GetSpellName(CALL))
    b:SetAttribute("reviveSpell", C_Spell.GetSpellName(REVIVE))
    b:SetAttribute("dismissSpell", C_Spell.GetSpellName(DISMISS))

    b:SetAttribute("*type1", "spell")
    b:SetAttribute("*spell1", C_Spell.GetSpellName(CALL))

    -- Manual fallback for an unknown death state.
    b:SetAttribute("*type2", "spell")
    b:SetAttribute("*spell2", C_Spell.GetSpellName(REVIVE))

    b:SetAttribute("petDied", false)
    b:SetFrameRef("popup", popup.Canvas():GetParent())

    local proxy = CreateFrame(
        "Button", nil, popup.Canvas(),
        "SecureActionButtonTemplate"
    )
    proxy:SetSize(48, 48)
    proxy:SetPoint("CENTER", 0, 8)
    proxy:SetHighlightTexture(
        "Interface\\Buttons\\ButtonHilight-Square", "ADD"
    )

    proxy:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    proxy:SetAttribute("useOnKeyDown", false)
    proxy:SetAttribute("*type1", "click")
    proxy:SetAttribute("*clickbutton1", b)
    proxy:SetAttribute("*type2", "spell")
    proxy:SetAttribute("*spell2", C_Spell.GetSpellName(REVIVE))

    local label = proxy:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("TOP", proxy, "BOTTOM", 0, -4)

    local currentSpell

    local function UpdateAppearance(spell)
        currentSpell = spell
        proxy:SetNormalTexture(C_Spell.GetSpellTexture(spell))
        label:SetText(C_Spell.GetSpellName(spell))
    end

    b:HookScript("OnAttributeChanged", function(_, key, value)
        if key == "*spell1" and value then
            UpdateAppearance(value)
        end
    end)

    UpdateAppearance(CALL)

    proxy:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(
            C_Spell.GetSpellInfo(currentSpell).spellID
        )
        GameTooltip:AddLine(
            "Right-click to revive a missing dead pet.",
            1, 0.82, 0
        )
        GameTooltip:Show()
    end)

    proxy:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    b:SetAttribute("_onstate-petstatus", [[
        local popup = self:GetFrameRef("popup")
        local previous = self:GetAttribute("*spell1")
        local spell

        if newstate == "dead" then
            self:SetAttribute("petDied", true)
        elseif newstate == "alive" then
            self:SetAttribute("petDied", false)
        end

        if newstate == "alive" then
            spell = self:GetAttribute("dismissSpell")
            popup:Hide()
        elseif self:GetAttribute("petDied") then
            spell = self:GetAttribute("reviveSpell")
        else
            spell = self:GetAttribute("callSpell")
        end

        self:SetAttribute("*spell1", spell)

        if newstate ~= "alive" and
            (previous ~= spell or not self:GetAttribute("initialized")) then
            popup:Show()
        end

        self:SetAttribute("initialized", true)
    ]])

    RegisterStateDriver(
        b, "petstatus",
        "[@pet,dead] dead; [@pet,exists,nodead] alive; missing"
    )

    return b
end

local function Refresh()
    if InCombatLockdown() then
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end

    events:UnregisterEvent("PLAYER_REGEN_ENABLED")

    if not button then
        if not Known(CALL) then return end

        ns.Log.Debug("Creating secure pet action")
        button = MakeButton()
    end

    local want = enabled and Known(CALL)
        and (UnitExists("pet") or C_StableInfo.GetNumActivePets() > 0)
        and not UnitOnTaxi("player")
        and not (suppress and Known(LONE_WOLF))

    if active == want then return end
    active = want

    if not want then
        UnregisterStateDriver(gate, "visibility")
        gate:Hide()
        return
    end

    ns.Log.Debug("Enabling secure pet alerts")

    RegisterStateDriver(
        gate, "visibility",
        "[mounted][@player,dead] hide; show"
    )
end

events:SetScript("OnEvent", Refresh)

function PetAlert.Enable(value, disableWithLoneWolf)
    if enabled == value and suppress == disableWithLoneWolf then return end

    enabled, suppress = value, disableWithLoneWolf
    events:UnregisterAllEvents()

    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("SPELLS_CHANGED")

    if enabled then
        events:RegisterEvent("PLAYER_CONTROL_LOST")
        events:RegisterEvent("PLAYER_CONTROL_GAINED")
        events:RegisterUnitEvent("UNIT_PET", "player")

        if suppress then
            pcall(events.RegisterEvent, events, "PLAYER_TALENT_UPDATE")
            pcall(events.RegisterEvent, events, "ACTIVE_TALENT_GROUP_CHANGED")
        end
    end

    Refresh()
end