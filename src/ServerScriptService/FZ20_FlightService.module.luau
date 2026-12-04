-- FRAGMENT ZERO v2.0: aviao movel, salto manual, paraquedas e queda fatal.
-- Modulo isolado: nao altera os calculos de dano das armas, loot ou granadas.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("FZ20_FlightConfig"))

-- O modulo e carregado ANTES do script central criar seus RemoteEvents.
-- Criar o container aqui evita deadlock na inicializacao.
local remotes = ReplicatedStorage:FindFirstChild("FZRemotes")
if not remotes then
    remotes = Instance.new("Folder")
    remotes.Name = "FZRemotes"
    remotes.Parent = ReplicatedStorage
end
local flightRemote = remotes:FindFirstChild("FZ20_FlightAction")
if not flightRemote then
    flightRemote = Instance.new("RemoteEvent")
    flightRemote.Name = "FZ20_FlightAction"
    flightRemote.Parent = remotes
end
local impactRemote = remotes:FindFirstChild("FZ20_ImpactFX")
if not impactRemote then
    impactRemote = Instance.new("RemoteEvent")
    impactRemote.Name = "FZ20_ImpactFX"
    impactRemote.Parent = remotes
end

local Flight = {}
local current = nil
local random = Random.new()
local flightTickAccumulator = 0

local function mkpart(parent, name, size, offset, color, material, shape)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = offset
    p.Material = material or Enum.Material.Metal
    p.Color = color
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.CastShadow = true
    if shape then p.Shape = shape end
    p.Parent = parent
    return p
end

