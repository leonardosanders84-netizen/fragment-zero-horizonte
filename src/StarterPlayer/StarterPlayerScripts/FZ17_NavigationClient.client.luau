-- FRAGMENT ZERO v1.7 | Interface de navegacao, sem alteracoes em dano, loot ou combate.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local state = ReplicatedStorage:WaitForChild("FZState")
local old = playerGui:FindFirstChild("FZ17_Navigation")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "FZ17_Navigation"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 12
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local COLORS = {
    panel = Color3.fromRGB(13, 24, 35),
    line = Color3.fromRGB(68, 175, 185),
    pale = Color3.fromRGB(231, 247, 250),
    muted = Color3.fromRGB(146, 191, 206),
    active = Color3.fromRGB(247, 208, 121),
}
local function corner(frame, radius)
    local obj = Instance.new("UICorner")
    obj.CornerRadius = UDim.new(0, radius)
    obj.Parent = frame
end
local function stroke(frame, color)
    local obj = Instance.new("UIStroke")
    obj.Color = color or COLORS.line
    obj.Thickness = 1.1
    obj.Transparency = 0.23
    obj.Parent = frame
end
local function makeText(parent, name, text, position, size, fontSize)
    local obj = Instance.new("TextLabel")
    obj.Name = name
    obj.BackgroundTransparency = 1
    obj.Text = text
    obj.Font = Enum.Font.GothamBold
    obj.TextColor3 = COLORS.pale
    obj.TextSize = fontSize or 13
    obj.TextWrapped = true
    obj.TextXAlignment = Enum.TextXAlignment.Center
    obj.Position = position
    obj.Size = size
    obj.Parent = parent
    return obj
end
local function makeButton(parent, name, text, position, size)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.BackgroundColor3 = COLORS.panel
    btn.BackgroundTransparency = 0.05
    btn.TextColor3 = COLORS.pale
    btn.Text = text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.Position = position
    btn.Size = size
    btn.AutoButtonColor = true
    btn.Parent = parent
    corner(btn, 8)
    stroke(btn)
    return btn
end

local compass = Instance.new("Frame")
compass.Name = "Bussola"
compass.AnchorPoint = Vector2.new(0.5, 0)
compass.Position = UDim2.new(0.5, 0, 0, 12)
compass.Size = UDim2.fromOffset(220, 27)
compass.BackgroundColor3 = COLORS.panel
compass.BackgroundTransparency = 0.13
compass.Parent = gui
corner(compass, 10)
stroke(compass)
local compassText = makeText(compass, "Orientacao", "N 000° | MARCADOR --", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 12)
compass.Visible = not UserInputService.TouchEnabled

local controls = Instance.new("Frame")
controls.Name = "Atalhos"
controls.AnchorPoint = Vector2.new(0.5, 0)
controls.Position = UDim2.new(0.5, 0, 0, 46)
controls.Size = UDim2.fromOffset(311, 29)
controls.BackgroundTransparency = 1
controls.Parent = gui
controls.Visible = UserInputService.TouchEnabled -- atalhos N/F1/P continuam no PC
local mapButton = makeButton(controls, "Mapa", "N  MAPA", UDim2.fromOffset(0, 0), UDim2.fromOffset(98, 28))
local guideButton = makeButton(controls, "Ajuda", "F1  AJUDA", UDim2.fromOffset(106, 0), UDim2.fromOffset(98, 28))
local spectatorButton = makeButton(controls, "Observar", "P  OBSERVAR", UDim2.fromOffset(212, 0), UDim2.fromOffset(99, 28))

local backdrop = Instance.new("Frame")
backdrop.Name = "Modal"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(0, 6, 12)
backdrop.BackgroundTransparency = 0.30
backdrop.Visible = false
backdrop.Active = true
backdrop.Parent = gui
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromScale(0.89, 0.84)
panel.BackgroundColor3 = COLORS.panel
panel.Parent = backdrop
corner(panel, 14)
stroke(panel)
local panelConstraint = Instance.new("UISizeConstraint")
panelConstraint.MaxSize = Vector2.new(920, 650)
panelConstraint.Parent = panel
local heading = makeText(panel, "Titulo", "MAPA TÁTICO - HORIZONTE", UDim2.fromScale(0.035, 0.018), UDim2.fromScale(0.74, 0.085), 20)
heading.TextXAlignment = Enum.TextXAlignment.Left
local close = makeButton(panel, "Fechar", "FECHAR  X", UDim2.fromScale(0.78, 0.025), UDim2.fromScale(0.19, 0.07))
local map = Instance.new("TextButton")
map.Name = "Territorio"
map.Text = ""
map.AutoButtonColor = false
map.Position = UDim2.fromScale(0.035, 0.13)
map.Size = UDim2.fromScale(0.64, 0.81)
map.BackgroundColor3 = Color3.fromRGB(52, 70, 62)
map.BorderSizePixel = 0
map.ClipsDescendants = true
map.Parent = panel
corner(map, 5)
stroke(map, Color3.fromRGB(88, 128, 113))

