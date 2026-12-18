local _, ns = ...

function ns.ApplySkin(frame)
    if not ElvUI then return end

    local E = ElvUI[1]
    local S = E:GetModule("Skins", true)

    if S and S.HandleFrame then
        S:HandleFrame(frame)
    end
end

function ns.ApplyCheckBoxSkin(button)
    if not ElvUI then return end

    local E = ElvUI[1]
    local S = E:GetModule("Skins", true)

    if S and S.HandleCheckBox then
        S:HandleCheckBox(button)
    end
end