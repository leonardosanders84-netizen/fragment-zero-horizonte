-- FRAGMENT ZERO HORIZONTE v1.5 | BR48 / FERROLHO + PORTAS + JANELAS
-- A arena estatica FZLandscape ja existe dentro do arquivo do Studio.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local MarketplaceService = game:GetService("MarketplaceService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Catalog = require(ReplicatedStorage:WaitForChild("FZWeaponCatalog"))
local Weapons = Catalog.Weapons
local WindowService = require(game:GetService("ServerScriptService"):WaitForChild("FZ18_WindowService"))
local FlightService = require(game:GetService("ServerScriptService"):WaitForChild("FZ20_FlightService"))

local CONFIG = {
    WaitSeconds = RunService:IsStudio() and 12 or 55,
    RoundSeconds = RunService:IsStudio() and 420 or 1200,
    MinPlayers = RunService:IsStudio() and 1 or 2,
    MaxPlayersPerRound = 48,
    SpectateRespawnDelay = 3,
    GroundFallY = -65,
    LobbyPoint = Vector3.new(0, 194, 1730),
}
local rng = Random.new()
Players.CharacterAutoLoads = false

local function ensure(parent, className, name)
    local existing = parent:FindFirstChild(name)
    if existing then
        assert(existing.ClassName == className, "FZ: " .. name .. " com classe incorreta")
        return existing
    end
    local object = Instance.new(className)
    object.Name = name
    object.Parent = parent
    return object
end
local world = Workspace:WaitForChild("FZLandscape")
local spawnFolder = world:WaitForChild("FZSpawnPoints")
local lootFolder = world:WaitForChild("FZLootPoints")
local spawnPoints = spawnFolder:GetChildren()
local lootPoints = lootFolder:GetChildren()
assert(#spawnPoints >= 8 and #lootPoints >= 12, "FZ: pontos do mapa ausentes")
local remotes = ensure(ReplicatedStorage, "Folder", "FZRemotes")
local shootRemote = ensure(remotes, "RemoteEvent", "Shoot")
local reloadRemote = ensure(remotes, "RemoteEvent", "Reload")
local traceRemote = ensure(remotes, "RemoteEvent", "Trace")
local muzzleRemote = ensure(remotes, "RemoteEvent", "Muzzle")
local hitMarkerRemote = ensure(remotes, "RemoteEvent", "HitMarker")
local bridgeRemote = ensure(remotes, "RemoteEvent", "Bridge")
local shopRemote = ensure(remotes, "RemoteEvent", "Shop")
local healRemote = ensure(remotes, "RemoteEvent", "UseInjector")
local sprintRemote = ensure(remotes, "RemoteEvent", "Sprint")
local throwRemote = ensure(remotes, "RemoteEvent", "ThrowGrenade")
local grenadeFXRemote = ensure(remotes, "RemoteEvent", "GrenadeFX")
local state = ensure(ReplicatedStorage, "Folder", "FZState")
local dynamicLoot = ensure(Workspace, "Folder", "FZDynamicLoot")
local grenadeFolder = ensure(Workspace, "Folder", "FZGrenades")

local active = {}
local participants = {}
local damageSource = {}
local lastShot = {}
local boltUntil = {}
local shotBloom = {}
local lastSprintRequest = {}
local SPRINT_SPEED = 25
local WALK_SPEED = 16
local reloadToken = {}
local lastCover = {}
local ownership = {}
local shopLast = {}
local spawnSerial = {}
local loading = {}
local injectorBusy = {}
local injectorNext = {}
local MAX_ARMOR = 100
local MAX_INJECTORS = 3
local MAX_FRAGS = 3
local MAX_SMOKES = 2
local FRAG_RADIUS = 24
local lastGrenadeThrow = {}
local MAX_RESERVE = Catalog.MaxReserve or 220
local roundActive = false
local combatEnabled = false
local roundSerial = 0
local phase = 0
local zoneCenter = Vector3.new(0, 0, 0)
local zoneRadius = 2150
local zoneDamage = 0
local nextZoneCenter = Vector3.zero
local nextZoneRadius = 2150
local nextZoneVisible = false
local roundStartingCount = 0
local lobbyPlatform = world:FindFirstChild("Lobby_Seguro")

-- v1.9: controle manual, autoritativo e independente das portas.
-- Nao modifica municao, armas, granadas, loot, VIP ou dano.
local DoorService = require(game:GetService("ServerScriptService"):WaitForChild("FZ19_DoorService"))
DoorService.Setup(world)

local function owned(player, number)
    return ownership[player] and ownership[player][number] == true
end
local function verifyPass(player, number)
    local gun = Weapons[number]
    if not gun or not gun.vip or player.Parent ~= Players then return false end
    if RunService:IsStudio() and Catalog.StudioVIPPreview then
        ownership[player] = ownership[player] or {}
        ownership[player][number] = true
        player:SetAttribute("FZOwns" .. number, true)
        return true
    end
    if type(gun.gamePassId) ~= "number" or gun.gamePassId <= 0 then return false end
    local ok, hasPass = pcall(function()
        return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gun.gamePassId)
    end)
    if not ok then
        warn("FZ loja: consulta de passe falhou", gun.name, tostring(hasPass))
        return false
    end
    if hasPass then
        ownership[player] = ownership[player] or {}
        ownership[player][number] = true
        player:SetAttribute("FZOwns" .. number, true)
    end
    return hasPass == true
end
local function loadPasses(player)
    ownership[player] = {}
    player:SetAttribute("FZSelectedVIP", 0)
    for number, gun in pairs(Weapons) do
        if gun.vip then
            player:SetAttribute("FZOwns" .. number, false)
            task.spawn(verifyPass, player, number)
        end
    end
end
shopRemote.OnServerEvent:Connect(function(player, action, number)
    if typeof(action) ~= "string" or typeof(number) ~= "number" or number % 1 ~= 0 then return end
    local gun = Weapons[number]
    if not gun or not gun.vip then return end
    local now = os.clock()
    if now - (shopLast[player] or -100) < 0.35 then return end
    shopLast[player] = now
    if action == "select" then
        if owned(player, number) or verifyPass(player, number) then
            player:SetAttribute("FZSelectedVIP", number)
            player:SetAttribute("FZShopMessage", gun.name .. " selecionada para o proximo loot")
        else
            player:SetAttribute("FZShopMessage", "Arma nao adquirida")
        end
    elseif action == "buy" then
        if owned(player, number) then
            player:SetAttribute("FZShopMessage", "Voce ja possui esta arma")
        elseif type(gun.gamePassId) ~= "number" or gun.gamePassId <= 0 then
            player:SetAttribute("FZShopMessage", "Cadastre o Game Pass e seu ID no FZWeaponCatalog")
        else
            local ok, err = pcall(function()
                MarketplaceService:PromptGamePassPurchase(player, gun.gamePassId)
            end)
            if not ok then warn("FZ: falha ao abrir loja", tostring(err)) end
        end
    end
end)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
    if not bought or player.Parent ~= Players then return end
    for number, gun in pairs(Weapons) do
        if gun.vip and gun.gamePassId and gun.gamePassId > 0 and gun.gamePassId == id then
            task.spawn(function()
                if verifyPass(player, number) then
                    player:SetAttribute("FZShopMessage", gun.name .. " desbloqueada")
                else
                    player:SetAttribute("FZShopMessage", "Compra pendente de confirmacao")
                end
            end)
            break
        end
    end
end)

local function nextSerial(player)
    local s = (spawnSerial[player] or 0) + 1
    spawnSerial[player] = s
    return s
end
local function loadCharacter(player, wanted)
    while loading[player] do
        if player.Parent ~= Players or spawnSerial[player] ~= wanted then return false end
        task.wait(0.05)
    end
    if player.Parent ~= Players or spawnSerial[player] ~= wanted then return false end
    loading[player] = true
    local ok, err = pcall(function() player:LoadCharacterAsync() end)
    loading[player] = nil
    if not ok then warn("FZ: LoadCharacterAsync", player.Name, tostring(err)) end
    return ok and player.Parent == Players and spawnSerial[player] == wanted
end
local function clearWeapon(player)
    local backpack = player:FindFirstChildOfClass("Backpack")
    for _, container in ipairs({backpack, player.Character}) do
        if container then
            local old = container:FindFirstChild("FZ Weapon")
            if old then old:Destroy() end
        end
    end
