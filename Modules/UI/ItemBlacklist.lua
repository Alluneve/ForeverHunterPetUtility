local _, ns = ...
if not ns.IsClass("HUNTER") then return end

local columns, rows, pitch = 8, 4, 40
local width, height = columns * pitch, rows * pitch

function ns.CreateItemBlacklist(parent, blacklist)
    local grid = {}
    local view = CreateFrame("Frame", nil, parent)
    view:SetSize(width, height)
    view:EnableMouseWheel(true)
    view:EnableMouse(true)
    local page = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    page:SetPoint("TOP", view, "BOTTOM", 0, -8)
    local cells, ids = {}, {}
    local offset, maxOffset = 0, 0
    local changed, dragging
    local ghost = CreateFrame("Frame", nil, UIParent)
    ghost:SetFrameStrata("TOOLTIP")
    ghost:SetSize(34, 34)
    ghost:Hide()
    local image = ghost:CreateTexture(nil, "ARTWORK")
    image:SetAllPoints()
    image:SetAlpha(0.8)

    local function Follow(self)
        local x, y = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    end

    local function CancelDrag()
        ghost:SetScript("OnUpdate", nil)
        ghost:Hide()
        dragging = nil
    end

    local pending = {}
    local function Paint()
        wipe(pending)
        for i, cell in ipairs(cells) do
            local id = ids[offset * columns + i]
            cell.itemID = id
            cell.icon:SetTexture(id and (C_Item.GetItemIconByID(id) or 134400) or "Interface\\Buttons\\UI-EmptySlot")
            cell.icon:SetAlpha(id and 1 or 0.32)
            local quality = id and select(3, C_Item.GetItemInfo(id))
            if quality then
                local r, g, b = C_Item.GetItemQualityColor(quality)
                cell.border:SetVertexColor(r, g, b)
            else
                if id then pending[id] = true end
                cell.border:SetVertexColor(0.42, 0.39, 0.32)
            end
        end
        if next(pending) then
            view:RegisterEvent("GET_ITEM_INFO_RECEIVED")
        else
            view:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
        end
        page:SetFormattedText("%d blocked   /   Rows %d-%d of %d", #ids, offset+1, offset+rows, maxOffset+rows)
    end

    view:SetScript("OnEvent", function(self, _, id, success)
        if not pending[id] then return end
        pending[id] = nil
        if success then
            local _, _, quality = C_Item.GetItemInfo(id)
            if quality then
                for _, cell in ipairs(cells) do
                    if cell.itemID == id then
                        local r,g,b = C_Item.GetItemQualityColor(quality)
                        cell.border:SetVertexColor(r,g,b)
                        cell.icon:SetTexture(C_Item.GetItemIconByID(id) or 134400)
                        break
                    end
                end
            end
        end
        if not next(pending) then self:UnregisterEvent("GET_ITEM_INFO_RECEIVED") end
    end)

    function grid.Refresh()
        wipe(ids)
        for id, blocked in pairs(blacklist) do
            if blocked then ids[#ids+1] = id end
        end
        table.sort(ids)
        maxOffset = math.max(0, math.floor(#ids / columns) + 1 - rows)
        offset = math.min(offset, maxOffset)
        Paint()
    end

    local function Modify(id, add)
        if not id or not view:IsVisible() or InCombatLockdown() then return end
        if add == (blacklist[id] == true) then return end
        -- Both drag-and-drop and Shift-click enter here. Removal is unrestricted by diet.
        if add then
            if not UnitExists("pet") then
                UIErrorsFrame:AddMessage("Call a pet to check its food first.", 1, 0.3, 0.2)
                return
            end
            if not C_PetInfo.CanPetEatItem(id) then
                UIErrorsFrame:AddMessage("Your current pet cannot eat that item.", 1, 0.3, 0.2)
                return
            end
        end
        blacklist[id] = add or nil
        grid.Refresh()
        if add and maxOffset > 0 then
            for i, item in ipairs(ids) do
                if item == id then
                    local row = math.floor((i-1)/columns)
                    offset = math.max(row-rows+1, math.min(row, offset))
                    Paint()
                    break
                end
            end
        end
        if changed then changed(id, add) end
    end

    local function Receive()
        local kind, id = GetCursorInfo()
        if kind ~= "item" or not id then return end
        ClearCursor()
        Modify(id, true)
    end

    local function Click(self, mouse)
        if GetCursorInfo() then
            Receive()
        elseif mouse == "RightButton" then
            Modify(self.itemID, false)
            GameTooltip:Hide()
        end
    end

    local function StartDrag(self)
        if not self.itemID or GetCursorInfo() or InCombatLockdown() then return end
        GameTooltip:Hide()
        dragging = self.itemID
        image:SetTexture(self.icon:GetTexture())
        Follow(ghost)
        ghost:Show()
        ghost:SetScript("OnUpdate", Follow)
    end

    local function StopDrag()
        local id = dragging
        CancelDrag()
        if id and not view:IsMouseOver() then Modify(id, false) end
    end

    local function Tooltip(self)
        if dragging then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.itemID then
            GameTooltip:SetItemByID(self.itemID)
            GameTooltip:AddLine("Right-click or drag out to remove.", 1, 0.82, 0)
        else
            GameTooltip:SetText("Drop pet food here")
        end
        GameTooltip:Show()
    end
    local function Leave() GameTooltip:Hide() end

    -- Reuse a fixed pool of visible slots, even for long lists.
    for i = 1, columns * rows do
        local cell = CreateFrame("Button", nil, view)
        cells[i] = cell
        cell:SetSize(38, 38)
        cell:SetPoint("TOPLEFT", (i-1)%columns*pitch+1, -math.floor((i-1)/columns)*pitch-1)
        cell.border = cell:CreateTexture(nil, "BACKGROUND")
        cell.border:SetAllPoints()
        cell.border:SetColorTexture(1,1,1)
        local bg = cell:CreateTexture(nil, "BORDER")
        bg:SetPoint("TOPLEFT", 1, -1)
        bg:SetPoint("BOTTOMRIGHT", -1, 1)
        bg:SetColorTexture(0.06,0.055,0.045)
        cell.icon = cell:CreateTexture(nil, "ARTWORK")
        cell.icon:SetPoint("TOPLEFT", 2, -2)
        cell.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        cell:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        cell:RegisterForDrag("LeftButton")
        cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        cell:SetScript("OnClick", Click)
        cell:SetScript("OnDragStart", StartDrag)
        cell:SetScript("OnDragStop", StopDrag)
        cell:SetScript("OnReceiveDrag", Receive)
        cell:SetScript("OnEnter", Tooltip)
        cell:SetScript("OnLeave", Leave)
    end
    view:SetScript("OnMouseWheel", function(_, delta)
        local nextRow = math.max(0, math.min(maxOffset, offset-delta))
        if nextRow == offset then return end
        offset = nextRow
        GameTooltip:Hide()
        Paint()
    end)
    view:SetScript("OnReceiveDrag", Receive)
    view:SetScript("OnHide", function(self)
        self:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
        CancelDrag()
    end)
    view:SetScript("OnShow", grid.Refresh)
    if view:IsVisible() then grid.Refresh() end

    -- The hook is inert outside this editor. Never pick up a real item to remove an entry.
    if HandleModifiedItemClick then
        hooksecurefunc("HandleModifiedItemClick", function(link)
            if view:IsVisible() and IsShiftKeyDown() and type(link) == "string" then
                local id = link:match("|Hitem:(%d+)")
                if id then Modify(tonumber(id), true) end
            end
        end)
    end

    function grid.Show() view:Show() end
    function grid.Hide() view:Hide() end
    function grid.SetPoint(...) view:SetPoint(...) end
    function grid.OnChanged(callback) changed = callback end
    return grid
end
