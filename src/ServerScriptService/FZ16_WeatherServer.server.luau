-- FZ v1.6 PRESERVADA | Only publishes independent weather attributes.
-- Does not touch combat, players, movement, loot, damage, VIP, or the zone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local state = ReplicatedStorage:WaitForChild("FZState")
local controller = require(script.Parent:WaitForChild("FZ16_WeatherAPI"))
local rng = Random.new()
local options = {"ensolarado", "nublado", "chuvoso", "neblina"}
local last = "ensolarado"
local lastChange = os.clock()

controller.resetarClima()

state:GetAttributeChangedSignal("Status"):Connect(function()
    local status = state:GetAttribute("Status")
    if typeof(status) == "string" and string.find(status, "PREPARANDO BATTLE ROYALE", 1, true) == 1 then
        controller.resetarClima()
        last = "ensolarado"
        lastChange = os.clock()
    end
end)

while true do
    task.wait(8)
    local stage = state:GetAttribute("Stage") or 0
    local status = state:GetAttribute("Status") or ""
    local inMatch = stage > 0 and not string.find(status, "BOOYAH", 1, true)
    if inMatch and not controller.estaManual() and (os.clock() - lastChange) >= 195 then
        local pick = options[rng:NextInteger(1, #options)]
        if pick == last then
            pick = options[(table.find(options, pick) % #options) + 1]
        end
        controller.setAutomatico(pick)
        last = pick
        lastChange = os.clock()
    elseif not inMatch then
        lastChange = os.clock()
    end
end