end
local function equipWeapon(player)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not humanoid or humanoid.Health <= 0 or not backpack then return end
    clearWeapon(player)
    local weaponId = player:GetAttribute("FZWeapon") or 0
    local gun = Weapons[weaponId]
    if not gun then return end
    local tool = Instance.new("Tool")
    tool.Name = "FZ Weapon"
    tool.ToolTip = gun.name .. " | " .. (gun.weaponClass or "RIFLE") .. " | R: recarregar"
    tool.CanBeDropped = false
    tool.RequiresHandle = true
    tool:SetAttribute("FZWeaponIndex", weaponId)
    -- v1.2: arma modelada com partes arredondadas, nao apenas blocos quadrados.
    -- O Handle invisivel mantem a compatibilidade com os Tools e os personagens R15/R6.
    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(0.36, 0.52, 0.7)
    handle.Transparency = 1
    handle.CanCollide = false
    handle.CanTouch = false
    handle.CanQuery = false
    handle.Massless = true
    handle.Parent = tool

    local isSniper = gun.sniper == true or gun.weaponClass == "SNIPER"
    local isSMG = gun.weaponClass == "SMG"
    local isLMG = gun.weaponClass == "LMG"
    local isAK = gun.pattern == "AK"
    local metal = Enum.Material.Metal
    local polymer = Enum.Material.SmoothPlastic
    local dark = Color3.fromRGB(24, 29, 34)
    local black = Color3.fromRGB(12, 16, 21)
    local graphite = Color3.fromRGB(49, 55, 61)
    local steel = Color3.fromRGB(90, 95, 102)
    local skin = dark:Lerp(gun.color, gun.vip and 0.18 or 0.07)
    local barrelLength = isSniper and 2.55 or (isSMG and 0.92 or (isLMG and 1.83 or 1.48))
    local barrelEnd = -0.87 - barrelLength
    local parts = 0

    local function detail(name, size, offset, color, material, shape, rotation, transparency)
        local part
        if shape == "Wedge" then
            part = Instance.new("WedgePart")
        else
            part = Instance.new("Part")
            if shape == "Ball" then part.Shape = Enum.PartType.Ball end
            if shape == "Cylinder" then part.Shape = Enum.PartType.Cylinder end
        end
        part.Name = name
        part.Size = size
        local r = rotation or Vector3.zero
        part.CFrame = handle.CFrame * CFrame.new(offset)
            * CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
        part.Color = color or dark
        part.Material = material or metal
        part.Transparency = transparency or 0
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.Massless = true
        part.CastShadow = true
        part.Parent = tool
        local weld = Instance.new("WeldConstraint")
        weld.Name = "Weld"; weld.Part0 = handle; weld.Part1 = part; weld.Parent = part
        parts += 1
        return part
    end
    local function tube(name, length, diameter, at, color, rotation)
        -- Cylinder do Roblox tem eixo X. Y=90 orienta esse eixo para -Z.
        return detail(name, Vector3.new(length, diameter, diameter), at,
            color, metal, "Cylinder", rotation or Vector3.new(0, 90, 0))
    end

    -- Receptor de perfil arredondado, conjunto superior e linhas de montagem.
    detail("Receptor_curvo", Vector3.new(0.73, 0.61, isSniper and 1.88 or 1.45),
        Vector3.new(0, 0.08, 0), skin, metal, "Ball")
    detail("Tampa_superior", Vector3.new(0.53, 0.20, 1.38),
        Vector3.new(0, 0.38, -0.24), graphite, metal, "Wedge")
    detail("Receptor_inferior", Vector3.new(0.49, 0.35, 0.93),
        Vector3.new(0, -0.23, 0.12), dark, polymer, "Wedge",
        Vector3.new(0, 180, 0))
    detail("Janela_ejetora", Vector3.new(0.045, 0.20, 0.39),
        Vector3.new(0.36, 0.15, -0.32), black, metal)
    local boltBody = detail("Ferrolho", Vector3.new(0.075, 0.09, 0.49),
        Vector3.new(0.40, 0.09, -0.25), steel, metal)
    local boltKnob = detail("Puxador_ferrolho", Vector3.new(0.22, 0.17, 0.16),
        Vector3.new(0.52, 0.05, 0.00), black, polymer, "Ball")
    if gun.boltAction then
        for _, part in ipairs({boltBody, boltKnob}) do
            local fixedWeld = part:FindFirstChild("Weld")
            if fixedWeld then fixedWeld:Destroy() end
        end
        local motor = Instance.new("Motor6D")
        motor.Name = "FZBoltMotor"
        motor.Part0 = handle
        motor.Part1 = boltBody
        motor.C0 = CFrame.new(0.40, 0.09, -0.25)
        motor.C1 = CFrame.identity
        motor.Parent = handle
        local handleWeld = Instance.new("WeldConstraint")
        handleWeld.Name = "PuxadorMóvel"
        handleWeld.Part0 = boltBody
        handleWeld.Part1 = boltKnob
        handleWeld.Parent = boltKnob
        detail("Janela_ejecao_da_capsula", Vector3.new(0.045, 0.15, 0.32),
            Vector3.new(0.37, 0.27, -0.51), black, metal)
        detail("Trava_ferrolho", Vector3.new(0.12, 0.13, 0.18),
            Vector3.new(0.36, 0.17, -0.10), graphite, metal, "Ball")
    end
    detail("Trilho_superior", Vector3.new(0.31, 0.095, 1.59),
        Vector3.new(0, 0.51, -0.21), black, metal)
    for n = 0, 6 do
        detail("Trilho_dente_" .. n, Vector3.new(0.39, 0.065, 0.115),
            Vector3.new(0, 0.565, -0.82 + n * 0.215), graphite, metal)
    end

    -- Cano redondo, guarda-mao com aletas de ventilacao e freio de boca.
    tube("Cano_aco", barrelLength, isSniper and 0.20 or 0.25,
        Vector3.new(0, 0.15, -0.87 - barrelLength/2), steel)
    tube("Revestimento_cano", isSniper and 0.83 or (isSMG and 0.77 or 1.07),
        isSniper and 0.37 or 0.48,
        Vector3.new(0, 0.13, isSniper and -1.23 or -1.25), skin)
    for n = 0, 3 do
        local dz = -0.99 - n * 0.20
        detail("Respiro_direito_" .. n, Vector3.new(0.025, 0.075, 0.11),
            Vector3.new(0.26, 0.15, dz), black, polymer)
        detail("Respiro_esquerdo_" .. n, Vector3.new(0.025, 0.075, 0.11),
            Vector3.new(-0.26, 0.15, dz), black, polymer)
    end
    tube("Freio_boca", isSniper and 0.33 or 0.23, isSniper and 0.31 or 0.28,
        Vector3.new(0, 0.15, barrelEnd - 0.10), black)
    tube("Boca_interior", 0.024, 0.125,
        Vector3.new(0, 0.15, barrelEnd - (isSniper and 0.28 or 0.19)),
        Color3.fromRGB(6, 8, 11))

    -- Coronha separada, amortecedor de ombro e empunhadura ergonomica.
    tube("Coronha_trilho_d", isSMG and 0.58 or 1.08, 0.105,
        Vector3.new(0.22, 0.11, isSMG and 0.78 or 1.03), graphite)
    tube("Coronha_trilho_e", isSMG and 0.58 or 1.08, 0.105,
        Vector3.new(-0.22, 0.11, isSMG and 0.78 or 1.03), graphite)
    detail("Apoio_ombro", Vector3.new(0.68, 0.68, 0.27),
        Vector3.new(0, 0.08, isSMG and 1.17 or 1.67), black, polymer, "Ball")
    detail("Encosto_bochecha", Vector3.new(0.49, 0.16, 0.84),
        Vector3.new(0, 0.35, isSMG and 0.66 or 1.14), dark, polymer, "Ball")
    detail("Empunhadura_anatomica", Vector3.new(0.30, 0.79, 0.37),
        Vector3.new(0, -0.60, 0.34), black, polymer, "Wedge", Vector3.new(-14, 0, 0))
    for n = 1, 3 do
        detail("Textura_grip_" .. n, Vector3.new(0.32, 0.024, 0.26),
            Vector3.new(0, -0.42 - n * 0.11, 0.33), graphite, polymer,
            nil, Vector3.new(-14, 0, 0))
    end
    detail("Guarda_gatilho", Vector3.new(0.31, 0.075, 0.48),
        Vector3.new(0, -0.54, -0.09), steel, metal)
    detail("Gatilho", Vector3.new(0.11, 0.29, 0.09),
        Vector3.new(0, -0.44, 0.03), black, metal, "Wedge")
    detail("Carregador_inclinado", Vector3.new(isSniper and 0.34 or 0.40,
            isSniper and 0.67 or 0.95, 0.42),
        Vector3.new(0, isSniper and -0.66 or -0.81, -0.28),
        graphite, metal, "Wedge", Vector3.new(-10, 0, 0))
    detail("Base_carregador", Vector3.new(0.45, 0.10, 0.45),
        Vector3.new(0, isSniper and -1.00 or -1.29, -0.19), black, polymer)
    detail("Trava_carregador", Vector3.new(0.18, 0.09, 0.14),
        Vector3.new(0.30, -0.23, -0.25), steel, metal, "Ball")

    if gun.optic then
        local isScope = gun.optic.type == "scope"
        local length = isScope and (isSniper and 1.62 or 1.20) or 0.52
        detail("Base_da_optica", Vector3.new(0.30, 0.21, 0.48),
            Vector3.new(0, 0.67, -0.21), graphite, metal)
        if isScope then
            tube("Luneta_tubo_cilindrico", length, 0.47,
                Vector3.new(0, 0.90, -0.24), black)
            tube("Luneta_objetiva", 0.28, 0.65,
                Vector3.new(0, 0.90, -0.24-length/2), dark)
            tube("Luneta_ocular", 0.29, 0.54,
                Vector3.new(0, 0.90, -0.24+length/2), dark)
            tube("Lente_frontal_vidro", 0.035, 0.52,
                Vector3.new(0, 0.90, -0.24-length/2-0.17),
                Color3.fromRGB(28, 97, 132)).Material = Enum.Material.Glass
            tube("Lente_traseira_vidro", 0.035, 0.43,
                Vector3.new(0, 0.90, -0.24+length/2+0.17),
                Color3.fromRGB(29, 67, 86)).Material = Enum.Material.Glass
            tube("Anel_zoom", 0.14, 0.56,
                Vector3.new(0, 0.90, 0.10), graphite)
            tube("Torre_ajuste_optico", 0.24, 0.26,
                Vector3.new(0, 1.21, -0.32), steel, Vector3.new(0, 0, 90))
        else
            detail("Carcaca_holografica", Vector3.new(0.50, 0.48, 0.19),
                Vector3.new(0, 0.89, -0.22), black, metal, "Wedge")
            detail("Visor_holografico", Vector3.new(0.33, 0.27, 0.035),
                Vector3.new(0, 0.94, -0.34),
                Color3.fromRGB(92, 154, 170), Enum.Material.Glass,
                nil, nil, 0.40)
            detail("Ponto_optico", Vector3.new(0.055, 0.055, 0.025),
                Vector3.new(0, 0.94, -0.36), gun.color, Enum.Material.Neon, "Ball")
        end
    else
        detail("Alca_mira_iron", Vector3.new(0.18, 0.22, 0.16),
            Vector3.new(0, 0.64, -0.62), steel, metal, "Wedge")
        detail("Massa_mira_iron", Vector3.new(0.10, 0.22, 0.11),
            Vector3.new(0, 0.47, barrelEnd+0.35), black, metal)
    end
    if isSniper then
        tube("Bipe_pe_esquerdo", 0.97, 0.085,
            Vector3.new(-0.40, -0.60, -1.59), graphite,
            Vector3.new(0, 0, 72))
        tube("Bipe_pe_direito", 0.97, 0.085,
            Vector3.new(0.40, -0.60, -1.59), graphite,
            Vector3.new(0, 0, 108))
        detail("Suporte_bipe", Vector3.new(0.77, 0.11, 0.21),
            Vector3.new(0, -0.14, -1.59), dark, metal)
    else
        detail("Empunhadura_frontal", Vector3.new(0.30, 0.48, 0.31),
            Vector3.new(0, -0.33, -1.22), dark, polymer, "Ball")
    end
    -- Pequeno detalhe da faccao/raridade; neon nao cobre o corpo da arma.
    if isAK then
        -- Guarda-mao com acabamento de madeira, e carregador de dois segmentos
        -- para uma silhueta inspirada em rifles de origem AK.
        detail("AK_guarda_mao_madeira", Vector3.new(0.56, 0.28, 0.73),
            Vector3.new(0, -0.04, -1.12), Color3.fromRGB(132, 87, 52), Enum.Material.Wood, "Ball")
        detail("AK_coronha_madeira", Vector3.new(0.56, 0.37, 0.92),
            Vector3.new(0, 0.05, 1.15), Color3.fromRGB(113, 76, 51), Enum.Material.Wood, "Wedge")
        detail("AK_carregador_curvo_inferior", Vector3.new(0.38, 0.48, 0.36),
            Vector3.new(0, -1.43, -0.08), graphite, metal, "Wedge", Vector3.new(-28, 0, 0))
    elseif isLMG then
        detail("LMG_tampa_alimentacao", Vector3.new(0.71, 0.21, 1.22),
            Vector3.new(0, 0.45, -0.12), graphite, metal)
        detail("LMG_caixa_de_municao", Vector3.new(0.72, 0.70, 0.54),
            Vector3.new(0, -0.70, -0.38), dark, metal)
        detail("LMG_tampa_caixa", Vector3.new(0.77, 0.11, 0.57),
            Vector3.new(0, -0.40, -0.38), steel, metal)
        tube("LMG_bipe_esquerdo", 0.91, 0.09,
            Vector3.new(-0.38, -0.64, -1.56), steel, Vector3.new(0, 0, 73))
        tube("LMG_bipe_direito", 0.91, 0.09,
            Vector3.new(0.38, -0.64, -1.56), steel, Vector3.new(0, 0, 107))
    end
    detail("Insignia_colorida", Vector3.new(0.022, 0.07, 0.37),
        Vector3.new(-0.365, 0.17, -0.03), gun.color, Enum.Material.Neon)
    tool:SetAttribute("FZModelVersion", 15)
    tool:SetAttribute("FZPartsCount", parts)
    tool.Grip = CFrame.new(0, -0.13, -0.57)
    tool.Parent = backpack
    humanoid:EquipTool(tool)
