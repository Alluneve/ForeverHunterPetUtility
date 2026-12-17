local _, ns = ...

if not ns.IsClass("HUNTER") then return end

local GetContainerNumSlots = C_Container.GetContainerNumSlots
local GetContainerItemID = C_Container.GetContainerItemID
local GetContainerItemInfo = C_Container.GetContainerItemInfo
local GetItemInfo = C_Item.GetItemInfo
local CanPetEatItem = C_PetInfo.CanPetEatItem

local MAX_BAGS = math.max(NUM_TOTAL_EQUIPPED_BAG_SLOTS or 0, 5)

local FoodSelection = {}
local events = CreateFrame("Frame")

local pendingItems = {}
local pendingCount = 0
local onReady

local function GetFoodPriority(petLevel, itemLevel)
    local difference = petLevel - itemLevel

    if difference < 10 then return 3 end
    if difference < 20 then return 2 end
    if difference < 30 then return 1 end

    return 0
end

local function WaitForMetadata(itemID)
    if pendingItems[itemID] then return end

    if pendingCount == 0 then
        events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    end

    pendingItems[itemID] = true
    pendingCount = pendingCount + 1
end

events:SetScript("OnEvent", function(self, _, itemID, success)
    if not pendingItems[itemID] then return end

    if success == false then
        ns.Log.Warn("Food metadata request failed for item", itemID)
    end

    pendingItems[itemID] = nil
    pendingCount = pendingCount - 1

    if pendingCount == 0 then
        self:UnregisterEvent("GET_ITEM_INFO_RECEIVED")

        if onReady then
            onReady()
        end
    end
end)

function FoodSelection.Cancel()
    if pendingCount == 0 then return end
    events:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
    wipe(pendingItems)
    pendingCount = 0
end

function FoodSelection.OnReady(callback)
    onReady = callback
end

function FoodSelection.GetFood(blacklist, skipMissing)
    if not UnitExists("pet") then return nil, nil end

    local petLevel = UnitLevel("pet")

    local bestBag, bestSlot
    local bestPriority = 0
    local bestPrice = math.huge
    local bestStack = math.huge

    for bag = 0, MAX_BAGS do
        local slots = GetContainerNumSlots(bag) or 0

        for slot = 1, slots do
            local itemID = GetContainerItemID(bag, slot)

            if itemID
                and not (blacklist and blacklist[itemID])
                and CanPetEatItem(itemID) then

                local _, _, _, itemLevel, _, _, _, _, _, _, price =
                    GetItemInfo(itemID)

                if not itemLevel or not price then
                    if not skipMissing then
                        WaitForMetadata(itemID)
                    end
                else
                    local priority = GetFoodPriority(petLevel, itemLevel)

                    if priority > 0 and priority >= bestPriority then
                        local info = GetContainerItemInfo(bag, slot)

                        if info and not info.isLocked then
                            local stack = info.stackCount

                            if priority > bestPriority
                                or price < bestPrice
                                or (price == bestPrice and stack < bestStack) then

                                bestBag = bag
                                bestSlot = slot
                                bestPriority = priority
                                bestPrice = price
                                bestStack = stack
                            end
                        end
                    end
                end
            end
        end
    end

    if pendingCount > 0 and not skipMissing then
        return nil, nil, true
    end

    return bestBag, bestSlot
end

ns.FoodSelection = FoodSelection