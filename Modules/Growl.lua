local _, ns = ...
if not ns.IsClass("HUNTER") then return end

local Growl = {}
ns.Growl = Growl

local events = CreateFrame("Frame")
local book, bank = C_SpellBook, Enum.SpellBookSpellBank.Pet

local manageGrowl, manageCower
local lastTank, lastPet, lastCommand, dismissed
local popup, button, label, hidingPrompt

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

local function GetCommand(spellID, wanted)
    local name = C_Spell.GetSpellName(spellID)
    if not name then return end

    for slot = 1, book.HasPetSpells() or 0 do
        if book.GetSpellBookItemName(slot, bank) == name then
            local allowed, active =
                book.GetSpellBookItemAutoCast(slot, bank)

            if allowed and active ~= wanted then
                return (wanted and "/petautocaston " or "/petautocastoff ")
                    .. name, name
            end

            return
        end
    end
end

local function HidePrompt()
    if not popup then return end

    hidingPrompt = true
    popup.Hide()
    hidingPrompt = false
end

local function CreatePrompt()
    local gate = CreateFrame(
        "Frame", nil, UIParent,
        "SecureHandlerStateTemplate"
    )
    gate:SetAllPoints(UIParent)
    gate:EnableMouse(false)

    popup = ns.CreatePopup("Growl Alert", 180, 140, gate)

    button = CreateFrame(
        "Button", "FHPUGrowl", popup.Canvas(),
        "SecureActionButtonTemplate"
    )

    button:SetSize(48, 48)
    button:SetPoint("CENTER", 0, 8)
    button:SetHighlightTexture(
        "Interface\\Buttons\\ButtonHilight-Square", "ADD"
    )

    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("*type1", "macro")

    label = button:CreateFontString(
        nil, "OVERLAY", "GameFontNormal"
    )
    label:SetPoint("TOP", button, "BOTTOM", 0, -4)

    popup.Canvas():HookScript("OnHide", function()
        if not hidingPrompt and not popup.IsShown() then
            dismissed = true
        end
    end)

    RegisterStateDriver(
        gate, "visibility",
        "[combat] hide; show"
    )
end

local function Refresh()
    local tank, pet = HasTank(), UnitGUID("pet")

    if tank ~= lastTank or pet ~= lastPet then
        lastTank, lastPet = tank, pet
        dismissed = false
    end

    local commands = {}
    local promptSpell, promptName, promptWanted

    local function Add(spellID, wanted)
        local command, name = GetCommand(spellID, wanted)
        if not command then return end

        table.insert(commands, command)

        if not promptSpell or spellID == 2649 then
            promptSpell = spellID
            promptName = name
            promptWanted = wanted
        end
    end

    if pet and not UnitIsDead("pet") then
        if tank then
            if manageGrowl then Add(2649, false) end
            if manageCower then Add(1742, true) end
        else
            if manageCower then Add(1742, false) end
            if manageGrowl then Add(2649, true) end
        end
    end

    local command = table.concat(commands, "\n")

    if command ~= lastCommand then
        lastCommand = command
        dismissed = false
    end

    if InCombatLockdown() then
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end

    events:UnregisterEvent("PLAYER_REGEN_ENABLED")

    if dismissed or command == "" then
        HidePrompt()
        return
    end

    if not popup then
        CreatePrompt()
    end

    button:SetNormalTexture(
        C_Spell.GetSpellTexture(promptSpell)
    )

    button:SetAttribute("*macrotext1", command)

    label:SetText(
        "Turn " .. promptName ..
        (promptWanted and " on" or " off")
    )

    popup.Show()
end

events:SetScript("OnEvent", Refresh)

function Growl.Enable(useGrowl, useCower)
    useCower = useCower == true

    if manageGrowl == useGrowl
        and manageCower == useCower then
        return
    end

    manageGrowl, manageCower = useGrowl, useCower
    dismissed = false

    events:UnregisterAllEvents()

    if not manageGrowl and not manageCower then
        Refresh()
        return
    end

    events:RegisterEvent("GROUP_ROSTER_UPDATE")
    events:RegisterEvent("PET_BAR_UPDATE")
    events:RegisterUnitEvent("UNIT_PET", "player")

    pcall(events.RegisterEvent, events, "PLAYER_ROLES_ASSIGNED")
    pcall(events.RegisterEvent, events, "ROLE_CHANGED_INFORM")

    Refresh()
end