end
local function giveWeapon(player, weaponId)
    local gun = Weapons[weaponId]
    if not gun then return end
    reloadToken[player] = nil
    player:SetAttribute("FZReloading", false)
    player:SetAttribute("FZWeapon", weaponId)
    boltUntil[player] = nil
    player:SetAttribute("FZBoltCycling", false)
    player:SetAttribute("FZAmmo", gun.mag)
    player:SetAttribute("FZReserve", math.min(MAX_RESERVE, gun.reserve or 220))
    equipWeapon(player)
end
local function resetCharacterEquipment(player)
    reloadToken[player] = nil
    player:SetAttribute("FZReloading", false)
    boltUntil[player] = nil
    player:SetAttribute("FZBoltCycling", false)
    lastShot[player] = nil
    shotBloom[player] = nil
    lastCover[player] = nil
    player:SetAttribute("FZWeapon", 0)
    player:SetAttribute("FZAmmo", 0)
    player:SetAttribute("FZReserve", 0)
    player:SetAttribute("FZBridges", 2)
    player:SetAttribute("FZArmor", 0)
    player:SetAttribute("FZInjectors", 0)
    player:SetAttribute("FZCollectibles", 0)
    player:SetAttribute("FZUsingInjector", false)
    player:SetAttribute("FZFrags", 0)
    player:SetAttribute("FZSmokes", 0)
    player:SetAttribute("FZSprinting", false)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 then humanoid.WalkSpeed = WALK_SPEED end
    injectorBusy[player] = nil
    injectorNext[player] = nil
    player:SetAttribute("FZAlive", false)
end
local function livingCount()
    local n = 0
    for player in pairs(active) do
        if player.Parent == Players and player:GetAttribute("FZAlive") == true then
            n += 1
        end
    end
    return n
end

local function setScore(player, attribute, value)
    if player.Parent ~= Players then return end
    player:SetAttribute(attribute, value)
    local leaderstats = player:FindFirstChild("leaderstats")
    if leaderstats then
        local name = (attribute == "FZKills") and "KOs" or "Mortes"
        local score = leaderstats:FindFirstChild(name)
        if score then score.Value = value end
    end
