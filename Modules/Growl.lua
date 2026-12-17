local _, ns = ...
if not ns.IsClass("HUNTER") then return end

local Growl = {}
ns.Growl = Growl
local events = CreateFrame("Frame")
local book, bank = C_SpellBook, Enum.SpellBookSpellBank.Pet
local manageGrowl, manageCower, tank, pending, button, growl, cower
local lastPet, triedGrowl, triedCower, applying

local function IsTank(unit)
    return UnitGroupRolesAssigned(unit) == "TANK"
        or (GetPartyAssignment and GetPartyAssignment("MAINTANK", unit))
end

local function HasTank()
    if not IsInGroup() then return false end
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            if IsTank("raid" .. i) then return true end
        end
    else
        if IsTank("player") then return true end
        for i = 1, GetNumSubgroupMembers() do
            if IsTank("party" .. i) then return true end
        end
    end
    return false
end

-- Use the pet spellbook so learned abilities need no pet-bar slot.
local function FindAbilities()
    local growlSlot, cowerSlot
    for slot = 1, book.HasPetSpells() or 0 do
        local name = book.GetSpellBookItemName(slot, bank)
        if name then
            if manageGrowl and name == growl then growlSlot = slot end
            if manageCower and name == cower then cowerSlot = slot end
            if (not manageGrowl or growlSlot) and (not manageCower or cowerSlot) then break end
        end
    end
    return growlSlot, cowerSlot
end

-- Return the unresolved slot and, only on confirmation, a status message.
local function Sync(slot, name, wanted, tried, retry)
    if not slot then return end
    local allowed, active = book.GetSpellBookItemAutoCast(slot, bank)
    if not allowed then return end
    if active ~= wanted then
        if tried == slot and not retry then return slot end
        applying = true
        local ok, err = pcall(book.SetSpellBookItemAutoCastEnabled, slot, bank, wanted)
        applying = false
        if not ok then ns.Log.Warn(name, "autocast failed", err) end
        allowed, active = book.GetSpellBookItemAutoCast(slot, bank)
        ns.Log.Debug(name, "requested", wanted, "observed", active)
        if not allowed then return end
        if active ~= wanted then return slot end
    elseif tried ~= slot then
        return -- Already correct, with no pending request for this ability.
    end
    return nil, name .. (wanted and " ON" or " OFF")
end

local function SetPending(line, label)
    if pending == line then return end
    pending = line
    if line then
        ns.Log.Debug("Pet autocast awaiting input", label)
        if not button then
            button = CreateFrame("Button", "FHPUGrowl", UIParent, "UIPanelButtonTemplate,SecureActionButtonTemplate")
            button:SetSize(220, 26)
            button:SetPoint("CENTER", 0, 40)
            button:RegisterForClicks("LeftButtonUp")
            button:SetAttribute("useOnKeyDown", false)
            button:SetAttribute("type1", "macro")
        end
        button:SetAttribute("macrotext1", line)
        button:SetText(label)
        RegisterStateDriver(button, "visibility", "[combat] hide; show")
    elseif button then
        UnregisterStateDriver(button, "visibility")
        button:Hide()
        button:SetAttribute("macrotext1", nil)
    end
end

local function Refresh(self, event)
    if applying then return end
    local pet = UnitGUID("pet")
    if event ~= "PET_BAR_UPDATE" and event ~= "UNIT_PET" and event ~= "SPELLS_CHANGED" then
        local assigned = HasTank()
        if assigned ~= tank then
            tank, triedGrowl, triedCower = assigned, nil, nil
        end
    end
    if pet ~= lastPet then
        lastPet, triedGrowl, triedCower = pet, nil, nil
    end

    if pet and not UnitIsDead("pet") then
        if manageGrowl and not growl then growl = C_Spell.GetSpellName(2649) end
        if manageCower and not cower then cower = C_Spell.GetSpellName(1742) end
        local g, c = FindAbilities()
        local gText, cText
        local retry = event == "PLAYER_REGEN_ENABLED"
        -- Disable the unwanted ability first. Either spell can be absent.
        if tank then
            triedGrowl, gText = Sync(g, growl, false, triedGrowl, retry)
            triedCower, cText = Sync(c, cower, true, triedCower, retry)
        else
            triedCower, cText = Sync(c, cower, false, triedCower, retry)
            triedGrowl, gText = Sync(g, growl, true, triedGrowl, retry)
        end
        if gText or cText then
            local text = gText and cText and (gText .. " / " .. cText) or gText or cText
            UIErrorsFrame:AddMessage(text, 1, 1, 1)
        end
    else
        triedGrowl, triedCower = nil, nil
    end

    -- Only the secure fallback button needs to wait for combat to end.
    if InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    if not triedGrowl and not triedCower then
        SetPending(nil)
        return
    end
    local disable = tank and growl or cower
    local enable = tank and cower or growl
    if triedGrowl and triedCower then
        SetPending("/petautocastoff [pet] " .. disable .. "\n/petautocaston [pet] " .. enable,
            "Switch to " .. enable)
    elseif (tank and triedGrowl) or (not tank and triedCower) then
        SetPending("/petautocastoff [pet] " .. disable, "Disable " .. disable)
    else
        SetPending("/petautocaston [pet] " .. enable, "Enable " .. enable)
    end
end

events:SetScript("OnEvent", Refresh)

function Growl.Enable(useGrowl, useCower)
    if manageGrowl == useGrowl and manageCower == useCower then return end
    local running = manageGrowl or manageCower
    manageGrowl, manageCower = useGrowl, useCower
    if not manageGrowl and not manageCower then
        events:UnregisterAllEvents()
        SetPending(nil)
        lastPet, triedGrowl, triedCower = nil, nil, nil
        return
    end
    if running then Refresh(events); return end
    events:RegisterEvent("GROUP_ROSTER_UPDATE")
    pcall(events.RegisterEvent, events, "PLAYER_ROLES_ASSIGNED")
    pcall(events.RegisterEvent, events, "ROLE_CHANGED_INFORM")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PET_BAR_UPDATE")
    events:RegisterEvent("SPELLS_CHANGED")
    events:RegisterUnitEvent("UNIT_PET", "player")
    Refresh(events)
end
