local _, ns = ...

if not ns.IsClass("HUNTER") then return end

local function CreatePopup(title, width, height, parent)
    local frame = CreateFrame(
        "Frame", nil, parent or UIParent,
        "BackdropTemplate,SecureHandlerBaseTemplate"
    )
    frame:SetSize(width, height)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 150)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:Hide()

    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 }
    })

    local header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOP", 0, -16)
    header:SetText(title)

    local canvas = CreateFrame("Frame", nil, frame)
    canvas:SetPoint("TOPLEFT", 12, -40)
    canvas:SetPoint("BOTTOMRIGHT", -12, 12)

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

    local close = CreateFrame(
        "Button", nil, frame,
        "UIPanelCloseButton,SecureHandlerClickTemplate"
    )
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetFrameRef("popup", frame)
    close:SetAttribute("_onclick", [[
        self:GetFrameRef("popup"):Hide()
    ]])

    return popup
end

ns.CreatePopup = CreatePopup