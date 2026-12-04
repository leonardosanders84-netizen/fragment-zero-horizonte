-- FZ v1.6 PRESERVADA | Weather API. Sidecar to original gameplay.
-- From the SERVER Command Bar during Play:
-- require(game.ServerScriptService.FZ16_WeatherAPI).setClima("chuvoso")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local state = ReplicatedStorage:WaitForChild("FZState")

local API = {}
local names = {
    ensolarado = "ensolarado",
    nublado = "nublado",
    chuvoso = "chuvoso",
    neblina = "neblina",
    neblinado = "neblina",
}

local function publish(kind, manual)
    state:SetAttribute("FZ16_Clima", kind)
    state:SetAttribute("FZ16_ClimaManual", manual)
    state:SetAttribute("FZ16_ClimaDesde", workspace:GetServerTimeNow())
end

function API.setClima(kind)
    if typeof(kind) ~= "string" then
        return false, "Clima deve ser texto"
    end
    local normalized = names[string.lower(kind)]
    if not normalized then
        return false, "Use: ensolarado, nublado, chuvoso ou neblina"
    end
    publish(normalized, true)
    return true, normalized
end

function API.resetarClima()
    publish("ensolarado", false)
    return true
end

function API.setAutomatico(kind)
    if typeof(kind) ~= "string" then return false end
    local normalized = names[string.lower(kind)]
    if not normalized then return false end
    if state:GetAttribute("FZ16_ClimaManual") == true then return false end
    publish(normalized, false)
    return true
end

function API.estaManual()
    return state:GetAttribute("FZ16_ClimaManual") == true
end

return API
