local _, ns = ...
if not ns.IsClass("HUNTER") then return end

-- Only plain shots on Blizzard bars qualify. Never edit macros or saved keys.
local PetAttack = {}
ns.PetAttack = PetAttack
local events = CreateFrame("Frame")
local enabled, manageGrowl, running, owner
local shots = { 75, 3044, 19434, 2643, 1978, 5116, 3034, 3043, 20736, 19801, 1310687 }
local names, buttons = {}, {}
local bindingsChanged
local ActionInfo = GetActionInfo or (C_ActionBar and C_ActionBar.GetActionInfo)
local bars = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }
local pageRule = "[vehicleui][possessbar][overridebar] inactive; [bar:1] first; other"
-- Only this owner's temporary overrides are cleared. Paging works during combat.
local pageChanged = [[
    self:ClearBindings()
    if newstate ~= "inactive" then
        for i = 1, self:GetAttribute("count") do
            if newstate == "first" or not self:GetAttribute("main"..i) then
                self:SetBindingClick(false, self:GetAttribute("key"..i), self:GetAttribute("target"..i))
            end
        end
    end
]]

local function PrepareShot(id, spell, down)
    local button = buttons[id]
    if not button then
        button = CreateFrame("Button", "FHPUShot" .. id, UIParent, "SecureActionButtonTemplate")
        button:RegisterForClicks("AnyDown", "AnyUp")
        button:SetAttribute("*type1", "macro")
        buttons[id] = button
    end
    if button.down ~= down then
        button:SetAttribute("useOnKeyDown", down)
        button.down = down
    end
    if button.attack ~= enabled or button.growl ~= manageGrowl or button.spell ~= spell then
        local base = spell
        -- One hunter cast per press. Repeated Auto Shot presses must not toggle it off.
        if id == 75 then
            spell = "!" .. spell
        else
            local rank = C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id)
            if rank and rank ~= "" then spell = spell .. "(" .. rank .. ")" end
        end
        -- Pet commands follow the cast independently, even if the pet is absent.
        -- Never follow !Auto Shot with a request to switch to melee.
        local action = "/cast " .. spell
            .. (id ~= 75 and "\n/startattack [@target,harm,nodead,nochanneling]" or "")
            .. (enabled and "\n/petattack [@target,harm,nodead,pet]" or "")
        ns.Growl.ConfigureShot(button, action, manageGrowl)
        button.attack, button.growl, button.spell = enabled, manageGrowl, base
    end
    return button:GetName()
end

local function Link(count, key, name, main)
    if not key then return count end
    count = count + 1
    if owner:GetAttribute("key"..count) == key and owner:GetAttribute("target"..count) == name
        and owner:GetAttribute("main"..count) == main then return count end
    bindingsChanged = true
    owner:SetAttribute("key"..count, key)
    owner:SetAttribute("target"..count, name)
    owner:SetAttribute("main"..count, main)
    return count
end

local function Scan()
    local count = 0
    bindingsChanged = false
    local down = C_CVar.GetCVarBool("ActionButtonUseKeyDown")
    for bar, prefix in ipairs(bars) do
        local main = bar == 1
        local command = main and "ACTIONBUTTON" or "MULTIACTIONBAR" .. (bar - 1) .. "BUTTON"
        for index = 1, 12 do
            local frame = _G[prefix .. index]
            local slot = main and index or (frame and (frame.action or frame:GetAttribute("action")))
            if slot and frame then
                local kind, id = ActionInfo(slot)
                if kind == "spell" and id then
                    local spell = C_Spell.GetSpellName(id)
                    if names[spell] then
                        local first, second = GetBindingKey(command .. index)
                        if first then
                            local name = PrepareShot(id, spell, down)
                            count = Link(count, first, name, main)
                            count = Link(count, second, name, main)
                        end
                    end
                end
            end
        end
    end
    if not bindingsChanged and count == owner:GetAttribute("count") then return end
    ns.Log.Debug("Linked shot keys", count)
    owner:SetAttribute("count", count)
    local state = SecureCmdOptionParse(pageRule) or "inactive"
    owner:SetAttribute("state-fhpupage", "inactive")
    owner:SetAttribute("state-fhpupage", state)
end

-- Coalesce action-bar bursts into a single pass on the next frame.
local function Flush(self)
    self:SetScript("OnUpdate", nil)
    if InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    if not running or not ActionInfo then return end
    if self.spellsDirty then
        wipe(names)
        for _, id in ipairs(shots) do
            local spell = C_Spell.GetSpellName(id)
            if spell then names[spell] = true end
        end
        self.spellsDirty = false
    end
    Scan()
end

local function Schedule(self, event, key)
    if event == "CVAR_UPDATE" and key ~= "ActionButtonUseKeyDown" and key ~= "ACTION_BUTTON_USE_KEY_DOWN" then return end
    if event == "SPELLS_CHANGED" then self.spellsDirty = true end
    if InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
    elseif not self:GetScript("OnUpdate") then
        self:SetScript("OnUpdate", Flush)
    end
end
events:SetScript("OnEvent", Schedule)

local function Apply()
    if not enabled then
        if running then
            running = false
            events:UnregisterAllEvents()
            events:SetScript("OnUpdate", nil)
            UnregisterStateDriver(owner, "fhpupage")
            owner:SetAttribute("count", 0)
            ClearOverrideBindings(owner)
        end
        return
    end
    if not running then
        running = true
        owner = owner or CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
        owner:SetAttribute("count", 0)
        owner:SetAttribute("_onstate-fhpupage", pageChanged)
        RegisterStateDriver(owner, "fhpupage", pageRule)
        events:RegisterEvent("UPDATE_BINDINGS")
        events:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
        events:RegisterEvent("SPELLS_CHANGED")
        events:RegisterEvent("CVAR_UPDATE")
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
        events.spellsDirty = true
    end
    -- Growl and preference changes only change the commands, never the keys.
    if events.spellsDirty then
        Flush(events)
    else
        local down = C_CVar.GetCVarBool("ActionButtonUseKeyDown")
        for id, b in pairs(buttons) do PrepareShot(id, b.spell, down) end
    end
end

function PetAttack.Enable(value)
    if enabled == value then return end
    enabled = value
    Apply()
end

function PetAttack.SetGrowl(active)
    if manageGrowl == active then return end
    manageGrowl = active
    if enabled then Apply() end
end