local function makePlane()
    local plane = Instance.new("Model")
    plane.Name = "FZ20_AviaoEmMovimento"
    local hull = Color3.fromRGB(77, 95, 112)
    local steel = Color3.fromRGB(33, 53, 69)
    local accent = Color3.fromRGB(30, 187, 213)
    -- Pivo invisivel nao girado: mantem asas, cauda e cabine na orientacao correta
    -- durante todo o voo, mesmo com a fuselagem cilindrica rotacionada.
    local pivot = mkpart(plane, "PivoAeronave", Vector3.new(0.2, 0.2, 0.2), CFrame.identity, hull)
    pivot.Transparency = 1
    pivot.CastShadow = false
    plane.PrimaryPart = pivot
    mkpart(plane, "Fuselagem", Vector3.new(11.7, 61, 11.7), CFrame.Angles(math.pi / 2, 0, 0), hull, Enum.Material.Metal, Enum.PartType.Cylinder)
    mkpart(plane, "Nariz", Vector3.new(11, 11, 11), CFrame.new(0, 0, -30), hull, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
    mkpart(plane, "Cabine", Vector3.new(9, 4.4, 12), CFrame.new(0, 4.2, -24), steel, Enum.Material.Glass)
    mkpart(plane, "AsaEsquerda", Vector3.new(39, 1.7, 11), CFrame.new(-24, 0, -5) * CFrame.Angles(0, math.rad(-8), 0), hull)
    mkpart(plane, "AsaDireita", Vector3.new(39, 1.7, 11), CFrame.new(24, 0, -5) * CFrame.Angles(0, math.rad(8), 0), hull)
    mkpart(plane, "CaudaHorizontal", Vector3.new(27, 1.3, 7), CFrame.new(0, 1, 25), hull)
    mkpart(plane, "CaudaVertical", Vector3.new(2.1, 13, 8), CFrame.new(0, 7.3, 26), steel)
    mkpart(plane, "MotorEsquerdo", Vector3.new(5.5, 15, 5.5), CFrame.new(-16, -3, -6) * CFrame.Angles(math.pi/2, 0, 0), steel, Enum.Material.Metal, Enum.PartType.Cylinder)
    mkpart(plane, "MotorDireito", Vector3.new(5.5, 15, 5.5), CFrame.new(16, -3, -6) * CFrame.Angles(math.pi/2, 0, 0), steel, Enum.Material.Metal, Enum.PartType.Cylinder)
    for side = -1, 1, 2 do
        for index = 1, 10 do
            local z = -21 + (index - 1) * 4.2
            mkpart(plane, "Janela" .. side .. "_" .. index, Vector3.new(0.12, 1.8, 2), CFrame.new(side * 5.75, 2.1, z), accent, Enum.Material.Neon)
        end
        mkpart(plane, "LuzDaAsa" .. side, Vector3.new(1.3, 0.7, 1.3), CFrame.new(side * 43, 0.6, -5), side == -1 and Color3.fromRGB(252, 70, 78) or Color3.fromRGB(89, 228, 112), Enum.Material.Neon)
    end
    plane.Parent = Workspace
    return plane
end

local function placeInPlane(state, data)
    if not data.root or not data.root.Parent or not state.plane or not state.plane.Parent then return end
    data.root.CFrame = state.plane:GetPivot() * data.seat
end

local function floorDistance(root, character)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignore = {character}
    local aircraft = Workspace:FindFirstChild("FZ20_AviaoEmMovimento")
    local loot = Workspace:FindFirstChild("FZDynamicLoot")
    if aircraft then table.insert(ignore, aircraft) end
    if loot then table.insert(ignore, loot) end
    params.FilterDescendantsInstances = ignore
    params.RespectCanCollide = true
    local hit = Workspace:Raycast(root.Position, Vector3.new(0, -42, 0), params)
    return hit and math.max(0, root.Position.Y - hit.Position.Y) or math.huge
end

local function removeCanopy(data)
    if data.canopy and data.canopy.Parent then data.canopy:Destroy() end
    data.canopy = nil
    for _, attachment in ipairs(data.canopyAttachments or {}) do
        if attachment and attachment.Parent then attachment:Destroy() end
    end
    data.canopyAttachments = {}
end

local function cleanPlayer(data)
    removeCanopy(data)
    if data.glide and data.glide.Parent then data.glide:Destroy() end
    if data.glideAttachment and data.glideAttachment.Parent then data.glideAttachment:Destroy() end
    data.glide = nil
    data.glideAttachment = nil
    if data.root and data.root.Parent then data.root.Anchored = false end
    if data.humanoid and data.humanoid.Parent and data.humanoid.Health > 0 then
        data.humanoid.PlatformStand = false
        data.humanoid.AutoRotate = true
    end
end

local function makeCanopy(data)
    local char, root = data.character, data.root
    if not char or not root or not root.Parent then return end
    local canopy = Instance.new("Model")
    canopy.Name = "FZ23_ParaquedasAsaComTirantesNasMaos"
    local panels = {}
    local width = 1.48
    -- Cúpula em arco: 13 células com abertura gradual e borda frontal arredondada.
    -- Toda a geometria é cosmética; não interfere em tiros nem colisões.
    for i = -6, 6 do
        local u = math.abs(i / 6)
        local y = 12.5 - u^1.6 * 2.0
        local z = -2.6 + u * .45
        local panel = Instance.new("Part")
        panel.Name = "CelulaTecido_" .. tostring(i + 7)
        panel.Size = Vector3.new(width, 0.22, 0.18)
        panel.Color = ((i + 6) % 4 < 2) and Color3.fromRGB(230, 124, 49)
            or Color3.fromRGB(244, 240, 217)
        panel.Material = Enum.Material.Fabric
        panel.Anchored = false
        panel.Massless = true
        panel.CanCollide = false
        panel.CanTouch = false
        panel.CanQuery = false
        panel.CastShadow = true
        panel.CFrame = root.CFrame * CFrame.new(i * width, y, z)
            * CFrame.Angles(math.rad(u * 5), 0, math.rad(-i * 1.5))
        panel.Parent = canopy
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = root
        weld.Part1 = panel
        weld.Parent = panel
        panels[i] = panel
        TweenService:Create(panel, TweenInfo.new(.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = Vector3.new(width, 0.22, 6.5 - u * 1.0),
        }):Play()
    end
    -- Mãos para personagens R15 e braços para R6. Não usar o RootPart para os cabos.
    local function gripPart(left)
        local names = left and {"LeftHand", "LeftLowerArm", "Left Arm", "LeftUpperArm"}
            or {"RightHand", "RightLowerArm", "Right Arm", "RightUpperArm"}
        for _, name in ipairs(names) do
            local p = char:FindFirstChild(name, true)
            if p and p:IsA("BasePart") then return p end
        end
        return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    end
    local leftGrip, rightGrip = gripPart(true), gripPart(false)
    if not leftGrip or not rightGrip then
        canopy:Destroy()
        return
    end
    local lowBySide = {}
    for _, side in ipairs({-1, 1}) do
        local hand = side == -1 and leftGrip or rightGrip
        local lower = Instance.new("Attachment")
        lower.Name = side == -1 and "FZ23_PunhoEsquerdo" or "FZ23_PunhoDireito"
        -- Com rig incompleto, ancorar na lateral do tórax, nunca nas costas.
        if hand.Name == "UpperTorso" or hand.Name == "Torso" then
            lower.Position = Vector3.new(side * 1.15, 0.1, -0.65)
        else
            lower.Position = Vector3.new(0, 0.05, -0.12)
        end
        lower.Parent = hand
        lowBySide[side] = lower
        table.insert(data.canopyAttachments, lower)
    end
    -- Quatro cordas por lado ligadas aos punhos (8 no total), com pontas
    -- espaçadas pela dianteira e traseira da asa, acompanhando o avatar.
    for _, side in ipairs({-1, 1}) do
        for _, absIndex in ipairs({2, 3, 5, 6}) do
            local panel = panels[side * absIndex]
            local upper = Instance.new("Attachment")
            upper.Name = "FZ23_PontaSuspensao"
            upper.Position = Vector3.new(0, -0.12, absIndex % 2 == 0 and -2.5 or 2.1)
            upper.Parent = panel
            local line = Instance.new("Beam")
            line.Name = "FZ23_CordaDaMao"
            line.Attachment0 = lowBySide[side]
            line.Attachment1 = upper
            line.Width0 = 0.025
            line.Width1 = 0.025
            line.FaceCamera = true
            line.LightEmission = 0
            line.Segments = 1
            line.Color = ColorSequence.new(Color3.fromRGB(218, 220, 215))
            line.Transparency = NumberSequence.new(0.12)
            line.Parent = panel
        end
    end
    canopy.Parent = char
    data.canopy = canopy
end

local function attachGlideConstraint(data)
    local root = data.root
    if not root or not root.Parent then return end
    local att = Instance.new("Attachment")
    att.Name = "FZ22_GlideAttachment"
    att.Parent = root
    local lv = Instance.new("LinearVelocity")
    lv.Name = "FZ22_GlideLinearVelocity"
    lv.Attachment0 = att
    lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    lv.RelativeTo = Enum.ActuatorRelativeTo.World
    lv.ForceLimitsEnabled = true
    lv.MaxForce = math.max(27000, root.AssemblyMass * 3600)
    lv.VectorVelocity = root.AssemblyLinearVelocity
    lv.Parent = root
    data.glideAttachment = att
    data.glide = lv
end
local function fatalImpact(player, data)
    if data.phase ~= "FREEFALL" then return end
    data.phase = "IMPACT"
    player:SetAttribute("FZFlightPhase", "IMPACT")
    local root = data.root
    local loc = root and root.Position or Vector3.zero
    local audioFolder = ReplicatedStorage:FindFirstChild("FZ23_AudioIDs")
    local fallValue = audioFolder and audioFolder:FindFirstChild("QUEDA")
    local manualId = fallValue and fallValue:IsA("IntValue") and fallValue.Value or 0
    local soundId = manualId > 0 and manualId or (tonumber(Config.ImpactSoundId) or 0)
    if soundId > 0 then
        local host = Instance.new("Part")
        host.Name = "FZ20_SomImpacto"
        host.Size = Vector3.new(0.2, 0.2, 0.2)
        host.Transparency = 1
        host.Anchored = true
        host.CanCollide = false
        host.CanTouch = false
        host.CanQuery = false
        host.Position = loc
        host.Parent = Workspace
        local sound = Instance.new("Sound")
        sound.Name = "ImpactoDeQueda"
        sound.SoundId = "rbxassetid://" .. tostring(math.floor(soundId))
        sound.Volume = 0.85
        sound.RollOffMinDistance = 10
        sound.RollOffMaxDistance = 140
        sound.Parent = host
        sound:Play()
        Debris:AddItem(host, 7)
    end
    impactRemote:FireClient(player, "IMPACT")
    if data.humanoid and data.humanoid.Parent then data.humanoid.Health = 0 end
    cleanPlayer(data)
end

local function jumpPlayer(player, state, data, automatic)
    if data.phase ~= "PLANE" or not state.flying then return end
    data.phase = "FREEFALL"
    data.timeJumped = os.clock()
    player:SetAttribute("FZFlightPhase", "FREEFALL")
    local root = data.root
    if not root or not root.Parent then return end
    local pivot = state.plane:GetPivot()
    root.CFrame = pivot * CFrame.new(random:NextInteger(-4, 4), -10, -3)
    root.Anchored = false
    if data.humanoid and data.humanoid.Parent then
        data.humanoid.PlatformStand = false
        data.humanoid.AutoRotate = true
        data.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
    end
    local d = state.direction
    -- Salto automatico ocorre DENTRO do mapa: sem impulso que leve o
    -- jogador para fora do terreno. O salto manual preserva o embalo.
    local forwardSpeed = automatic and 0 or 40
    root.AssemblyLinearVelocity = Vector3.new(d.X * forwardSpeed, -17, d.Z * forwardSpeed)
end

local function openParachute(player, data)
    if data.phase ~= "FREEFALL" then return end
    if not data.root or not data.root.Parent then return end
    if floorDistance(data.root, data.character) < 22 then
        player:SetAttribute("FZFlightWarning", "ALTITUDE INSUFICIENTE!")
        return
    end
    data.phase = "CHUTE"
    player:SetAttribute("FZFlightPhase", "CHUTE")
    data.canopyAttachments = {}
    makeCanopy(data)
    attachGlideConstraint(data)
end

flightRemote.OnServerEvent:Connect(function(player, action)
    local state = current
    if not state or type(action) ~= "string" or not state.passengers[player] then return end
    if player.Parent ~= Players or player:GetAttribute("FZAlive") ~= true then return end
    local data = state.passengers[player]
    if player.Character ~= data.character or not data.humanoid or data.humanoid.Health <= 0 then return end
    local now = os.clock()
    if now - (data.lastAction or 0) < 0.25 then return end
    data.lastAction = now
    if action == "JUMP" then jumpPlayer(player, state, data) end
    if action == "DEPLOY" then openParachute(player, data) end
end)

RunService.Heartbeat:Connect(function(delta)
    local state = current
    if not state then return end
    flightTickAccumulator += delta
    if flightTickAccumulator < 0.055 then return end
    local flightStep = flightTickAccumulator
    flightTickAccumulator = 0
    if state.flying and state.plane and state.plane.Parent then
        local t = math.clamp((os.clock() - state.startClock) / state.duration, 0, 1)
        local pos = state.startPos:Lerp(state.endPos, t)
        state.plane:PivotTo(CFrame.lookAt(pos, pos + state.direction))
        for _, data in pairs(state.passengers) do
            if data.phase == "PLANE" then placeInPlane(state, data) end
        end
    end
    for player, data in pairs(state.passengers) do
        if data.phase == "FREEFALL" or data.phase == "CHUTE" then
            local root = data.root
            local hum = data.humanoid
            if not root or not root.Parent or not hum or hum.Health <= 0 or player.Character ~= data.character then
                data.phase = "ENDED"
                cleanPlayer(data)
            else
                local dist = floorDistance(root, data.character)
                if dist <= 6.5 or root.Position.Y < -48 then
                    if data.phase == "FREEFALL" then
                        fatalImpact(player, data)
                    else
                        data.phase = "LANDED"
                        player:SetAttribute("FZFlightPhase", "LANDED")
                        cleanPlayer(data)
                    end
                else
                    if data.phase == "CHUTE" and data.glide and data.glide.Parent then
                        -- O controlador suave evita alterar a velocidade fisica bruscamente
                        -- a cada frame, que causava solavancos e giro no personagem.
                        local move = hum.MoveDirection
                        local target = Vector3.new(move.X * 25, -19, move.Z * 25)
                        local alpha = 1 - math.exp(-math.clamp(flightStep, 0, .10) * 3.1)
                        data.glide.VectorVelocity = data.glide.VectorVelocity:Lerp(target, alpha)
                    elseif data.phase == "FREEFALL" then
                        local desiredH = hum.MoveDirection * 33
                        local velocity = root.AssemblyLinearVelocity
                        root.AssemblyLinearVelocity = Vector3.new(
                            velocity.X * 0.85 + desiredH.X * 0.15,
                            math.max(-85, velocity.Y),
                            velocity.Z * 0.85 + desiredH.Z * 0.15
                        )
                    end
                end
            end
        end
    end
end)

function Flight.Prepare(serial)
    Flight.Reset()
    local theta = random:NextNumber(0, 2 * math.pi)
    local direction = Vector3.new(math.cos(theta), 0, math.sin(theta))
    local lateral = Vector3.new(-direction.Z, 0, direction.X) * random:NextInteger(-180, 180)
    local center = Vector3.new(0, Config.PlaneAltitude or 960, 0) + lateral
    local plane = makePlane()
    current = {
        serial = serial,
        passengers = {},
        plane = plane,
        direction = direction,
        startPos = center - direction * 1900,
        -- Final dentro dos limites jogaveis (3072 x 3072 studs).
        endPos = center + direction * 1200,
        duration = RunService:IsStudio() and 20 or 52,
        flying = false,
        seatIndex = 0,
    }
    plane:PivotTo(CFrame.lookAt(current.startPos, current.startPos + direction))
end

function Flight.Board(player, serial)
    local state = current
    if not state or state.serial ~= serial or player.Parent ~= Players then return false end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then return false end
    state.seatIndex += 1
    local index = state.seatIndex - 1
    local position = CFrame.new(((index % 4) - 1.5) * 3.0, 1.4, -17 + math.floor(index/4) * 3.1)
    local data = {character = character, root = root, humanoid = humanoid, seat = position, phase = "PLANE", lastAction = 0}
    state.passengers[player] = data
    root.Anchored = true
    humanoid.PlatformStand = true
    humanoid.AutoRotate = false
    placeInPlane(state, data)
    player:SetAttribute("FZFlightPhase", "PLANE")
    player:SetAttribute("FZFlightWarning", "")
    return true
end

function Flight.Fly(serial, shouldContinue)
    local state = current
    if not state or state.serial ~= serial then return end
    state.startClock = os.clock()
    state.flying = true
    while current == state and shouldContinue() and os.clock() - state.startClock < state.duration do
        task.wait(0.1)
    end
    if current ~= state then return end
    for player, data in pairs(state.passengers) do
        if data.phase == "PLANE" and player.Parent == Players and data.humanoid.Health > 0 then
            jumpPlayer(player, state, data, true)
        end
    end
    state.flying = false
    if state.plane and state.plane.Parent then state.plane:Destroy() end
end

function Flight.WaitLandings(serial, shouldContinue)
    local state = current
    if not state or state.serial ~= serial then return end
    -- Paraquedas aberto cedo leva cerca de 40 s para descer de 960 studs;
    -- folga cobre clientes lentos e saltos automaticos no fim da rota.
    local timeout = os.clock() + (RunService:IsStudio() and 75 or 90)
    while current == state and shouldContinue() and os.clock() < timeout do
        local anyAirborne = false
        for _, data in pairs(state.passengers) do
            if data.phase == "PLANE" or data.phase == "FREEFALL" or data.phase == "CHUTE" then
                anyAirborne = true
                break
            end
        end
        if not anyAirborne then break end
        task.wait(0.15)
    end
end

function Flight.Reset()
    local state = current
    current = nil
    if not state then return end
    for player, data in pairs(state.passengers) do
        cleanPlayer(data)
        if player.Parent == Players then player:SetAttribute("FZFlightPhase", "") end
    end
    if state.plane and state.plane.Parent then state.plane:Destroy() end
end

return Flight
