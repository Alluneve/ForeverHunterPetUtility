local _, ns = ...

if not ns.IsClass("HUNTER") then return end

local FEED_PET = 6991
local FEED_PET_EFFECT = 1539
local GetFood = ns.FoodSelection.GetFood

local function CreateFeedingButton(parent, size)
    local button = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    button:SetSize(size, size)
    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("spell1", FEED_PET)

    button:SetNormalTexture(C_Spell.GetSpellTexture(FEED_PET))
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button:Disable()

    local feeding = {}
    local onFed

    function feeding.OnFed(callback)
        onFed = callback
    end

    -- A click can fail. Only the pet's feeding aura confirms it started eating.
    button:HookScript("OnShow", function(self)
        self:RegisterUnitEvent("UNIT_AURA", "pet")
    end)

    button:HookScript("OnHide", function(self)
        self:UnregisterEvent("UNIT_AURA")
    end)

    button:HookScript("OnEvent", function(_, event)
        if event ~= "UNIT_AURA" or not onFed or InCombatLockdown() then return end
        local aura = C_UnitAuras.GetUnitAuraBySpellID("pet", FEED_PET_EFFECT)
        if aura then onFed() end
    end)

    function feeding.Update(blacklist, skipMissing)
        local bag, slot, pending = GetFood(blacklist, skipMissing)

        if not bag or not slot then
            button:SetAttribute("type1", nil)
            button:SetAttribute("target-bag1", nil)
            button:SetAttribute("target-slot1", nil)
            button:Disable()
            return false, nil, nil, pending
        end

        button:SetAttribute("target-bag1", bag)
        button:SetAttribute("target-slot1", slot)
        button:SetAttribute("type1", "spell")
        button:Enable()

        return true, bag, slot
    end

    function feeding.SetPoint(...)
        button:SetPoint(...)
    end

    return feeding
end

ns.CreateFeedingButton = CreateFeedingButton