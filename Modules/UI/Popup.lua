local _, ns = ...

if not ns.IsClass("HUNTER") then return end

local function CreatePopup(title, width, height, parent)
    local frame = CreateFrame(
        "Frame", nil, parent or UIParent,
        "BasicFrameTemplateWithInset,SecureHandlerBaseTemplate"
    )
    frame:SetSize(width, height)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetDontSavePosition(true)
    frame:Hide()

    local db = ForeverHunterPetUtilityDB
    db.positions = db.positions or {}

    local position = db.positions[title]

    if position then
        frame:SetPoint(
            position.point, UIParent, position.relativePoint,
            position.x, position.y
        )
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 150)
    end

    local header = frame.TitleText
        or (frame.TitleContainer and frame.TitleContainer.TitleText)

    if header then
        header:SetText(title)
    else
        header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        header:SetPoint("TOP", 0, -5)
        header:SetText(title)
    end

    local dragging = false

    local function StopMoving()
        if not dragging then return end

        if InCombatLockdown() then
            frame:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end

        frame:StopMovingOrSizing()
        dragging = false

        local point, _, relativePoint, x, y = frame:GetPoint()

        db.positions[title] = {
            point = point,
            relativePoint = relativePoint,
            x = x,
            y = y
        }
    end

    local drag = CreateFrame("Frame", nil, frame)
    drag:SetPoint("TOPLEFT", frame, "TOPLEFT")
    drag:SetPoint("BOTTOMRIGHT", frame.CloseButton, "BOTTOMLEFT")
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")

    drag:SetScript("OnDragStart", function()
        if InCombatLockdown() then return end
        dragging = true
        frame:StartMoving()
    end)

    drag:SetScript("OnDragStop", StopMoving)
    drag:SetScript("OnHide", StopMoving)

    frame:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_REGEN_ENABLED" then
            self:UnregisterEvent(event)
            StopMoving()
        end
    end)

    local canvas = CreateFrame("Frame", nil, frame)
    canvas:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -40)
    canvas:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)

    local popup = {}

    function popup.Show()
        frame:Show()
    end

    function popup.Hide()
        frame:Hide()
    end

    function popup.IsShown()
        return frame:IsShown()
    end

    function popup.Canvas()
        return canvas
    end

    local nativeClose = frame.CloseButton
    nativeClose:Hide()

    local close = CreateFrame(
        "Button", nil, frame,
        "UIPanelCloseButton,SecureHandlerClickTemplate"
    )
    close:SetAllPoints(nativeClose)
    close:SetFrameRef("popup", frame)
    close:SetAttribute("_onclick", [[
        self:GetFrameRef("popup"):Hide()
    ]])

    frame.CloseButton = close

    ns.ApplySkin(frame)

    return popup
end

ns.CreatePopup = CreatePopup