local function mapPos(x, z)
    return UDim2.fromScale(math.clamp((x + 1536)/3072, 0, 1), math.clamp((z + 1536)/3072, 0, 1))
end
local regions = {
    {"MONTANHA", -1050, -1020, Color3.fromRGB(155, 187, 218)},
    {"ZONA URBANA", 0, 0, Color3.fromRGB(220, 219, 198)},
    {"COSTA", 1070, 1040, Color3.fromRGB(234, 209, 154)},
    {"ZONA ÁRIDA", 1060, -1030, Color3.fromRGB(230, 173, 123)},
    {"FLORESTA", -1040, 1050, Color3.fromRGB(129, 199, 143)},
}
for _, region in ipairs(regions) do
    local tag = makeText(map, region[1], region[1], mapPos(region[2], region[3]), UDim2.fromOffset(100, 19), 11)
    tag.AnchorPoint = Vector2.new(0.5, 0.5)
    tag.TextColor3 = region[4]
    tag.TextStrokeTransparency = 0.3
end
for n = 1, 3 do
    local h = Instance.new("Frame")
    h.Name = "GradeH_" .. n
    h.Position = UDim2.fromScale(0, n/4)
    h.Size = UDim2.new(1, 0, 0, 1)
    h.BackgroundTransparency = .78
    h.BackgroundColor3 = Color3.fromRGB(191, 220, 221)
    h.BorderSizePixel = 0
    h.Parent = map
    local v = h:Clone()
    v.Name = "GradeV_" .. n
    v.Position = UDim2.fromScale(n/4, 0)
    v.Size = UDim2.new(0, 1, 1, 0)
    v.Parent = map
end
local poi = {
    {"PORTO MARNE", -980, -1050},
    {"USINA", -200, -1000},
    {"VILA VERDESUL", 820, -900},
    {"CENTRO VESPER", 890, -230},
    {"ESTAÇÃO NEXO", -120, 320},
    {"SERRARIA", -1000, 900},
    {"CAMPO SOLAR", -180, 1080},
    {"OBSERVATÓRIO", 830, 950},
    {"MINAS", 1000, 460},
}
for _, entry in ipairs(poi) do
    local pin = Instance.new("Frame")
    pin.Name = entry[1]
    pin.AnchorPoint = Vector2.new(.5,.5)
    pin.Position = mapPos(entry[2],entry[3])
    pin.Size = UDim2.fromOffset(6, 6)
    pin.BorderSizePixel = 0
    pin.BackgroundColor3 = COLORS.active
    pin.Parent = map
    corner(pin, 4)
end
local function createRing(name, color)
    local ring = Instance.new("Frame")
    ring.Name = name
    ring.BackgroundTransparency = 1
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Parent = map
    corner(ring, 1000)
    local border = Instance.new("UIStroke")
    border.Color = color
    border.Thickness = 2
    border.Parent = ring
    return ring
end
local currentRing = createRing("ZonaAtual", Color3.fromRGB(248, 114, 90))
local futureRing = createRing("ZonaFutura", Color3.fromRGB(246, 207, 91))
local ownMarker = Instance.new("Frame")
ownMarker.Name = "Voce"
ownMarker.AnchorPoint = Vector2.new(.5, .5)
ownMarker.Size = UDim2.fromOffset(11, 11)
ownMarker.BackgroundColor3 = Color3.fromRGB(105, 245, 248)
ownMarker.BorderSizePixel = 0
ownMarker.Parent = map
corner(ownMarker, 6)
local waypointMarker = Instance.new("TextLabel")
waypointMarker.Name = "Destino"
waypointMarker.AnchorPoint = Vector2.new(.5, .5)
waypointMarker.Size = UDim2.fromOffset(25, 25)
waypointMarker.Text = "◆"
waypointMarker.TextSize = 23
waypointMarker.Font = Enum.Font.GothamBold
waypointMarker.BackgroundTransparency = 1
waypointMarker.TextColor3 = Color3.fromRGB(255, 228, 104)
waypointMarker.TextStrokeTransparency = .18
waypointMarker.Visible = false
waypointMarker.Parent = map

