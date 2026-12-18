local _, ns = ...
if not ns.IsClass("HUNTER") then return end

local Happiness = {}
ns.Happiness = Happiness
local events = CreateFrame("Frame")
local savedHappiness, onHungry, onReset

local function Read()
    if not UnitExists("pet") or UnitIsDead("pet") then return nil end
    local level = C_PetInfo.GetPetHappiness()
    if issecretvalue and issecretvalue(level) then return nil end
    return level
end

function Happiness.IsHungry()
    local level = Read()
    return level ~= nil and level < 3
end

events:SetScript("OnEvent", function(_, _)
    local new = Read()
    if not new or new == savedHappiness then return end

    if new < (savedHappiness or 3) then
        onHungry()
    else
        onReset()
    end
    savedHappiness = new
end)

function Happiness.Enable(enabled, hungry, reset)
    events:UnregisterAllEvents()
    savedHappiness, onHungry, onReset = nil, nil, nil
    if not enabled then return end
    onHungry, onReset = hungry, reset
    savedHappiness = Read()
    events:RegisterUnitEvent("UNIT_HAPPINESS", "pet")
    events:RegisterUnitEvent("UNIT_PET", "player")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
end
