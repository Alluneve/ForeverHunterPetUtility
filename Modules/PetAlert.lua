local _, ns = ...
if not ns.IsClass("HUNTER") then return end

local PetAlert = {}
ns.PetAlert = PetAlert
local CALL, REVIVE, LONE_WOLF = 883, 982, 415370
local events = CreateFrame("Frame")
local call, revive, visible, enabled, suppress
local function Known(id)
    return (IsPlayerSpell and IsPlayerSpell(id)) or
        (IsSpellKnown and IsSpellKnown(id)) or
        (C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id))
end

local function MakeButton(id)
    local b = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    b:Hide()
    b:SetSize(48, 48)
    b:SetPoint("CENTER", 0, 150)
    b:SetFrameStrata("DIALOG")
    b:SetNormalTexture(C_Spell.GetSpellTexture(id))
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetAttribute("useOnKeyDown", false)
    b:SetAttribute("*type1", "spell")
    b:SetAttribute("*spell1", C_Spell.GetSpellName(id))
    -- A despawned corpse can look like a dismissed pet.
    b:SetAttribute("*type2", "spell")
    b:SetAttribute("*spell2", C_Spell.GetSpellName(REVIVE))
    local label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("TOP", b, "BOTTOM", 0, -4)
    label:SetText(C_Spell.GetSpellName(id))
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(id)
        GameTooltip:AddLine("Right-click to revive a missing dead pet.", 1, 0.82, 0)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function Refresh()
    if InCombatLockdown() then
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    events:UnregisterEvent("PLAYER_REGEN_ENABLED")
local want = enabled and Known(CALL)
    and (UnitExists("pet") or C_StableInfo.GetNumActivePets() > 0)
    and not UnitOnTaxi("player")
    and not (suppress and Known(LONE_WOLF))
    if not want then
        if visible then
            UnregisterStateDriver(call, "visibility")
            UnregisterStateDriver(revive, "visibility")
            call:Hide()
            revive:Hide()
            visible = false
        end
        return
    end
    if visible then return end
    ns.Log.Debug("Enabling secure pet alerts")
    call = call or MakeButton(CALL)
    revive = revive or MakeButton(REVIVE)
    RegisterStateDriver(call, "visibility", "[mounted][@player,dead][@pet,dead] hide; [nopet] show; hide")
    RegisterStateDriver(revive, "visibility", "[mounted][@player,dead] hide; [@pet,dead] show; hide")
    visible = true
end
events:SetScript("OnEvent", Refresh)

function PetAlert.Enable(value, disableWithLoneWolf)
    if enabled == value and suppress == disableWithLoneWolf then return end
    enabled, suppress = value, disableWithLoneWolf
    events:UnregisterAllEvents()
    if enabled then
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
        events:RegisterEvent("PLAYER_CONTROL_LOST")
        events:RegisterEvent("PLAYER_CONTROL_GAINED")
        events:RegisterEvent("SPELLS_CHANGED")
        if suppress then
            pcall(events.RegisterEvent, events, "PLAYER_TALENT_UPDATE")
            -- Some Forever builds expose only SPELLS_CHANGED for spec swaps.
            pcall(events.RegisterEvent, events, "ACTIVE_TALENT_GROUP_CHANGED")
        end
    end
    Refresh()
end