local description = makeText(panel, "Descricao", "Toque ou clique no mapa para marcar o destino.\nO ponto é privado e não altera o servidor.", UDim2.fromScale(.70, .17), UDim2.fromScale(.265, .29), 13)
local clear = makeButton(panel, "RemoverDestino", "LIMPAR MARCADOR", UDim2.fromScale(.70, .52), UDim2.fromScale(.265, .085))
local positionInfo = makeText(panel, "Distancia", "Sem destino", UDim2.fromScale(.70, .63), UDim2.fromScale(.265, .16), 14)
local helpText = makeText(panel, "Guia", "", UDim2.fromScale(.055, .14), UDim2.fromScale(.89, .79), 15)
helpText.TextXAlignment = Enum.TextXAlignment.Left
helpText.TextYAlignment = Enum.TextYAlignment.Top
helpText.Visible = false

local watchBar = Instance.new("Frame")
watchBar.AnchorPoint = Vector2.new(.5, 0)
watchBar.Position = UDim2.new(.5, 0, 0, 57)
watchBar.Size = UDim2.fromOffset(320, 64)
watchBar.BackgroundColor3 = COLORS.panel
watchBar.Visible = false
watchBar.Parent = gui
corner(watchBar, 10)
stroke(watchBar)
local watchName = makeText(watchBar, "Jogador", "OBSERVANDO", UDim2.fromOffset(0, 0), UDim2.fromOffset(320, 30), 14)
local prev = makeButton(watchBar, "Anterior", "<", UDim2.fromOffset(17, 32), UDim2.fromOffset(67, 27))
local watchExit = makeButton(watchBar, "Voltar", "PARAR", UDim2.fromOffset(101, 32), UDim2.fromOffset(119, 27))
local nextBtn = makeButton(watchBar, "Proximo", ">", UDim2.fromOffset(236, 32), UDim2.fromOffset(67, 27))

local waypoint = nil
local modalMode = nil
local watching = false
local target = nil
local function candidates()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p:GetAttribute("FZAlive") == true then
            local char = p.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then table.insert(list,p) end
        end
    end
    table.sort(list, function(a,b) return a.UserId < b.UserId end)
    return list
end
local function localHumanoid()
    local char = player.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end
local function stopWatching()
    watching = false
    target = nil
    watchBar.Visible = false
    local camera = Workspace.CurrentCamera
    local selfHumanoid = localHumanoid()
    if camera and selfHumanoid then camera.CameraSubject = selfHumanoid end