end
local function publish(status, seconds)
    state:SetAttribute("Mode", "BATTLE ROYALE SOLO")
    state:SetAttribute("Status", status)
    state:SetAttribute("Time", math.max(0, seconds or 0))
    state:SetAttribute("Alive", livingCount())
    state:SetAttribute("Stage", phase)
    state:SetAttribute("ZoneX", zoneCenter.X)
    state:SetAttribute("ZoneZ", zoneCenter.Z)
    state:SetAttribute("ZoneRadius", zoneRadius)
    state:SetAttribute("ZoneDamage", zoneDamage)
    state:SetAttribute("NextZoneX", nextZoneCenter.X)
    state:SetAttribute("NextZoneZ", nextZoneCenter.Z)
    state:SetAttribute("NextZoneRadius", nextZoneRadius)
    state:SetAttribute("NextZoneVisible", nextZoneVisible)
    state:SetAttribute("PlayersCap", CONFIG.MaxPlayersPerRound)
    state:SetAttribute("Queued", #Players:GetPlayers())
end
state:SetAttribute("WinnerId", 0)
state:SetAttribute("WinnerName", "")
publish("AGUARDANDO SOBREVIVENTES", 0)

local function lobby(player)
    if player.Parent ~= Players then return end
    local ticket = nextSerial(player)
    player:SetAttribute("FZAlive", false)
    player:SetAttribute("FZInLobby", true)
    player:SetAttribute("FZFlightPhase", "")
    if not loadCharacter(player, ticket) then return end
    if spawnSerial[player] ~= ticket then return end
    local character = player.Character
    local root = character and character:WaitForChild("HumanoidRootPart", 10)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if root and root.Parent and player.Parent == Players and spawnSerial[player] == ticket then
        local checkpoint = player:GetAttribute("FZObbyCheckpoint") or 0
        local dest = CONFIG.LobbyPoint
        if checkpoint > 0 then
            local obby = lobbyPlatform and lobbyPlatform:FindFirstChild("Percurso_Obby")
            local mark = obby and obby:FindFirstChild(string.format("Checkpoint_%02d", checkpoint))
            if mark then dest = mark.Position + Vector3.new(0, 8, 0) end
        end
        root.CFrame = CFrame.new(dest + Vector3.new(rng:NextInteger(-5,5), 4, rng:NextInteger(-5,5)))
    end
    if humanoid then
        humanoid.Died:Connect(function()
            if player.Parent == Players and player.Character == character and spawnSerial[player] == ticket
                and not active[player] then
                task.delay(1.5, function()
                    if player.Parent == Players and not active[player] and spawnSerial[player] == ticket then
                        task.spawn(lobby, player)
                    end
                end)
            end
        end)
    end
end
local function randomSpawn()
    local part = spawnPoints[rng:NextInteger(1, #spawnPoints)]
    return part.Position + Vector3.new(rng:NextInteger(-10,10), 8, rng:NextInteger(-10,10))
end
local spawnIntoArena
local dropDeathLoot -- definido apos as regras de coleta
spawnIntoArena = function(player, serial, spawnLocation)
    if player.Parent ~= Players or roundSerial ~= serial or not roundActive or not participants[player] then return false end
    local ticket = nextSerial(player)
    if not loadCharacter(player, ticket) then return false end
    if player.Parent ~= Players or roundSerial ~= serial or spawnSerial[player] ~= ticket or not roundActive or not participants[player] then return false end
    local char = player.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:WaitForChild("HumanoidRootPart", 10)
    if not root or not humanoid or humanoid.Health <= 0 then return false end
    local spawnAt = spawnLocation or randomSpawn()
    -- Encontra um apoio fisico no topo do solo ou telhado: nao teleporta para dentro do piso.
    local groundParams = RaycastParams.new()
    groundParams.FilterType = Enum.RaycastFilterType.Exclude
    groundParams.FilterDescendantsInstances = {char, spawnFolder, lootFolder}
    local floorHit = Workspace:Raycast(Vector3.new(spawnAt.X, 130, spawnAt.Z), Vector3.new(0, -170, 0), groundParams)
    local safeY = floorHit and (floorHit.Position.Y + 6) or spawnAt.Y
    root.CFrame = CFrame.new(spawnAt.X, safeY, spawnAt.Z)
    player:SetAttribute("FZInLobby", false)
    resetCharacterEquipment(player)
    -- Todos entram sem arma, colete ou injetores: equipamentos precisam ser encontrados.
    active[player] = true
    -- Escudo apenas durante a breve preparacao inicial da rodada.
    local protection = Instance.new("ForceField")
    protection.Name = "FZSpawnProtection"
    protection.Visible = true
    protection.Parent = char
    Debris:AddItem(protection, 5)
    player:SetAttribute("FZAlive", true)
    -- v2.0: entrada no aviao visual; gameplay existente permanece inalterado.
    if not FlightService.Board(player, serial) then
        humanoid.Health = 0
        active[player] = nil
        player:SetAttribute("FZAlive", false)
        return false
    end
    local thisCharacter = char
    humanoid.Died:Connect(function()
        if roundSerial ~= serial or not roundActive or player.Character ~= thisCharacter or not active[player] then return end
        active[player] = nil
        player:SetAttribute("FZAlive", false)
        if dropDeathLoot then
            local deadRoot = thisCharacter:FindFirstChild("HumanoidRootPart")
            if deadRoot then dropDeathLoot(player, deadRoot.Position) end
        end
        setScore(player, "FZDeaths", (player:GetAttribute("FZDeaths") or 0) + 1)
        local credit = damageSource[player]
        damageSource[player] = nil
        if credit and credit.attacker ~= player and os.clock() - credit.time < 8 and credit.attacker.Parent == Players then
            setScore(credit.attacker, "FZKills", (credit.attacker:GetAttribute("FZKills") or 0) + 1)
        end
        publish("BATTLE ROYALE — ELIMINADO", state:GetAttribute("Time") or 0)
        -- Eliminados podem fazer o obby enquanto aguardam a proxima rodada.
        task.delay(CONFIG.SpectateRespawnDelay, function()
            if player.Parent == Players and roundSerial == serial and roundActive
                and not active[player] then
                task.spawn(lobby, player)
            end
        end)
    end)
    return true
end

-- Todas as interacoes de espolio sao validadas no servidor. As caixas nao sao compraveis.
local PICKUP_INFO = {
    weapon = {name="ARMA", color=Color3.fromRGB(62, 157, 224)},
    ammo = {name="MUNICAO", color=Color3.fromRGB(225, 179, 90)},
    vest = {name="COLETE", color=Color3.fromRGB(95, 192, 148)},
    injector = {name="INJETOR DE VIDA", color=Color3.fromRGB(240, 98, 118)},
    frag = {name="GRANADA EXPLOSIVA", color=Color3.fromRGB(180, 95, 72)},
    smoke = {name="GRANADA DE FUMACA", color=Color3.fromRGB(125, 155, 174)},
    collectible = {name="FRAGMENTO RARO", color=Color3.fromRGB(192, 121, 255)},
    death = {name="MOCHILA DE UM JOGADOR", color=Color3.fromRGB(175, 177, 184)},
}
local function pickupPosition(center)
    -- Preferir o solo ou o pavimento que sustenta o item; evitar partes de loot anteriores.
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignores = {dynamicLoot, spawnFolder, lootFolder}
    for _, visitor in ipairs(Players:GetPlayers()) do
        if visitor.Character then table.insert(ignores, visitor.Character) end
    end
    params.FilterDescendantsInstances = ignores
    -- Apenas superficies que sustentam o jogador: ignora placas decorativas
    -- sem colisao e evita posicionar a caixa em cima de efeitos visuais.
    params.RespectCanCollide = true
    local hit = Workspace:Raycast(center + Vector3.new(0, 6, 0), Vector3.new(0, -36, 0), params)
    local support = hit and hit.Normal.Y >= 0.65 and hit.Position or center
    return support + Vector3.new(0, 1.27, 0)
end
-- O jogador que pousou pode pegar equipamento ENQUANTO outros ainda estao no ar.
-- O combate global permanece bloqueado ate encerrar a etapa de pousos.
local function pickupNotice(player, message)
    if player.Parent ~= Players then return end
    player:SetAttribute("FZPickupNotice", message)
    player:SetAttribute("FZPickupSeq", (player:GetAttribute("FZPickupSeq") or 0) + 1)
end
local function canCollect(player, crate)
    if crate.Parent ~= dynamicLoot or not roundActive or not active[player] then
        return false, "ITEM INDISPONIVEL NESTA RODADA"
    end
    if player:GetAttribute("FZAlive") ~= true then return false, "VOCE ESTA ELIMINADO" end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root then return false, "PERSONAGEM INDISPONIVEL" end
    if not combatEnabled and player:GetAttribute("FZFlightPhase") ~= "LANDED" then
        return false, "POUSE ANTES DE PEGAR ITENS"
    end
    if (root.Position - crate.Position).Magnitude > 15 then
        return false, "APROXIME-SE DO ITEM"
    end
    return true
end
local function chooseWeapon(player, id)
    local selected = player:GetAttribute("FZSelectedVIP") or 0
    if Weapons[selected] and Weapons[selected].vip and owned(player, selected) then return selected end
    return id
end
local function giveFoundWeapon(player, number, magazine, reserve)
    local gun = Weapons[number]
    if not gun or (gun.vip and not owned(player, number)) then return false end
    giveWeapon(player, number)
    if magazine ~= nil then player:SetAttribute("FZAmmo", math.clamp(math.floor(magazine), 0, gun.mag)) end
    if reserve ~= nil then player:SetAttribute("FZReserve", math.clamp(math.floor(reserve), 0, MAX_RESERVE)) end
    return true
end
local function makePickup(center, kind, gunId, contents)
    local style = PICKUP_INFO[kind]
    assert(style, "Loot desconhecido: " .. tostring(kind))
    local crate = Instance.new("Part")
    crate.Name = kind == "death" and "MochilaDeEliminado" or ("Loot_" .. style.name)
    crate.Size = kind == "death" and Vector3.new(3.5, 2.2, 3) or Vector3.new(3.2, 2.2, 3.2)
    crate.Position = pickupPosition(center)
    crate.Anchored = true
    crate.CanCollide = false
    crate.CanTouch = false
    crate.CanQuery = true
    crate.Material = Enum.Material.Metal
    crate.Color = style.color
    crate.Parent = dynamicLoot
    local light = Instance.new("PointLight")
    light.Color = style.color
    light.Range = 10
    light.Brightness = .7
    light.Parent = crate
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = kind == "death" and "Recolher espolio" or "Pegar item"
    local pickupGun = kind == "weapon" and Weapons[gunId or 0] or nil
    if pickupGun then
        prompt.ObjectText = pickupGun.name .. " | " .. (pickupGun.weaponClass or "RIFLE")
        crate.Color = pickupGun.color:Lerp(style.color, 0.50)
        crate:SetAttribute("FZLootWeaponId", gunId)
    else
        prompt.ObjectText = style.name
    end
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    -- Um toque rapido em E deve funcionar: HoldDuration > 0 era interpretado
    -- como tecla que precisa permanecer apertada, causando "nao pega".
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 12
    prompt.RequiresLineOfSight = false
    prompt.Parent = crate
    local used = false
    prompt.Triggered:Connect(function(player)
        if used then return end
        local allowed, reason = canCollect(player, crate)
        if not allowed then
            pickupNotice(player, reason)
            return
        end
        used = true  -- trava atomica antes de modificar qualquer inventario
        local received = false
        if kind == "weapon" then
            received = giveFoundWeapon(player, chooseWeapon(player, gunId or 1))
        elseif kind == "ammo" then
            local old = player:GetAttribute("FZReserve") or 0
            if (player:GetAttribute("FZWeapon") or 0) > 0 and old < MAX_RESERVE then
                player:SetAttribute("FZReserve", math.min(MAX_RESERVE, old + 65))
                received = true
            end
        elseif kind == "vest" then
            local old = player:GetAttribute("FZArmor") or 0
            if old < MAX_ARMOR then
                player:SetAttribute("FZArmor", math.min(MAX_ARMOR, old + 65))
                received = true
            end
        elseif kind == "injector" then
            local old = player:GetAttribute("FZInjectors") or 0
            if old < MAX_INJECTORS then
                player:SetAttribute("FZInjectors", old + 1)
                received = true
            end
        elseif kind == "collectible" then
            player:SetAttribute("FZCollectibles", (player:GetAttribute("FZCollectibles") or 0) + 1)
            received = true
        elseif kind == "frag" then
            local held = player:GetAttribute("FZFrags") or 0
            if held < MAX_FRAGS then
                player:SetAttribute("FZFrags", held + 1)
                received = true
            end
        elseif kind == "smoke" then
            local held = player:GetAttribute("FZSmokes") or 0
            if held < MAX_SMOKES then
                player:SetAttribute("FZSmokes", held + 1)
                received = true
            end
        elseif kind == "death" and contents then
            -- Transferencia integral do que couber. Armas VIP continuam exigindo o proprio passe.
            if contents.weapon and contents.weapon > 0 then
                if giveFoundWeapon(player, contents.weapon, contents.ammo, contents.reserve) then
                    contents.weapon = 0
                    received = true
                end
            end
            if contents.armor > 0 then
                local armor = player:GetAttribute("FZArmor") or 0
                local gain = math.min(MAX_ARMOR - armor, contents.armor)
                if gain > 0 then
                    player:SetAttribute("FZArmor", armor + gain)
                    contents.armor -= gain
                    received = true
                end
            end
            if contents.injectors > 0 then
                local ownedNow = player:GetAttribute("FZInjectors") or 0
                local gain = math.min(MAX_INJECTORS - ownedNow, contents.injectors)
                if gain > 0 then
                    player:SetAttribute("FZInjectors", ownedNow + gain)
                    contents.injectors -= gain
                    received = true
                end
            end
            if contents.collectibles > 0 then
                player:SetAttribute("FZCollectibles", (player:GetAttribute("FZCollectibles") or 0) + contents.collectibles)
                contents.collectibles = 0
                received = true
            end
            if (contents.frags or 0) > 0 then
                local held = player:GetAttribute("FZFrags") or 0
                local gain = math.min(MAX_FRAGS - held, contents.frags)
                if gain > 0 then
                    player:SetAttribute("FZFrags", held + gain)
                    contents.frags -= gain
                    received = true
                end
            end
            if (contents.smokes or 0) > 0 then
                local held = player:GetAttribute("FZSmokes") or 0
                local gain = math.min(MAX_SMOKES - held, contents.smokes)
                if gain > 0 then
                    player:SetAttribute("FZSmokes", held + gain)
                    contents.smokes -= gain
                    received = true
                end
            end
            if received then
                pickupNotice(player, "ESPOLIO RECOLHIDO")
            else
                pickupNotice(player, "MOCHILA SEM ESPACO OU ARMA VIP NAO AUTORIZADA")
            end
            if contents.weapon == 0 and contents.armor == 0 and contents.injectors == 0 and contents.collectibles == 0 and (contents.frags or 0) == 0 and (contents.smokes or 0) == 0 then
                crate:Destroy()
            else
                -- O restante permanece disponivel para outros jogadores.
                used = false
            end
            return
        end
        if received then
            pickupNotice(player, kind == "weapon" and "ARMA EQUIPADA" or (style.name .. " COLETADO"))
            crate:Destroy()
        else
            used = false
            if kind == "ammo" and (player:GetAttribute("FZWeapon") or 0) <= 0 then
                pickupNotice(player, "PEGUE UMA ARMA ANTES DA MUNICAO")
            elseif kind == "weapon" then
                pickupNotice(player, "ARMA VIP NAO AUTORIZADA OU INDISPONIVEL")
            else
                pickupNotice(player, "INVENTARIO CHEIO PARA ESTE ITEM")
            end
        end
    end)
    if kind == "death" then Debris:AddItem(crate, 180) end
    return crate
end

dropDeathLoot = function(player, pos)
    local weapon = player:GetAttribute("FZWeapon") or 0
    local contents = {
        weapon=weapon, ammo=player:GetAttribute("FZAmmo") or 0,
        reserve=player:GetAttribute("FZReserve") or 0,
        armor=player:GetAttribute("FZArmor") or 0,
        injectors=player:GetAttribute("FZInjectors") or 0,
        collectibles=player:GetAttribute("FZCollectibles") or 0,
        frags=player:GetAttribute("FZFrags") or 0,
        smokes=player:GetAttribute("FZSmokes") or 0,
    }
    if weapon <= 0 and contents.armor <= 0 and contents.injectors <= 0 and contents.collectibles <= 0 and contents.frags <= 0 and contents.smokes <= 0 then return end
    makePickup(pos, "death", nil, contents)
    -- Espolio saiu do inventario. A proxima rodada sempre comeca vazia.
    reloadToken[player] = nil
    player:SetAttribute("FZReloading", false)
    player:SetAttribute("FZWeapon", 0)
    boltUntil[player] = nil
    player:SetAttribute("FZBoltCycling", false)
    player:SetAttribute("FZAmmo", 0)
    player:SetAttribute("FZReserve", 0)
    player:SetAttribute("FZArmor", 0)
    player:SetAttribute("FZInjectors", 0)
    player:SetAttribute("FZCollectibles", 0)
    player:SetAttribute("FZFrags", 0)
    player:SetAttribute("FZSmokes", 0)
end
-- A rodada sorteia nao so o conteudo como tambem quais marcadores serao usados.
-- Todo o sorteio ocorre no servidor e eh refeito a cada nova partida.
local weaponLootPool = {}
local lootWeightSum = 0
for number, gun in pairs(Weapons) do
    local weight = math.max(0, math.floor(gun.lootWeight or 0))
    if not gun.vip and weight > 0 then
        table.insert(weaponLootPool, {id = number, weight = weight})
        lootWeightSum += weight
    end
end
table.sort(weaponLootPool, function(a, b) return a.id < b.id end)
assert(lootWeightSum > 0, "FZ: arsenal gratuito sem pesos de loot")
local starterWeapons = {1, 2, 10, 11, 12, 14, 16}

local function rollWeaponId()
    local target = rng:NextInteger(1, lootWeightSum)
    for _, item in ipairs(weaponLootPool) do
        target -= item.weight
        if target <= 0 then return item.id end
    end
    return weaponLootPool[#weaponLootPool].id
end

local function randomLootPosition(point, radius)
    -- Em interiores, poucos studs para nao atravessar paredes.
    local pos = point.Position
    local theta = rng:NextNumber(0, math.pi * 2)
    local distance = math.sqrt(rng:NextNumber()) * radius
    local x = math.clamp(pos.X + math.cos(theta) * distance, -1480, 1480)
    local z = math.clamp(pos.Z + math.sin(theta) * distance, -1480, 1480)
    return Vector3.new(x, pos.Y, z)
end

local function rollLootKind(isIndoor)
    local p = rng:NextNumber()
    if isIndoor then
        if p < .44 then return "weapon" end
        if p < .59 then return "ammo" end
        if p < .71 then return "vest" end
        if p < .81 then return "injector" end
        if p < .89 then return "frag" end
        if p < .96 then return "smoke" end
        return "collectible"
    end
    if p < .40 then return "weapon" end
    if p < .57 then return "ammo" end
    if p < .69 then return "vest" end
    if p < .80 then return "injector" end
    if p < .89 then return "frag" end
    if p < .96 then return "smoke" end
    return "collectible"
end

local function resetLoot()
    dynamicLoot:ClearAllChildren()
    grenadeFolder:ClearAllChildren()
    local markers = table.clone(lootPoints)
    for i = #markers, 2, -1 do
        local j = rng:NextInteger(1, i)
        markers[i], markers[j] = markers[j], markers[i]
    end
    -- Aproximadamente 60 a 80 por cento dos 227 pontos sao sorteados a cada rodada.
    local count = math.min(#markers, rng:NextInteger(137, 184))
    local weaponsPlaced, indoorsPlaced = 0, 0
    for i = 1, count do
        local point = markers[i]
        local indoors = string.sub(point.Name, 1, 12) == "InteriorLoot"
        local jitter = indoors and 1.5 or 7.0
        local kind = rollLootKind(indoors)
        local weaponId = nil
        if kind == "weapon" then
            weaponId = rollWeaponId()
            weaponsPlaced += 1
        end
        makePickup(randomLootPosition(point, jitter), kind, weaponId)
        if indoors then indoorsPlaced += 1 end
    end
    -- Recursos de entrada variados; o jogador comeca desarmado, mas encontra
    -- uma arma gratuita perto do proprio ponto de spawn, sem posicao fixa.
    for _, point in ipairs(spawnPoints) do
        local id = starterWeapons[rng:NextInteger(1, #starterWeapons)]
        makePickup(randomLootPosition(point, rng:NextNumber(3.5, 6.5)), "weapon", id)
        weaponsPlaced += 1
    end
    state:SetAttribute("LootWorldCount", count + #spawnPoints)
    state:SetAttribute("LootWeaponCount", weaponsPlaced)
    state:SetAttribute("LootIndoorCount", indoorsPlaced)
    state:SetAttribute("GrenadesPerPlayerMax", MAX_FRAGS)
    state:SetAttribute("SmokesPerPlayerMax", MAX_SMOKES)
end

local function aimValid(v)
    if typeof(v) ~= "Vector3" then return false end
    for _, c in ipairs({v.X, v.Y, v.Z}) do
        if c ~= c or math.abs(c) > 1.1 then return false end
    end
    return v.Magnitude > 0.97 and v.Magnitude < 1.03
end

-- GRANADAS: o cliente envia apenas tipo e direcao; inventario, tempo,
-- fisica e dano sao inteiramente decididos pelo servidor.
local function exposeTarget(blast, humanoidRoot, projectile, targetCharacter)
    local target = humanoidRoot.Position + Vector3.new(0, 1.4, 0)
    local vector = target - blast
    if vector.Magnitude < 0.5 then return true end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {grenadeFolder, dynamicLoot}
    params.IgnoreWater = false
    local first = Workspace:Raycast(blast, vector, params)
    return first == nil or first.Instance:IsDescendantOf(targetCharacter)
end
local function detonateFrag(projectile, attacker, serial)
    if not projectile or not projectile.Parent then return end
    local center = projectile.Position
    projectile:Destroy()
    if serial ~= roundSerial or not roundActive or not combatEnabled then return end
    grenadeFXRemote:FireAllClients("frag", center, FRAG_RADIUS)
    -- Inclui o lancador: dano proprio impede granadas sem risco.
    for victim in pairs(active) do
        local char = victim.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if root and hum and hum.Health > 0 and not char:FindFirstChildOfClass("ForceField") then
            local distance = (root.Position - center).Magnitude
            if distance <= FRAG_RADIUS and exposeTarget(center, root, projectile, char) then
                local raw = math.max(0, 98 * (1 - distance / FRAG_RADIUS) ^ 0.75)
                if raw > 0 then
                    local armor = math.clamp(victim:GetAttribute("FZArmor") or 0, 0, MAX_ARMOR)
                    local absorbed = math.min(armor, raw * 0.38)
                    victim:SetAttribute("FZArmor", math.max(0, armor - absorbed))
                    if attacker ~= victim and attacker.Parent == Players then
                        damageSource[victim] = {attacker=attacker, time=os.clock()}
                    else
                        damageSource[victim] = nil
                    end
                    hum:TakeDamage(math.max(1, raw - absorbed))
                end
            end
        end
    end
end
local function releaseSmoke(projectile, serial)
    if not projectile or not projectile.Parent then return end
    local center = projectile.Position
    projectile:Destroy()
    if serial ~= roundSerial or not roundActive then return end
    local core = Instance.new("Part")
    core.Name = "FZSmokeCloud"
    core.Size = Vector3.new(0.4, 0.4, 0.4)
    core.Anchored = true
    core.CanCollide = false
    core.CanTouch = false
    core.CanQuery = false
    core.Transparency = 1
    core.Position = center + Vector3.new(0, 2, 0)
    core.Parent = grenadeFolder
    for i = 1, 2 do
        local emission = Instance.new("ParticleEmitter")
        emission.Name = "Fumaca"
        emission.Texture = "rbxasset://textures/particles/smoke_main.dds"
        emission.Rate = 19
        emission.Lifetime = NumberRange.new(2.8, 4.2)
        emission.Speed = NumberRange.new(3, 6)
        emission.SpreadAngle = Vector2.new(175, 175)
        emission.Drag = 2.2
        emission.RotSpeed = NumberRange.new(-26, 26)
        emission.Size = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 3),
            NumberSequenceKeypoint.new(0.55, 10),
            NumberSequenceKeypoint.new(1, 14),
        })
        emission.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.45),
            NumberSequenceKeypoint.new(.45, .25),
            NumberSequenceKeypoint.new(1, 1),
        })
        emission.Color = ColorSequence.new(Color3.fromRGB(137, 146, 148), Color3.fromRGB(91, 101, 107))
        emission.Parent = core
    end
    grenadeFXRemote:FireAllClients("smoke", center, 0)
    task.delay(11, function()
        if core.Parent then
            for _, child in ipairs(core:GetChildren()) do
                if child:IsA("ParticleEmitter") then child.Enabled = false end
            end
        end
    end)
    Debris:AddItem(core, 15)
end
throwRemote.OnServerEvent:Connect(function(player, kind, direction)
    if kind ~= "frag" and kind ~= "smoke" then return end
    if not roundActive or not combatEnabled or not active[player] or not aimValid(direction) then return end
    local now = os.clock()
    if now - (lastGrenadeThrow[player] or -100) < 1.3 then return end
    local attr = kind == "frag" and "FZFrags" or "FZSmokes"
    local count = player:GetAttribute(attr) or 0
    if type(count) ~= "number" or count < 1 then return end
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local head = char and char:FindFirstChild("Head")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not head or not hum or hum.Health <= 0 then return end
    if root.CFrame.LookVector:Dot(direction.Unit) < -0.75 then return end
    local start = head.Position + direction.Unit * 2.1 + Vector3.new(0, 0.55, 0)
    -- Nao permite criar uma granada dentro de uma parede ou objeto.
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = {char, grenadeFolder}
    if Workspace:Raycast(head.Position, start - head.Position, rayParams) then return end
    lastGrenadeThrow[player] = now
    player:SetAttribute(attr, count - 1)
    local projectile = Instance.new("Part")
    projectile.Name = kind == "frag" and "GranadaExplosiva" or "GranadaDeFumaca"
    projectile.Shape = Enum.PartType.Ball
    projectile.Size = Vector3.new(0.95, 0.95, 0.95)
    projectile.Material = Enum.Material.Metal
    projectile.Color = kind == "frag" and Color3.fromRGB(78, 89, 69) or Color3.fromRGB(150, 164, 165)
    projectile.CanCollide = true
    projectile.CanTouch = false
    projectile.Position = start
    projectile.CustomPhysicalProperties = PhysicalProperties.new(1.0, 0.55, 0.2)
    projectile.Parent = grenadeFolder
    projectile:SetNetworkOwner(nil)
    projectile.AssemblyLinearVelocity = direction.Unit * 82 + Vector3.new(0, 27, 0) + root.AssemblyLinearVelocity * 0.45
    projectile.AssemblyAngularVelocity = Vector3.new(2, 3, 5)
    local serial = roundSerial
    local fuse = kind == "frag" and 3.1 or 2.1
    task.delay(fuse, function()
        if kind == "frag" then
            detonateFrag(projectile, player, serial)
        else
            releaseSmoke(projectile, serial)
        end
    end)
    Debris:AddItem(projectile, 7)
end)

local function ballisticRaycast(origin, unit, range, velocity, character)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = {character}
    rayParams.IgnoreWater = false
    local prev = origin
    local dist = 0
    local result = nil
    while dist < range do
        dist = math.min(range, dist + 48)
        local time = dist / velocity
        -- Trajetoria aproximada pela gravidade real do Workspace (studs/s²).
        local nextPoint = origin + unit * dist + Vector3.new(0, -0.5 * Workspace.Gravity * time * time, 0)
        result = Workspace:Raycast(prev, nextPoint - prev, rayParams)
        if result then return result, result.Position, dist end
        prev = nextPoint
    end
    return nil, prev, range
end
-- A unica rotina de recarga atende R, botao mobile, pente vazio e gatilho pressionado.
-- Nao confiamos em quantidades ou tempos enviados pelo cliente.
local function startReload(player, weaponId)
    if not combatEnabled or not active[player] or reloadToken[player] then return false end
    local currentId = player:GetAttribute("FZWeapon") or 0
    if currentId ~= weaponId then return false end
    local gun = Weapons[currentId]
    if not gun then return false end
    local ammo = player:GetAttribute("FZAmmo") or 0
    local reserve = player:GetAttribute("FZReserve") or 0
    if ammo >= gun.mag or reserve <= 0 then return false end
    local char = player.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end
    local token = {}
    reloadToken[player] = token
    player:SetAttribute("FZReloading", true)
    local serial = roundSerial
    task.delay(gun.reload or 1.8, function()
        if reloadToken[player] ~= token then return end
        reloadToken[player] = nil
        player:SetAttribute("FZReloading", false)
        if roundSerial ~= serial or not active[player] or not combatEnabled then return end
        if player.Character ~= char or humanoid.Health <= 0 then return end
        if (player:GetAttribute("FZWeapon") or 0) ~= currentId then return end
        local current = player:GetAttribute("FZAmmo") or 0
        local spare = player:GetAttribute("FZReserve") or 0
        local refill = math.max(0, math.min(gun.mag - current, spare))
        if refill == 0 then return end
        player:SetAttribute("FZAmmo", current + refill)
        player:SetAttribute("FZReserve", spare - refill)
    end)
    return true
end
reloadRemote.OnServerEvent:Connect(function(player)
    local weaponId = player:GetAttribute("FZWeapon") or 0
    startReload(player, weaponId)
end)

shootRemote.OnServerEvent:Connect(function(player, direction, aiming)
    if not roundActive or not combatEnabled or not active[player] or not aimValid(direction) then return end
    local weaponId = player:GetAttribute("FZWeapon") or 0
    local gun = Weapons[weaponId]
    if not gun or reloadToken[player] then return end
    local char = player.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    local head = char and char:FindFirstChild("Head")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local tool = char and char:FindFirstChild("FZ Weapon")
    if not humanoid or humanoid.Health <= 0 or not head or not root or not tool or not tool:IsA("Tool") then return end
    if root.CFrame.LookVector:Dot(direction) < -0.80 then return end
    if tool:GetAttribute("FZWeaponIndex") ~= weaponId then return end
    local now = os.clock()
    if now - (lastShot[player] or -100) < gun.delay * 0.97 then return end
    if gun.boltAction and now < (boltUntil[player] or 0) then return end
    local ammo = player:GetAttribute("FZAmmo") or 0
    if ammo <= 0 then
        startReload(player, weaponId)
        return
    end
    -- Disparos sucessivos abrem o agrupamento; pausas recuperam a precisao.
    local prior = lastShot[player] or -100
    local recovery = math.max(0, (now - prior) * 0.85)
    local bloom = math.clamp((shotBloom[player] or 0) - recovery, 0, 1.65)
    shotBloom[player] = math.min(1.65, bloom + (gun.bloomPerShot or 0.13))
    lastShot[player] = now
    player:SetAttribute("FZAmmo", ammo - 1)
    if gun.boltAction then
        local finishAt = now + (gun.boltCycle or 1.2)
        boltUntil[player] = finishAt
        player:SetAttribute("FZBoltCycling", true)
        local motor = tool:FindFirstChild("FZBoltMotor", true)
        if motor and motor:IsA("Motor6D") then
            local closedC0 = motor.C0
            task.spawn(function()
                task.wait(0.12)
                if not motor.Parent then return end
                local back = TweenService:Create(motor, TweenInfo.new(.20), {
                    C0=closedC0 * CFrame.new(0, 0, 0.44),
                })
                back:Play(); back.Completed:Wait()
                task.wait(.10)
                if motor.Parent then
                    TweenService:Create(motor, TweenInfo.new(.22), {C0=closedC0}):Play()
                end
            end)
        end
        task.delay(gun.boltCycle or 1.2, function()
            if boltUntil[player] ~= finishAt then return end
            boltUntil[player] = nil
            if player.Parent == Players then player:SetAttribute("FZBoltCycling", false) end
        end)
    end
    if ammo == 1 and (player:GetAttribute("FZReserve") or 0) > 0 then
        -- Ultimo disparo esvaziou o carregador: agendar recarga imediatamente.
        startReload(player, weaponId)
    end
    local spawnProtection = char:FindFirstChild("FZSpawnProtection")
    if spawnProtection then spawnProtection:Destroy() end
    local look = direction.Unit
    local right = look:Cross(Vector3.new(0, 1, 0))
    if right.Magnitude < 0.001 then right = Vector3.new(1, 0, 0) end
    right = right.Unit
    local up = right:Cross(look).Unit
    -- Cone de dispersao circular: arma, rajada, sprint, movimento e salto.
    local velocity = root.AssemblyLinearVelocity
    local horizontalSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
    local airborne = humanoid.FloorMaterial == Enum.Material.Air
    local runningAndMoving = player:GetAttribute("FZSprinting") == true and horizontalSpeed > 4
    local spread = math.rad(gun.spread or 1) * (1 + bloom)
    -- Sprint nunca bloqueia tiros, mas amplifica o cone e impede bonus de ADS.
    if aiming == true and not runningAndMoving then
        spread *= gun.adsSpreadFactor or 0.55
    end
    if horizontalSpeed > 7 then spread *= 1.28 end
    if runningAndMoving then spread *= gun.sprintSpreadFactor or 2.2 end
    if airborne then spread *= (gun.sniper and 4.2 or 2.5) end
    if gun.sniper and aiming ~= true then spread *= 3 end
    local theta = rng:NextNumber(0, math.pi * 2)
    local coneRadius = math.sqrt(rng:NextNumber()) * math.tan(spread)
    local shotDirection = (look + right * (math.cos(theta) * coneRadius) + up * (math.sin(theta) * coneRadius)).Unit
    local origin = head.Position
    -- Disparo/estouro replica imediatamente. Impacto da sniper chega apos o tempo de voo.
    for _, viewer in ipairs(Players:GetPlayers()) do
        local viewerRoot = viewer.Character and viewer.Character:FindFirstChild("HumanoidRootPart")
        if viewer == player or (viewerRoot and (viewerRoot.Position - origin).Magnitude < 650) then
            muzzleRemote:FireClient(viewer, origin, gun.sniper == true, weaponId)
        end
    end
    local serial = roundSerial
    local function applyImpact(result, traveled)
        if not result or roundSerial ~= serial or not roundActive or not combatEnabled then return end
        WindowService.BreakOnHit(result.Instance, result.Position)
        local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
        local victim = hitModel and Players:GetPlayerFromCharacter(hitModel)
        local targetHumanoid = hitModel and hitModel:FindFirstChildOfClass("Humanoid")
        if victim and victim ~= player and active[victim] and targetHumanoid and targetHumanoid.Health > 0
            and not hitModel:FindFirstChildOfClass("ForceField") then
            local fraction = math.max(0.62, 1 - (traveled / gun.range) * 0.38)
            local headshot = result.Instance.Name == "Head"
            local damage = gun.damage * fraction * (headshot and 1.5 or 1)
            local armor = math.clamp(victim:GetAttribute("FZArmor") or 0, 0, MAX_ARMOR)
            local absorbed = math.min(armor, damage * (headshot and .22 or .52))
            if absorbed > 0 then victim:SetAttribute("FZArmor", math.max(0, armor - absorbed)) end
            local healthDamage = math.max(1, damage - absorbed)
            damageSource[victim] = {attacker=player, time=os.clock()}
            targetHumanoid:TakeDamage(healthDamage)
            hitMarkerRemote:FireClient(player, headshot, math.floor(healthDamage + .5))
        end
    end
    local function sendVisuals(result, endpoint)
        local material = result and result.Material.Name or "Air"
        local surfaceNormal = nil
        if result and result.Instance and result.Instance:IsA("BasePart") then
            local model = result.Instance:FindFirstAncestorOfClass("Model")
            if not (model and Players:GetPlayerFromCharacter(model)) then
                surfaceNormal = result.Normal
            end
        end
        for _, viewer in ipairs(Players:GetPlayers()) do
            if viewer == player then
                traceRemote:FireClient(viewer, origin, endpoint, gun.color, material, gun.sniper == true, surfaceNormal)
            else
                local otherRoot = viewer.Character and viewer.Character:FindFirstChild("HumanoidRootPart")
                if otherRoot and math.min((otherRoot.Position-origin).Magnitude, (otherRoot.Position-endpoint).Magnitude) < 650 then
                    traceRemote:FireClient(viewer, origin, endpoint, gun.color, material, gun.sniper == true, surfaceNormal)
                end
            end
        end
    end
    if gun.sniper then
        -- Simulacao temporal de projetil, em passos de 25 ms. Alvos moveis precisam de antecipacao.
        task.spawn(function()
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {char}
            params.IgnoreWater = false
            local speed = gun.velocity
            local endTime = gun.range / speed
            local elapsed = 0
            local prev = origin
            local result, endpoint = nil, origin
            while elapsed < endTime and roundSerial == serial do
                local dt = math.min(.025, endTime-elapsed)
                elapsed += dt
                local displacement = shotDirection * (speed * elapsed) + Vector3.new(0,-0.5*Workspace.Gravity*elapsed*elapsed,0)
                local nextPoint = origin + displacement
                result = Workspace:Raycast(prev, nextPoint-prev, params)
                if result then
                    endpoint = result.Position
                    applyImpact(result, speed*elapsed)
                    break
                end
                endpoint = nextPoint
                prev = nextPoint
                task.wait(dt)
            end
            if roundSerial == serial then sendVisuals(result, endpoint) end
        end)
    else
        local result, endpoint, traveled = ballisticRaycast(origin, shotDirection, gun.range, gun.velocity or 850, char)
        applyImpact(result, traveled)
        sendVisuals(result, endpoint)
    end
end)
-- Sprint autorizado pelo servidor. O jogador PODE atirar sem interromper a corrida.
-- A penalidade de precisao e aplicada dentro de Shoot no servidor.
sprintRemote.OnServerEvent:Connect(function(player, requested)
    if typeof(requested) ~= "boolean" or player.Parent ~= Players then return end
    local now = os.clock()
    if now - (lastSprintRequest[player] or -100) < 0.10 then return end
    lastSprintRequest[player] = now
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    if not active[player] and player:GetAttribute("FZInLobby") ~= true then return end
    hum.WalkSpeed = requested and SPRINT_SPEED or WALK_SPEED
    player:SetAttribute("FZSprinting", requested)
end)

-- Injetor: acao autoritativa, com animacao temporal simples de 2 segundos.
healRemote.OnServerEvent:Connect(function(player)
    if not roundActive or not combatEnabled or not active[player] or injectorBusy[player] then return end
    if (player:GetAttribute("FZInjectors") or 0) <= 0 then return end
    local now = os.clock()
    if now < (injectorNext[player] or 0) then return end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 or hum.Health >= hum.MaxHealth then return end
    injectorBusy[player] = char
    player:SetAttribute("FZUsingInjector", true)
    local serial = roundSerial
    task.delay(2.0, function()
        if injectorBusy[player] ~= char then return end
        injectorBusy[player] = nil
        player:SetAttribute("FZUsingInjector", false)
        if roundSerial ~= serial or not active[player] or player.Character ~= char or not combatEnabled then return end
        if hum.Health <= 0 or hum.Health >= hum.MaxHealth then return end
        local count = player:GetAttribute("FZInjectors") or 0
        if count < 1 then return end
        player:SetAttribute("FZInjectors", count - 1)
        hum.Health = math.min(hum.MaxHealth, hum.Health + 55)
        injectorNext[player] = os.clock() + 7
    end)
end)

-- O Q agora monta uma cobertura no solo, sem pontes suspensas perigosas.
bridgeRemote.OnServerEvent:Connect(function(player)
    if not combatEnabled or not active[player] then return end
    local charges = player:GetAttribute("FZBridges") or 0
    if charges <= 0 or os.clock() - (lastCover[player] or -100) < 3 then return end
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then return end
    local front = root.Position + root.CFrame.LookVector * 9
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {char}
    local floor = Workspace:Raycast(front + Vector3.new(0, 7, 0), Vector3.new(0, -19, 0), params)
    if not floor or floor.Normal.Y < 0.8 then return end
    local wall = Instance.new("Part")
    wall.Name = "CoberturaTatica"
    wall.Size = Vector3.new(12, 7, 1.8)
    wall.CFrame = CFrame.lookAt(floor.Position + Vector3.new(0, 3.6, 0), floor.Position + Vector3.new(0, 3.6, 0) + root.CFrame.LookVector)
    wall.Anchored = true
    wall.CanCollide = true
    wall.Material = Enum.Material.DiamondPlate
    wall.Color = Color3.fromRGB(54, 89, 117)
    wall.Parent = Workspace
    player:SetAttribute("FZBridges", charges - 1)
    lastCover[player] = os.clock()
    Debris:AddItem(wall, 24)
end)

-- Obby do lobby: checkpoints e chegada validados no servidor.
local obbyFolder = lobbyPlatform and lobbyPlatform:FindFirstChild("Percurso_Obby")
if obbyFolder then
    for _, marker in ipairs(obbyFolder:GetChildren()) do
        local checkpoint = tonumber(marker.Name:match("^Checkpoint_(%d+)$"))
        if marker:IsA("BasePart") and (checkpoint or marker.Name == "ObbyChegada") then
            local touchCooldown = {}
            marker.Touched:Connect(function(hit)
                local character = hit:FindFirstAncestorOfClass("Model")
                local player = character and Players:GetPlayerFromCharacter(character)
                if not player or player:GetAttribute("FZInLobby") ~= true then return end
                local root = character and character:FindFirstChild("HumanoidRootPart")
                if not root or (root.Position - marker.Position).Magnitude > 15 then return end
                local stamp = os.clock()
                if stamp - (touchCooldown[player] or -100) < 2 then return end
                touchCooldown[player] = stamp
                if checkpoint then
                    player:SetAttribute("FZObbyCheckpoint", math.max(checkpoint, player:GetAttribute("FZObbyCheckpoint") or 0))
                else
                    player:SetAttribute("FZObbyWins", (player:GetAttribute("FZObbyWins") or 0) + 1)
                    player:SetAttribute("FZObbyCheckpoint", 0)
                    root.CFrame = CFrame.new(CONFIG.LobbyPoint + Vector3.new(0, 9, 0))
                end
            end)
        end
    end
end
-- Obstaculos do Obby: toques devolvem ao checkpoint salvo, sem eliminacao.
if obbyFolder then
    local cooldown = {}
    for _, danger in ipairs(obbyFolder:GetChildren()) do
        if danger:IsA("BasePart") and danger.Name:match("^PerigoObby_") then
            danger.Touched:Connect(function(hit)
                local character = hit:FindFirstAncestorOfClass("Model")
                local player = character and Players:GetPlayerFromCharacter(character)
                if not player or player:GetAttribute("FZInLobby") ~= true or active[player] then return end
                local root = character and character:FindFirstChild("HumanoidRootPart")
                if not root or (root.Position - danger.Position).Magnitude > 16 then return end
                if os.clock() - (cooldown[player] or -100) < 1.4 then return end
                cooldown[player] = os.clock()
                local checkpoint = player:GetAttribute("FZObbyCheckpoint") or 0
                local marker = obbyFolder:FindFirstChild(string.format("Checkpoint_%02d", checkpoint))
                local destination = (marker and marker.Position or CONFIG.LobbyPoint) + Vector3.new(0, 8, 0)
                root.AssemblyLinearVelocity = Vector3.zero
                root.CFrame = CFrame.new(destination)
            end)
        end
    end
end
local function setupPlayer(player)
    local leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"
    leaderstats.Parent = player
    for _, name in ipairs({"KOs", "Mortes"}) do
        local stat = Instance.new("IntValue")
        stat.Name = name
        stat.Value = 0
        stat.Parent = leaderstats
    end
    setScore(player, "FZKills", 0)
    setScore(player, "FZDeaths", 0)
    player:SetAttribute("FZWins", 0)
    player:SetAttribute("FZObbyWins", 0)
    player:SetAttribute("FZObbyCheckpoint", 0)
    player:SetAttribute("FZInLobby", true)
    resetCharacterEquipment(player)
    loadPasses(player)
    task.spawn(lobby, player)
end
Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(function(player)
    active[player] = nil
    participants[player] = nil
    damageSource[player] = nil
    ownership[player] = nil
    lastShot[player] = nil
    shotBloom[player] = nil
    lastCover[player] = nil
    reloadToken[player] = nil
    boltUntil[player] = nil
    lastSprintRequest[player] = nil
    injectorBusy[player] = nil
    injectorNext[player] = nil
    shopLast[player] = nil
    loading[player] = nil
    lastGrenadeThrow[player] = nil
    spawnSerial[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
    setupPlayer(player)
end

-- Battle Royale: 8 fases com pausa e fechamento GRADUAL.
-- Em producao: 39min25s no ciclo completo (antes 25min55s).
-- Apenas hold/duration foram alterados; raio e dano permanecem identicos.
local phases = {
    {hold=150, duration=185, radius=2150, damage=0},
    {hold=140, duration=215, radius=1620, damage=2},
    {hold=130, duration=240, radius=1150, damage=3},
    {hold=120, duration=220, radius=780, damage=5},
    {hold=105, duration=195, radius=470, damage=7},
    {hold=90, duration=180, radius=265, damage=9},
    {hold=65, duration=155, radius=135, damage=12},
    {hold=45, duration=130, radius=35, damage=16},
}
-- Seleciona novo destino a cada partida/fase, dentro do circulo seguro antigo.
-- Pontos de loot e spawn sao pontos jogaveis verificados na construcao do mapa.
local function nextSafeCenter(previousCenter, previousRadius, desiredRadius)
    if desiredRadius >= previousRadius then return previousCenter end
    local allowed = math.max(0, previousRadius - desiredRadius - 10)
    local shiftLimit = math.min(allowed * 0.79, 550)
    if shiftLimit < 10 then return previousCenter end
    local markers = (rng:NextNumber() < 0.60) and lootPoints or spawnPoints
    for _ = 1, 55 do
        local point = markers[rng:NextInteger(1, #markers)]
        local at = Vector3.new(point.Position.X, 0, point.Position.Z)
        local offset = at - previousCenter
        if offset.Magnitude >= shiftLimit * 0.25 and offset.Magnitude <= shiftLimit
            and math.abs(at.X) <= 1360 and math.abs(at.Z) <= 1360 then
            return at
        end
    end
    -- Se nenhum marco couber, uma posicao valida dentro da zona anterior.
    for _ = 1, 20 do
        local angle = rng:NextNumber(0, math.pi * 2)
        local dist = shiftLimit * math.sqrt(rng:NextNumber(0.04, 1))
        local at = previousCenter + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
        if math.abs(at.X) <= 1360 and math.abs(at.Z) <= 1360 then return at end
    end
    return previousCenter
end
local totalRoundTime = 0
for _, step in ipairs(phases) do
    if RunService:IsStudio() then
        -- Teste acelerado so no Studio; producao respeita o tempo completo.
        step.hold = math.max(8, math.floor(step.hold * 0.18))
        step.duration = math.max(13, math.floor(step.duration * 0.18))
    end
    totalRoundTime += step.hold + step.duration
end
local function winnerMessage(winner)
    if winner then
        winner:SetAttribute("FZWins", (winner:GetAttribute("FZWins") or 0) + 1)
        state:SetAttribute("WinnerId", winner.UserId)
        state:SetAttribute("WinnerName", winner.DisplayName)
        publish("BOOYAH! " .. winner.DisplayName .. " VENCEU", 15)
    else
        state:SetAttribute("WinnerId", 0)
        state:SetAttribute("WinnerName", "")
        publish("FIM DE RODADA — SEM VENCEDOR", 10)
    end
end
local function startRound()
    roundSerial += 1
    DoorService.ResetAll()
    WindowService.RestoreAll()
    local serial = roundSerial
    roundActive = true
    combatEnabled = false
    FlightService.Prepare(serial)
    phase = 0
    zoneCenter = Vector3.zero
    zoneRadius = 2150
    zoneDamage = 0
    nextZoneCenter = zoneCenter
    nextZoneRadius = zoneRadius
    nextZoneVisible = false
    table.clear(active)
    table.clear(participants)
    table.clear(damageSource)
    state:SetAttribute("WinnerId", 0)
    state:SetAttribute("WinnerName", "")
    resetLoot()
    local queue = Players:GetPlayers()
    for i = #queue, 2, -1 do
        local j = rng:NextInteger(1, i)
        queue[i], queue[j] = queue[j], queue[i]
    end
    local slots = table.clone(spawnPoints)
    for i = #slots, 2, -1 do
        local j = rng:NextInteger(1, i)
        slots[i], slots[j] = slots[j], slots[i]
    end
    local pending = math.min(#queue, CONFIG.MaxPlayersPerRound)
    roundStartingCount = pending
    if pending < CONFIG.MinPlayers then
        FlightService.Reset()
        roundActive = false
        return
    end
    for i = 1, pending do
        local player = queue[i]
        participants[player] = true
        setScore(player,"FZKills",0)
        setScore(player,"FZDeaths",0)
        task.spawn(function()
            local marker = slots[((i - 1) % #slots) + 1]
            local position = marker.Position + Vector3.new(0, 8, 0)
            local success = spawnIntoArena(player, serial, position)
            if not success then participants[player] = nil end
            pending -= 1
        end)
    end
    publish("PREPARANDO BATTLE ROYALE — ATE 48", 30)
    local deadline = os.clock() + 30
    while pending > 0 and os.clock() < deadline do task.wait(.2) end
    for player in pairs(participants) do
        if not active[player] then
            participants[player] = nil
            nextSerial(player)
            task.spawn(lobby, player)
        end
    end
    if livingCount() < CONFIG.MinPlayers then
        FlightService.Reset()
        roundActive = false
        publish("JOGADORES INSUFICIENTES", 5)
        task.wait(5)
        return
    end
    -- v2.0: transporte real em aeronave movel, salto livre e pouso seguro.
    publish("AVIAO EM MOVIMENTO — ESCOLHA O PONTO DE SALTO", 0)
    FlightService.Fly(serial, function()
        return roundActive and roundSerial == serial and #Players:GetPlayers() > 0
    end)
    publish("POUSE COM O PARAQUEDAS — QUEDA LIVRE FATAL", 0)
    FlightService.WaitLandings(serial, function()
        return roundActive and roundSerial == serial and #Players:GetPlayers() > 0
    end)
    if livingCount() == 0 then
        FlightService.Reset()
        combatEnabled = false
        roundActive = false
        table.clear(active)
        table.clear(participants)
        publish("TODOS ELIMINADOS NA QUEDA — NOVA RODADA", 5)
        task.wait(5)
        return
    end
    for sec = 7, 1, -1 do
        publish("A ZONA VAI FECHAR — PREPARE-SE", sec)
        task.wait(1)
    end
    combatEnabled = true
    local elapsed = 0
    local matchWinner = nil
    for stepIndex, step in ipairs(phases) do
        phase = stepIndex
        local prevRadius = zoneRadius
        local prevCenter = zoneCenter
        local endCenter = nextSafeCenter(prevCenter, prevRadius, step.radius)
        local radiusFrom = prevRadius
        -- O proximo fechamento aparece no minimapa ANTES do inicio da contracao.
        nextZoneCenter = endCenter
        nextZoneRadius = step.radius
        nextZoneVisible = step.radius < prevRadius
        publish("PROXIMA ZONA REVELADA", math.max(0, totalRoundTime - elapsed))
        for tick = 1, step.hold + step.duration do
            if roundSerial ~= serial or #Players:GetPlayers() == 0 then break end
            local alpha = math.clamp((tick - step.hold) / step.duration, 0, 1)
            zoneRadius = radiusFrom + (step.radius - radiusFrom) * alpha
            zoneCenter = prevCenter:Lerp(endCenter, alpha)
            if alpha >= 1 then nextZoneVisible = false end
            zoneDamage = step.damage
            local aliveCount = 0
            local survivor = nil
            for player in pairs(active) do
                local char = player.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                if root and humanoid and humanoid.Health > 0 then
                    local dx = root.Position.X - zoneCenter.X
                    local dz = root.Position.Z - zoneCenter.Z
                    if root.Position.Y < CONFIG.GroundFallY then
                        humanoid.Health = 0
                    elseif dx*dx + dz*dz > zoneRadius*zoneRadius then
                        humanoid:TakeDamage(zoneDamage)
                    end
                    if humanoid.Health > 0 then
                        aliveCount += 1
                        survivor = player
                    end
                end
            end
            elapsed += 1
            local stepStatus = tick <= step.hold and "ZONA EM ESPERA" or "ZONA FECHANDO DEVAGAR"
            publish(stepStatus .. " " .. stepIndex .. "/" .. #phases, math.max(0, totalRoundTime - elapsed))
            if aliveCount <= 1 and roundStartingCount >= 2 then
                matchWinner = survivor
                break
            end
            task.wait(1)
        end
        if roundSerial ~= serial or #Players:GetPlayers() == 0 then break end
        if livingCount() <= 1 and roundStartingCount >= 2 then break end
    end
    combatEnabled = false
    if not matchWinner and livingCount() == 1 then
        for player in pairs(active) do
            if player.Parent == Players then matchWinner = player break end
        end
    end
    -- Sessao de um jogador no Studio serve para inspecionar mapa/obby, nao concede trofeu.
    if roundStartingCount < 2 then matchWinner = nil end
    winnerMessage(matchWinner)
    task.wait(15)
    FlightService.Reset()
    roundActive = false
    table.clear(active)
    table.clear(participants)
    dynamicLoot:ClearAllChildren()
    for _, player in ipairs(Players:GetPlayers()) do
        resetCharacterEquipment(player)
        player:SetAttribute("FZObbyCheckpoint", 0)
        task.spawn(lobby, player)
    end
end
task.spawn(function()
    while true do
        for _, player in ipairs(Players:GetPlayers()) do
            if player:GetAttribute("FZInLobby") == true and not active[player] then
                local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                if root and root.Position.Y < 165 then
                    local checkpoint = player:GetAttribute("FZObbyCheckpoint") or 0
                    local obby = lobbyPlatform and lobbyPlatform:FindFirstChild("Percurso_Obby")
                    local marker = obby and obby:FindFirstChild(string.format("Checkpoint_%02d", checkpoint))
                    root.CFrame = CFrame.new((marker and marker.Position or CONFIG.LobbyPoint) + Vector3.new(0, 10, 0))
                end
            end
        end
        task.wait(.8)
    end
end)
while true do
    while #Players:GetPlayers() < CONFIG.MinPlayers do
        phase = 0
        zoneCenter = Vector3.zero
        zoneRadius = 2150
        zoneDamage = 0
        nextZoneCenter = zoneCenter
        nextZoneRadius = zoneRadius
        nextZoneVisible = false
        publish("AGUARDANDO JOGADORES — OBBY LIBERADO", 0)
        task.wait(2)
    end
    for seconds = CONFIG.WaitSeconds, 1, -1 do
        publish(string.format("OBBY / FILA %d DE 48", math.min(#Players:GetPlayers(),48)), seconds)
        task.wait(1)
    end
    if #Players:GetPlayers() >= CONFIG.MinPlayers then startRound() end
    task.wait(1)
end
