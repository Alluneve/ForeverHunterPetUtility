local addonName, ns = ...

if not ns.IsClass("HUNTER") then return end

local service = Alluneve and Alluneve.Debug
local function NoOp() end

ns.Log = service and service.RegisterYourself and service.RegisterYourself(addonName) or {
    Debug = NoOp,
    Info = NoOp,
    Warn = NoOp,
    Error = NoOp,
}