end
local function selectTarget(direction)
    local list = candidates()
    if #list == 0 then
        stopWatching()
        return
    end
    local index = 0
    for i, p in ipairs(list) do
        if p == target then index = i break end
    end
    index = ((index - 1 + direction) % #list) + 1
    target = list[index]
    watching = true
    watchBar.Visible = true
    watchName.Text = "OBSERVANDO  •  " .. target.DisplayName
end
local function toggleWatch()
    if watching then stopWatching() return end
    if player:GetAttribute("FZAlive") == true then
        watchBar.Visible = false
        return
    end
    selectTarget(1)
end
local function showModal(mode)
    if modalMode == mode then
        modalMode = nil
    else
        modalMode = mode
    end
    backdrop.Visible = modalMode ~= nil
    map.Visible = modalMode == "map"
    description.Visible = modalMode == "map"
    positionInfo.Visible = modalMode == "map"
    clear.Visible = modalMode == "map"
    helpText.Visible = modalMode == "help"
    heading.Text = modalMode == "help" and "GUIA DE CONTROLES" or "MAPA TÁTICO - HORIZONTE"
end
helpText.Text = table.concat({
    "MOVIMENTO E COMBATE",
    "WASD: andar   •   SHIFT: correr   •   Mouse esquerdo: atirar",
    "Mouse direito: mirar   •   R: recarregar   •   V: câmera",
    "G: granada   •   B: fumaça   •   H: injetor",
    "E: pegar loot e abrir portas",
    "",
    "NAVEGAÇÃO",
    "N: mapa tático   •   M: minimapa   •   Clique: marcador privado",
    "F1: este guia   •   P: observar sobreviventes após eliminação",
    "Setas esquerda/direita: trocar jogador observado",
    "",
    "BATTLE ROYALE",
    "Até 48 participantes, loot aleatório, zona segura móvel.",
    "Quem morre volta ao lobby/obby e pode observar a partida.",
    "O último sobrevivente recebe o BOOYAH!",
    "",
    "Clima, efeitos e o marcador do mapa não alteram dano ou velocidade.",
}, "\n")

mapButton.Activated:Connect(function() showModal("map") end)
guideButton.Activated:Connect(function() showModal("help") end)
spectatorButton.Activated:Connect(toggleWatch)
close.Activated:Connect(function() showModal(modalMode) end)
clear.Activated:Connect(function() waypoint = nil; waypointMarker.Visible = false end)
watchExit.Activated:Connect(stopWatching)
prev.Activated:Connect(function() selectTarget(-1) end)
nextBtn.Activated:Connect(function() selectTarget(1) end)
map.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
    if modalMode ~= "map" then return end
    local pos = input.Position
    local x = math.clamp((pos.X - map.AbsolutePosition.X) / math.max(1,map.AbsoluteSize.X), 0, 1)
    local z = math.clamp((pos.Y - map.AbsolutePosition.Y) / math.max(1,map.AbsoluteSize.Y), 0, 1)
    waypoint = Vector3.new(x*3072-1536, 0, z*3072-1536)
    waypointMarker.Visible = true
    waypointMarker.Position = mapPos(waypoint.X,waypoint.Z)
end)
UserInputService.InputBegan:Connect(function(input,processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.N then
        showModal("map")
    elseif input.KeyCode == Enum.KeyCode.F1 then
        showModal("help")
    elseif input.KeyCode == Enum.KeyCode.P then
        toggleWatch()
    elseif input.KeyCode == Enum.KeyCode.Left and watching then
        selectTarget(-1)
    elseif input.KeyCode == Enum.KeyCode.Right and watching then
        selectTarget(1)
    elseif input.KeyCode == Enum.KeyCode.Escape and modalMode then
        showModal(modalMode)
    end
end)

local function syncRing(ring, x, z, radius, visible)
    ring.Visible = visible
    if visible then
        ring.Position = mapPos(x, z)
        local span = math.max(0.005, 2*radius/3072)
        ring.Size = UDim2.fromScale(span, span)
    end
end
local headings = {"N", "NE", "L", "SE", "S", "SO", "O", "NO"}
local function refresh()
    local camera = Workspace.CurrentCamera
    local look = camera and camera.CFrame.LookVector or Vector3.new(0,0,-1)
    local degrees = (math.deg(math.atan2(look.X, -look.Z)) + 360) % 360
    local sector = math.floor((degrees + 22.5)/45) % 8 + 1
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local dest = "SEM MARCADOR"
    if root and waypoint then
        local dx = root.Position.X - waypoint.X
        local dz = root.Position.Z - waypoint.Z
        local distance = math.floor(math.sqrt(dx*dx+dz*dz))
        dest = "DESTINO " .. distance .. " studs"
        positionInfo.Text = "DESTINO\n" .. distance .. " studs"
    else
        positionInfo.Text = waypoint and "AGUARDANDO POSIÇÃO" or "Sem destino"
    end
    compassText.Text = string.format("%s  %03d°  |  %s", headings[sector], math.floor(degrees), dest)
    if root then ownMarker.Position = mapPos(root.Position.X,root.Position.Z) end
    syncRing(currentRing, state:GetAttribute("ZoneX") or 0, state:GetAttribute("ZoneZ") or 0,
        state:GetAttribute("ZoneRadius") or 2150, true)
    syncRing(futureRing, state:GetAttribute("NextZoneX") or 0, state:GetAttribute("NextZoneZ") or 0,
        state:GetAttribute("NextZoneRadius") or 2150, state:GetAttribute("NextZoneVisible") == true)
    spectatorButton.Text = watching and "P  SAIR" or "P  OBSERVAR"
    if watching then
        if player:GetAttribute("FZAlive") == true then
            stopWatching()
        elseif not target or target:GetAttribute("FZAlive") ~= true then
            selectTarget(1)
        else
            local char = target.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if camera and hum and hum.Health > 0 then
                if camera.CameraSubject ~= hum then camera.CameraSubject = hum end
            else
                selectTarget(1)
            end
        end
    end
end

task.spawn(function()
    while gui.Parent do
        refresh()
        task.wait(0.25)
    end
end)
