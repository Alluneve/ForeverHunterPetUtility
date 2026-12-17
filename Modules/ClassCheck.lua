local _, ns = ...
local _, playerClass = UnitClass("player")

function ns.IsClass(class)
    return playerClass == class
end