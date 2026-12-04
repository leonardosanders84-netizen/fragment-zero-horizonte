-- FRAGMENT ZERO | HORIZONTE BR v1.5 | FERROLHO, PORTAS, GRANADAS E JANELAS
-- Coloque em StarterPlayer > StarterPlayerScripts como LocalScript.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local VoiceChatService = game:GetService("VoiceChatService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local state = ReplicatedStorage:WaitForChild("FZState")
local remotes = ReplicatedStorage:WaitForChild("FZRemotes")
local shootRemote = remotes:WaitForChild("Shoot")
local reloadRemote = remotes:WaitForChild("Reload")
local traceRemote = remotes:WaitForChild("Trace")
local muzzleRemote = remotes:WaitForChild("Muzzle")
local hitMarkerRemote = remotes:WaitForChild("HitMarker")
local bridgeRemote = remotes:WaitForChild("Bridge")
local shopRemote = remotes:WaitForChild("Shop")
local healRemote = remotes:WaitForChild("UseInjector")
local sprintRemote = remotes:WaitForChild("Sprint")
local throwRemote = remotes:WaitForChild("ThrowGrenade")
local grenadeFXRemote = remotes:WaitForChild("GrenadeFX")
local Catalog = require(ReplicatedStorage:WaitForChild("FZWeaponCatalog"))
local GUNS = Catalog.Weapons

local old = playerGui:FindFirstChild("FragmentZeroHUD")
if old then old:Destroy() end
local screen = Instance.new("ScreenGui")
screen.Name = "FragmentZeroHUD"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = playerGui

local function rounded(object, radius, borderColor)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = object
    if borderColor then
        local stroke = Instance.new("UIStroke")
        stroke.Color = borderColor
        stroke.Thickness = 1.4
        stroke.Transparency = 0.25
        stroke.Parent = object
    end
end

local function label(name, position, size, initial, fontSize, textColor, alignment, parent)
    local item = Instance.new("TextLabel")
    item.Name = name
    item.Position = position
    item.Size = size
    item.BackgroundTransparency = 1
    item.Text = initial
    item.Font = Enum.Font.GothamBold
    item.TextSize = fontSize
    item.TextColor3 = textColor or Color3.fromRGB(240, 245, 255)
    item.TextXAlignment = alignment or Enum.TextXAlignment.Left
    item.TextYAlignment = Enum.TextYAlignment.Center
    item.TextWrapped = true
    item.Parent = parent or screen
    return item
end

local header = Instance.new("Frame")
header.Size = UDim2.fromOffset(274, 69)
header.Position = UDim2.fromOffset(12, 12)
header.BackgroundColor3 = Color3.fromRGB(12, 19, 38)
header.BackgroundTransparency = 0.23
header.Parent = screen
rounded(header, 14, Color3.fromRGB(66, 209, 241))
local mainTitle = label("Title", UDim2.fromOffset(14, 4), UDim2.fromOffset(245, 19), "FRAGMENT ZERO", 13, Color3.fromRGB(74, 240, 252), Enum.TextXAlignment.Left, header)
mainTitle.Visible = false
local status = label("Status", UDim2.fromOffset(12, 5), UDim2.fromOffset(250, 28), "CONECTANDO...", 12, nil, Enum.TextXAlignment.Left, header)
local timer = label("Timer", UDim2.fromOffset(12, 34), UDim2.fromOffset(124, 27), "00:00", 14, Color3.fromRGB(255, 201, 111), Enum.TextXAlignment.Left, header)
local aliveLabel = label("Alive", UDim2.fromOffset(132, 34), UDim2.fromOffset(127, 27), "VIVOS 0", 14, Color3.fromRGB(124, 238, 173), Enum.TextXAlignment.Right, header)

local footer = Instance.new("Frame")
footer.AnchorPoint = Vector2.new(0, 1)
footer.Position = UDim2.new(0, 12, 1, -12)
footer.Size = UDim2.fromOffset(310, 83)
footer.BackgroundColor3 = Color3.fromRGB(12, 19, 38)
footer.BackgroundTransparency = 0.23
footer.Parent = screen
rounded(footer, 14, Color3.fromRGB(66, 209, 241))
local gunLabel = label("Gun", UDim2.fromOffset(10, 4), UDim2.fromOffset(205, 25), "SEM ARMA", 13, Color3.fromRGB(80, 237, 251), Enum.TextXAlignment.Left, footer)
local ammoLabel = label("Ammo", UDim2.fromOffset(211, 4), UDim2.fromOffset(88, 25), "-- / --", 14, nil, Enum.TextXAlignment.Right, footer)
local healthLabel = label("Health", UDim2.fromOffset(10, 29), UDim2.fromOffset(130, 24), "VIDA 100", 13, Color3.fromRGB(124, 238, 173), Enum.TextXAlignment.Left, footer)
local killsLabel = label("Kills", UDim2.fromOffset(142, 29), UDim2.fromOffset(157, 24), "KOs 0 | M 0", 11, nil, Enum.TextXAlignment.Right, footer)
local inventoryLabel = label("Inventario", UDim2.fromOffset(10, 55), UDim2.fromOffset(290, 22), "COLETE 0 | INJ 0 | G 0 F 0", 10, Color3.fromRGB(195, 224, 244), Enum.TextXAlignment.Left, footer)

local reticleElements = {}
local crosshair = Instance.new("Frame")
crosshair.Name = "Mira"
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
crosshair.Position = UDim2.fromScale(0.5, 0.5)
crosshair.Size = UDim2.fromOffset(3, 3)
crosshair.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
crosshair.BorderSizePixel = 0
crosshair.Parent = screen
table.insert(reticleElements, crosshair)
for _, info in ipairs({
    {Vector2.new(-12, 0), Vector2.new(8, 2)},
    {Vector2.new(12, 0), Vector2.new(8, 2)},
    {Vector2.new(0, -12), Vector2.new(2, 8)},
    {Vector2.new(0, 12), Vector2.new(2, 8)},
}) do
    local arm = Instance.new("Frame")
    arm.AnchorPoint = Vector2.new(0.5, 0.5)
    arm.Position = UDim2.new(0.5, info[1].X, 0.5, info[1].Y)
    arm.Size = UDim2.fromOffset(info[2].X, info[2].Y)
    arm.BackgroundColor3 = Color3.fromRGB(80, 239, 250)
    arm.BorderSizePixel = 0
    arm.Parent = screen
    table.insert(reticleElements, arm)
end

-- Reticulo de otica: sem dependencias de assets externos.
local opticOverlay = Instance.new("Frame")
opticOverlay.Name = "ReticuloOpticoADS"
opticOverlay.BackgroundTransparency = 1
opticOverlay.Size = UDim2.fromScale(1, 1)
opticOverlay.Visible = false
opticOverlay.ZIndex = 15
opticOverlay.Parent = screen

local opticRing = Instance.new("Frame")
opticRing.AnchorPoint = Vector2.new(0.5, 0.5)
opticRing.Position = UDim2.fromScale(0.5, 0.5)
opticRing.Size = UDim2.fromOffset(270, 270)
opticRing.BackgroundTransparency = 1
opticRing.ZIndex = 16
opticRing.Parent = opticOverlay
rounded(opticRing, 135, Color3.fromRGB(82, 225, 238))
for _, lineData in ipairs({
    {UDim2.new(0.5, -1, 0.5, -106), UDim2.fromOffset(2, 82)},
    {UDim2.new(0.5, -1, 0.5, 24), UDim2.fromOffset(2, 82)},
    {UDim2.new(0.5, -106, 0.5, -1), UDim2.fromOffset(82, 2)},
    {UDim2.new(0.5, 24, 0.5, -1), UDim2.fromOffset(82, 2)},
}) do
    local line = Instance.new("Frame")
    line.Position = lineData[1]
    line.Size = lineData[2]
    line.BackgroundColor3 = Color3.fromRGB(80, 240, 238)
    line.BackgroundTransparency = 0.14
    line.BorderSizePixel = 0
    line.ZIndex = 16
    line.Parent = opticRing
end
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(4, 4)
dot.BackgroundColor3 = Color3.fromRGB(255, 96, 92)
dot.BorderSizePixel = 0
dot.ZIndex = 17
dot.Parent = opticRing
rounded(dot, 4)
local opticName = label("OpticZoom", UDim2.new(0.5, -130, 0.5, 145), UDim2.fromOffset(260, 26), "HOLO", 12, Color3.fromRGB(112, 231, 241), Enum.TextXAlignment.Center, opticOverlay)
opticName.ZIndex = 16

local help = label("Controls", UDim2.new(1, -385, 0, 17), UDim2.fromOffset(365, 32), "SHIFT: CORRER + ATIRAR • DIREITO: MIRA • R: REC.", 12, Color3.fromRGB(212, 216, 234), Enum.TextXAlignment.Right, screen)
help.Visible = false -- F1 abre o guia, sem faixa fixa de teclas
local bridgeLabel = label("Bridges", UDim2.new(1, -275, 0, 52), UDim2.fromOffset(255, 30), "COBERTURAS 2", 13, Color3.fromRGB(210, 135, 255), Enum.TextXAlignment.Right, screen)
bridgeLabel.Visible = false -- continua sendo atualizado internamente
local zoneLabel = label("Zone", UDim2.new(1, -166, 0, 252), UDim2.fromOffset(152, 23), "ZONA INICIAL", 11, Color3.fromRGB(255, 198, 127), Enum.TextXAlignment.Right, screen)
local lobbyHint = label("LobbyHint", UDim2.new(0.5, -160, 0, 48), UDim2.fromOffset(320, 27), "", 12, Color3.fromRGB(255, 222, 132), Enum.TextXAlignment.Center, screen)

-- Chat de voz e administrado pela propria Roblox; nao abrimos o microfone via script.
local voiceLabel = label("VoiceStatus", UDim2.new(0.5, -230, 0, 85), UDim2.fromOffset(460, 30),
    "VOZ POR PROXIMIDADE: ative nas configuracoes do Roblox", 12, Color3.fromRGB(168, 224, 226),
    Enum.TextXAlignment.Center, screen)
voiceLabel.Visible = false -- status de voz no menu Roblox, nao fixo no HUD
task.spawn(function()
    local ok, enabled = pcall(function()
        return VoiceChatService:IsVoiceEnabledForUserIdAsync(player.UserId)
    end)
    if ok and enabled then
        voiceLabel.Text = "MIC DISPONIVEL: use os controles de voz do Roblox"
    elseif ok then
        voiceLabel.Text = "MIC: ativacao depende da idade verificada e das configuracoes"
    else
        voiceLabel.Text = "MIC: confira Comunicacao nas Configuracoes da Experiencia"
    end
end)

local winBanner = label("Victory", UDim2.new(0.5, -260, 0.42, 0), UDim2.fromOffset(520, 92), "", 34, Color3.fromRGB(255, 214, 71), Enum.TextXAlignment.Center, screen)
winBanner.Visible = false
winBanner.ZIndex = 25

local function mobileButton(name, text, right, bottom, width, color)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.AnchorPoint = Vector2.new(1, 1)
    btn.Position = UDim2.new(1, -right, 1, -bottom)
    btn.Size = UDim2.fromOffset(width, width)
    btn.BackgroundColor3 = color
    btn.BackgroundTransparency = 0.15
    btn.Text = text
    btn.TextSize = 15
    btn.TextWrapped = true
    btn.Font = Enum.Font.GothamBold
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Visible = UserInputService.TouchEnabled
    btn.Parent = screen
    rounded(btn, 25, Color3.fromRGB(232, 249, 255))
    return btn
end
local fireButton = mobileButton("TouchShoot", "ATIRAR", 24, 42, 88, Color3.fromRGB(191, 45, 91))
local reloadButton = mobileButton("TouchReload", "REC.", 126, 43, 58, Color3.fromRGB(52, 90, 145))
local cameraButton = mobileButton("TouchCamera", "CAM", 24, 144, 58, Color3.fromRGB(52, 90, 145))
local bridgeButton = mobileButton("TouchBridge", "COBERTURA", 103, 144, 65, Color3.fromRGB(118, 62, 189))
local aimButton = mobileButton("TouchAim", "MIRA", 28, 230, 64, Color3.fromRGB(40, 120, 145))
local healButton = mobileButton("TouchHeal", "VIDA", 103, 230, 64, Color3.fromRGB(64, 151, 107))
local sprintButton = mobileButton("TouchSprint", "CORRER", 183, 230, 64, Color3.fromRGB(67, 112, 73))
local fragButton = mobileButton("TouchFrag", "GRANADA", 110, 330, 65, Color3.fromRGB(147, 89, 66))
local smokeButton = mobileButton("TouchSmoke", "FUMACA", 190, 330, 65, Color3.fromRGB(112, 136, 151))

-- Mini mapa para navegacao no territorio grande. Nao consulta partes transmitidas.
local minimap = Instance.new("Frame")
minimap.Name = "MapaHorizonte"
minimap.AnchorPoint = Vector2.new(1, 0)
minimap.Position = UDim2.new(1, -14, 0, 95)
minimap.Size = UDim2.fromOffset(146, 146)
minimap.BackgroundColor3 = Color3.fromRGB(19, 37, 42)
minimap.BackgroundTransparency = 0.23
minimap.Parent = screen
rounded(minimap, 11, Color3.fromRGB(67, 188, 178))
local mapTitle = label("MapaTitle", UDim2.fromOffset(10, 3), UDim2.fromOffset(125, 18), "MAPA", 11, Color3.fromRGB(125, 233, 220), Enum.TextXAlignment.Left, minimap)
mapTitle.Visible = false
local mapArea = Instance.new("Frame")
mapArea.Name = "Territorio"
mapArea.Position = UDim2.fromOffset(9, 9)
mapArea.Size = UDim2.fromOffset(128, 128)
mapArea.BackgroundColor3 = Color3.fromRGB(57, 80, 72)
mapArea.BorderSizePixel = 0
mapArea.ClipsDescendants = true
mapArea.Parent = minimap
rounded(mapArea, 5)
local zoneCircle = Instance.new("Frame")
zoneCircle.Name = "ZonaSegura"
zoneCircle.BackgroundTransparency = 1
zoneCircle.AnchorPoint = Vector2.new(0.5, 0.5)
zoneCircle.Position = UDim2.fromScale(0.5, 0.5)
zoneCircle.Size = UDim2.fromOffset(162, 162)
zoneCircle.Parent = mapArea
local zoneCircleCorner = Instance.new("UICorner")
zoneCircleCorner.CornerRadius = UDim.new(1, 0)
zoneCircleCorner.Parent = zoneCircle
local ringStroke = Instance.new("UIStroke")
ringStroke.Thickness = 2
ringStroke.Color = Color3.fromRGB(80, 226, 175)
ringStroke.Parent = zoneCircle
local nextZoneCircle = Instance.new("Frame")
nextZoneCircle.Name = "ProximaZonaSorteada"
nextZoneCircle.BackgroundTransparency = 1
nextZoneCircle.AnchorPoint = Vector2.new(0.5, 0.5)
nextZoneCircle.Visible = false
nextZoneCircle.Parent = mapArea
local nextZoneCorner = Instance.new("UICorner")
nextZoneCorner.CornerRadius = UDim.new(1, 0)
nextZoneCorner.Parent = nextZoneCircle
local nextZoneStroke = Instance.new("UIStroke")
nextZoneStroke.Color = Color3.fromRGB(255, 219, 110)
nextZoneStroke.Thickness = 2.5
nextZoneStroke.Parent = nextZoneCircle
local horizontal = Instance.new("Frame")
horizontal.BackgroundColor3 = Color3.fromRGB(134, 149, 139)
horizontal.BackgroundTransparency = 0.35
horizontal.BorderSizePixel = 0
horizontal.Position = UDim2.fromScale(0, 0.5)
horizontal.Size = UDim2.new(1, 0, 0, 2)
horizontal.Parent = mapArea
local vertical = Instance.new("Frame")
vertical.BackgroundColor3 = Color3.fromRGB(134, 149, 139)
vertical.BackgroundTransparency = 0.35
vertical.BorderSizePixel = 0
vertical.Position = UDim2.fromScale(0.5, 0)
vertical.Size = UDim2.new(0, 2, 1, 0)
vertical.Parent = mapArea
local function mapPos(x, z)
    return UDim2.fromScale(math.clamp((x + 1536) / 3072, 0, 1), math.clamp((z + 1536) / 3072, 0, 1))
end
-- O anel da tempestade e desenhado localmente; somente o servidor calcula dano.
local ringSegments = {}
local ringModel = Instance.new("Folder")
ringModel.Name = "FZZonaVisualCliente"
ringModel.Parent = Workspace
for index = 1, 48 do
    local segment = Instance.new("Part")
    segment.Name = "Limite_" .. index
    segment.Anchored = true
    segment.CanCollide = false
    segment.CanTouch = false
    segment.CanQuery = false
    segment.Material = Enum.Material.Neon
    segment.Color = Color3.fromRGB(229, 107, 67)
    segment.Transparency = .80
    segment.Parent = ringModel
    ringSegments[index] = segment
end
local function updateZoneRing()
    local radius = state:GetAttribute("ZoneRadius") or 2150
    local cx = state:GetAttribute("ZoneX") or 0
    local cz = state:GetAttribute("ZoneZ") or 0
    for index, segment in ipairs(ringSegments) do
        local a = 2 * math.pi * (index - 1) / #ringSegments
        local b = 2 * math.pi * index / #ringSegments
        local startPoint = Vector3.new(cx + radius*math.cos(a), 33, cz + radius*math.sin(a))
        local finishPoint = Vector3.new(cx + radius*math.cos(b), 33, cz + radius*math.sin(b))
        local between = finishPoint - startPoint
        segment.Size = Vector3.new(1.8, 64, between.Magnitude + 1)
        segment.CFrame = CFrame.lookAt((startPoint+finishPoint)/2,finishPoint)
    end
end
for _, key in ipairs({"ZoneRadius", "ZoneX", "ZoneZ"}) do
    state:GetAttributeChangedSignal(key):Connect(updateZoneRing)
end
updateZoneRing()

for _, site in ipairs({
    {-980,-1050},{-200,-1000},{820,-900},{890,-230},
    {-120,320},{-1000,900},{-180,1080},{830,950},{1000,460},
}) do
    local landmark = Instance.new("Frame")
    landmark.Size = UDim2.fromOffset(6,6)
    landmark.AnchorPoint = Vector2.new(0.5,0.5)
    landmark.Position = mapPos(site[1],site[2])
    landmark.BackgroundColor3 = Color3.fromRGB(221, 194, 118)
    landmark.BorderSizePixel = 0
    landmark.Parent = mapArea
end
local selfMarker = Instance.new("Frame")
selfMarker.Name = "Jogador"
selfMarker.Size = UDim2.fromOffset(10,10)
selfMarker.AnchorPoint = Vector2.new(0.5,0.5)
selfMarker.BackgroundColor3 = Color3.fromRGB(80, 241, 247)
selfMarker.BorderSizePixel = 0
selfMarker.Parent = mapArea
rounded(selfMarker, 5)

-- ARSENAL VIP: preços oficiais consultados via MarketplaceService no cliente.
-- O servidor valida cada ação; nenhum botão libera arma sozinho.
local openShop = Instance.new("TextButton")
openShop.Name = "ShopToggle"
openShop.AnchorPoint = Vector2.new(1, 0)
openShop.Position = UDim2.new(1, -100, 0, 48)
openShop.Size = UDim2.fromOffset(64, 30)
openShop.BackgroundColor3 = Color3.fromRGB(120, 62, 181)
openShop.Text = "VIP"
openShop.TextColor3 = Color3.fromRGB(255, 255, 255)
openShop.Font = Enum.Font.GothamBold
openShop.TextSize = 14
openShop.Parent = screen
rounded(openShop, 11, Color3.fromRGB(202, 133, 255))

local shopPanel = Instance.new("Frame")
shopPanel.Name = "ArsenalVIP"
shopPanel.AnchorPoint = Vector2.new(0.5, 0.5)
shopPanel.Position = UDim2.fromScale(0.5, 0.5)
shopPanel.Size = UDim2.new(0.92, 0, 0.80, 0)
shopPanel.BackgroundColor3 = Color3.fromRGB(14, 20, 40)
shopPanel.BackgroundTransparency = 0.03
shopPanel.Visible = false
shopPanel.Parent = screen
rounded(shopPanel, 16, Color3.fromRGB(179, 94, 255))
local shopSize = Instance.new("UISizeConstraint")
shopSize.MaxSize = Vector2.new(550, 510)
shopSize.MinSize = Vector2.new(300, 280)
shopSize.Parent = shopPanel
label("ShopTitle", UDim2.fromOffset(16, 12), UDim2.new(1, -78, 0, 35), "FRAGMENT ZERO // ARSENAL VIP", 19, Color3.fromRGB(211, 157, 255), Enum.TextXAlignment.Left, shopPanel)
local shopClose = Instance.new("TextButton")
shopClose.Name = "Close"
shopClose.AnchorPoint = Vector2.new(1, 0)
shopClose.Position = UDim2.new(1, -12, 0, 10)
shopClose.Size = UDim2.fromOffset(42, 35)
shopClose.BackgroundColor3 = Color3.fromRGB(71, 57, 89)
shopClose.TextColor3 = Color3.new(1, 1, 1)
shopClose.Text = "X"
shopClose.TextSize = 19
shopClose.Font = Enum.Font.GothamBold
shopClose.Parent = shopPanel
rounded(shopClose, 9)
label("Intro", UDim2.fromOffset(16, 50), UDim2.new(1, -32, 0, 38), "Cada VIP é um passe próprio. Após selecionar, pegue loot na arena.", 12, Color3.fromRGB(206, 220, 237), Enum.TextXAlignment.Left, shopPanel)
local scroller = Instance.new("ScrollingFrame")
scroller.Name = "VIPList"
scroller.Position = UDim2.fromOffset(12, 94)
scroller.Size = UDim2.new(1, -24, 1, -150)
scroller.BackgroundTransparency = 1
scroller.BorderSizePixel = 0
scroller.ScrollBarThickness = 5
scroller.CanvasSize = UDim2.new()
scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroller.Parent = shopPanel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 9)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroller
local shopMessage = label("ShopInfo", UDim2.new(0, 16, 1, -51), UDim2.new(1, -32, 0, 42), "Armas comuns continuam gratuitas via loot.", 12, Color3.fromRGB(124, 238, 173), Enum.TextXAlignment.Left, shopPanel)
local priceFromRoblox = {}
local vipButtons = {}
local shopIsOpen = false
local setADS -- Vinculado apos a inicializacao dos controles de camera.

local function refreshShop()
    local selected = player:GetAttribute("FZSelectedVIP") or 0
    for number, ui in pairs(vipButtons) do
        local gun = GUNS[number]
        local owned = player:GetAttribute("FZOwns" .. number) == true
        if owned then
            ui.button.Text = (selected == number) and "SELECIONADA" or "EQUIPAR"
            ui.button.BackgroundColor3 = Color3.fromRGB(44, 131, 121)
        elseif gun.gamePassId <= 0 then
            ui.button.Text = "CONFIGURAR PASSE"
            ui.button.BackgroundColor3 = Color3.fromRGB(77, 82, 101)
        else
            local official = priceFromRoblox[number]
            ui.button.Text = official and ("COMPRAR " .. tostring(official) .. " ROBUX") or "COMPRAR COM ROBUX"
            ui.button.BackgroundColor3 = Color3.fromRGB(143, 69, 193)
        end
        ui.info.Text = gun.name .. " | " .. gun.mag .. " TIROS | " .. gun.damage .. " DANO"
    end
    shopMessage.Text = tostring(player:GetAttribute("FZShopMessage") or "Armas comuns continuam gratuitas via loot.")
end

for number, gun in ipairs(GUNS) do
    if gun.vip then
    local rowFrame = Instance.new("Frame")
    rowFrame.Name = "VIP_" .. number
    rowFrame.LayoutOrder = number
    rowFrame.Size = UDim2.new(1, -6, 0, 76)
    rowFrame.BackgroundColor3 = Color3.fromRGB(31, 41, 66)
    rowFrame.Parent = scroller
    rounded(rowFrame, 10)
    local glow = Instance.new("Frame")
    glow.Name = "CorDaArma"
    glow.Position = UDim2.fromOffset(8, 10)
    glow.Size = UDim2.fromOffset(5, 54)
    glow.BackgroundColor3 = gun.color
    glow.Parent = rowFrame
    rounded(glow, 2)
    local info = label("Info", UDim2.fromOffset(20, 10), UDim2.new(1, -196, 1, -20), gun.name, 13, Color3.fromRGB(241, 242, 255), Enum.TextXAlignment.Left, rowFrame)
    local buy = Instance.new("TextButton")
    buy.Name = "BuyOrEquip"
    buy.AnchorPoint = Vector2.new(1, 0.5)
    buy.Position = UDim2.new(1, -10, 0.5, 0)
    buy.Size = UDim2.fromOffset(160, 45)
    buy.BackgroundColor3 = Color3.fromRGB(117, 72, 160)
    buy.Text = "CARREGANDO"
    buy.TextSize = 11
    buy.TextWrapped = true
    buy.TextColor3 = Color3.fromRGB(255, 255, 255)
    buy.Font = Enum.Font.GothamBold
    buy.Parent = rowFrame
    rounded(buy, 9)
    vipButtons[number] = {button = buy, info = info}
    buy.Activated:Connect(function()
        if player:GetAttribute("FZOwns" .. number) == true then
            shopRemote:FireServer("select", number)
        elseif gun.gamePassId > 0 then
            shopRemote:FireServer("buy", number)
        else
            shopMessage.Text = "Configure o ID do Game Pass desta arma no FZWeaponCatalog."
        end
    end)
    if gun.gamePassId > 0 then
        task.spawn(function()
            local ok, product = pcall(function()
                return MarketplaceService:GetProductInfoAsync(gun.gamePassId, Enum.InfoType.GamePass)
            end)
            if ok and product and product.IsForSale then
                priceFromRoblox[number] = product.PriceInRobux
            end
            refreshShop()
        end)
    end
    end
end

openShop.Activated:Connect(function()
    if setADS then setADS(false) end
    shopIsOpen = not shopIsOpen
    shopPanel.Visible = shopIsOpen
    if shopIsOpen then refreshShop() end
end)
shopClose.Activated:Connect(function()
    shopIsOpen = false
    shopPanel.Visible = false
end)
for number, gun in ipairs(GUNS) do
    if gun.vip then
        player:GetAttributeChangedSignal("FZOwns" .. number):Connect(refreshShop)
    end
end
player:GetAttributeChangedSignal("FZSelectedVIP"):Connect(refreshShop)
player:GetAttributeChangedSignal("FZShopMessage"):Connect(refreshShop)
refreshShop()

local firstPerson = false
local firing = false
local firingThread = false
local aiming = false
local aimTween = nil
local DEFAULT_FOV = 70
local SPRINT_FOV = 76
local sprintHeld = false
local sprintRequested = false
local lastLocalShot = -100
local holdingBreath = false
local breathRemaining = 3.0
local breathLast = os.clock()

local function applyCameraMode()
    if firstPerson or aiming then
        player.CameraMode = Enum.CameraMode.LockFirstPerson
    else
        player.CameraMode = Enum.CameraMode.Classic
        player.CameraMinZoomDistance = 8
        player.CameraMaxZoomDistance = 18
    end
end

local function setSprint(wanted)
    wanted = wanted == true and not aiming and player:GetAttribute("FZAlive") == true
    if sprintRequested == wanted then return end
    sprintRequested = wanted
    sprintRemote:FireServer(wanted)
    sprintButton.Text = wanted and "PARAR" or "CORRER"
    local camera = Workspace.CurrentCamera
    if aimTween then aimTween:Cancel() end
    if camera then
        aimTween = TweenService:Create(camera, TweenInfo.new(0.18, Enum.EasingStyle.Quad),
            {FieldOfView = wanted and SPRINT_FOV or DEFAULT_FOV})
        aimTween:Play()
    end
end

setADS = function(shouldAim)
    if shouldAim then
        shouldAim = not shopIsOpen and player:GetAttribute("FZAlive") == true
            and GUNS[player:GetAttribute("FZWeapon") or 0] ~= nil
    end
    shouldAim = shouldAim == true
    if aiming == shouldAim then return end
    aiming = shouldAim
    if aiming then
        setSprint(false)
    elseif sprintHeld then
        setSprint(true)
    end
    holdingBreath = aiming and sprintHeld
    applyCameraMode()
    local gun = GUNS[player:GetAttribute("FZWeapon") or 0]
    local camera = Workspace.CurrentCamera
    if aimTween then aimTween:Cancel() end
    if camera then
        local targetFov = sprintRequested and SPRINT_FOV or DEFAULT_FOV
        if aiming then
            targetFov = (gun and gun.optic and gun.optic.fov) or 58
        end
        aimTween = TweenService:Create(camera, TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {FieldOfView = targetFov})
        aimTween:Play()
    end
    opticOverlay.Visible = aiming and gun ~= nil and gun.optic ~= nil
    if opticOverlay.Visible then
        opticName.Text = gun.name .. "   " .. tostring(gun.optic.zoom) .. "X"
    end
    aimButton.Text = aiming and "SOLTAR" or "MIRA"
end

local function switchCamera()
    if aiming then setADS(false) end
    firstPerson = not firstPerson
    applyCameraMode()
end
applyCameraMode()

local function canHoldTrigger()
    return not shopIsOpen
        and player:GetAttribute("FZAlive") == true
        and GUNS[player:GetAttribute("FZWeapon") or 0] ~= nil
end

local reloadRequestUntil = 0
local function requestReload()
    if not canHoldTrigger() then return end
    if player:GetAttribute("FZReloading") == true then return end
    if (player:GetAttribute("FZReserve") or 0) <= 0 then return end
    if os.clock() < reloadRequestUntil then return end
    reloadRequestUntil = os.clock() + 0.65
    reloadRemote:FireServer()
end

local function shootLoop()
    if firingThread then return end
    firingThread = true
    while firing and canHoldTrigger() do
        local ammo = player:GetAttribute("FZAmmo") or 0
        local reserve = player:GetAttribute("FZReserve") or 0
        if player:GetAttribute("FZReloading") == true then
            -- O jogador pode manter o botao pressionado; voltara a atirar apos recarga.
            task.wait(0.08)
        elseif ammo < 1 then
            if reserve < 1 then break end
            requestReload()
            task.wait(0.08)
        else
            local camera = Workspace.CurrentCamera
            if camera then
                shootRemote:FireServer(camera.CFrame.LookVector, aiming)
                local gunIndex = player:GetAttribute("FZWeapon") or 0
                local gun = GUNS[gunIndex]
                local recoil = (gun and gun.recoilVertical) or 0.55
                local sideways = (gun and gun.recoilHorizontal) or 0.22
                if sprintRequested then recoil *= 1.30 end
                if aiming then recoil *= 0.65; sideways *= 0.67 end
                lastLocalShot = os.clock()
                if gun and gun.sniper then
                    opticRing.UIStroke.Transparency = 0.7
                    task.delay(0.22, function()
                        if opticRing and opticRing.Parent and opticRing:FindFirstChildOfClass("UIStroke") then
                            opticRing.UIStroke.Transparency = 0.25
                        end
                    end)
                end
                camera.CFrame = camera.CFrame * CFrame.Angles(
                    math.rad(recoil), math.rad((math.random() * 2 - 1) * sideways), 0)
            end
            local weapon = GUNS[player:GetAttribute("FZWeapon") or 0]
            -- Rifles de ferrolho: um disparo por clique, sem repeticao com botao pressionado.
            -- O servidor valida o ciclo antes de aceitar novo tiro.
            if weapon and weapon.boltAction then
                firing = false
                break
            end
            task.wait(weapon and weapon.delay or 0.25)
        end
    end
    firing = false
    firingThread = false
end

local function beginFire()
    if firing or not canHoldTrigger() then return end
    firing = true
    task.spawn(shootLoop)
end
local function stopFire()
    firing = false
end

UserInputService.InputBegan:Connect(function(input, processed)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        if not processed then setADS(true) end
        return
    end
    if processed then return end
    if input.KeyCode == Enum.KeyCode.LeftShift then
        sprintHeld = true
        if aiming then
            holdingBreath = true
        else
            setSprint(true)
        end
        return
    end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        beginFire()
    elseif input.KeyCode == Enum.KeyCode.R then
        requestReload()
    elseif input.KeyCode == Enum.KeyCode.V then
        switchCamera()
    elseif input.KeyCode == Enum.KeyCode.Q then
        bridgeRemote:FireServer()
    elseif input.KeyCode == Enum.KeyCode.M then
        minimap.Visible = not minimap.Visible
    elseif input.KeyCode == Enum.KeyCode.H then
        healRemote:FireServer()
    elseif input.KeyCode == Enum.KeyCode.G then
        local cam = Workspace.CurrentCamera
        if cam then throwRemote:FireServer("frag", cam.CFrame.LookVector) end
    elseif input.KeyCode == Enum.KeyCode.B then
        local cam = Workspace.CurrentCamera
        if cam then throwRemote:FireServer("smoke", cam.CFrame.LookVector) end
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        stopFire()
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        setADS(false)
    elseif input.KeyCode == Enum.KeyCode.LeftShift then
        sprintHeld = false
        holdingBreath = false
        setSprint(false)
    end
end)
fireButton.MouseButton1Down:Connect(beginFire)
fireButton.MouseButton1Up:Connect(stopFire)
fireButton.MouseLeave:Connect(stopFire)
reloadButton.Activated:Connect(function()
    requestReload()
end)
cameraButton.Activated:Connect(switchCamera)
aimButton.Activated:Connect(function() setADS(not aiming) end)
bridgeButton.Activated:Connect(function()
    bridgeRemote:FireServer()
end)
healButton.Activated:Connect(function()
    healRemote:FireServer()
end)
fragButton.Activated:Connect(function()
    local cam = Workspace.CurrentCamera
    if cam then throwRemote:FireServer("frag", cam.CFrame.LookVector) end
end)
smokeButton.Activated:Connect(function()
    local cam = Workspace.CurrentCamera
    if cam then throwRemote:FireServer("smoke", cam.CFrame.LookVector) end
end)
sprintButton.Activated:Connect(function()
    if aiming then setADS(false) end
    sprintHeld = not sprintRequested
    setSprint(sprintHeld)
end)

local function updateHud()
    local timeLeft = state:GetAttribute("Time") or 0
    local minutes = math.floor(timeLeft / 60)
    local seconds = math.floor(timeLeft % 60)
    timer.Text = string.format("TEMPO %02d:%02d", minutes, seconds)
    aliveLabel.Text = "RESTAM " .. tostring(state:GetAttribute("Alive") or 0)
    status.Text = tostring(state:GetAttribute("Status") or "AGUARDANDO")
    local weapon = player:GetAttribute("FZWeapon") or 0
    local gun = GUNS[weapon]
    local isAlive = player:GetAttribute("FZAlive") == true
    local reloading = player:GetAttribute("FZReloading") == true
    local cycling = player:GetAttribute("FZBoltCycling") == true
    gunLabel.Text = gun and (gun.name .. (reloading and " • RECARREGANDO" or (cycling and " • FERROLHO" or (gun.vip and " / VIP" or ""))))
        or (isAlive and "DESARMADO / PROCURE LOOT" or "AGUARDE A RODADA")
    ammoLabel.Text = string.format("%d / %d", player:GetAttribute("FZAmmo") or 0, player:GetAttribute("FZReserve") or 0)
    killsLabel.Text = string.format("KOs %d | M %d | W %d", player:GetAttribute("FZKills") or 0, player:GetAttribute("FZDeaths") or 0, player:GetAttribute("FZWins") or 0)
    inventoryLabel.Text = string.format("COLETE %d | INJ %d | CRISTAIS %d | G %d F %d",
        math.floor(player:GetAttribute("FZArmor") or 0), player:GetAttribute("FZInjectors") or 0,
        player:GetAttribute("FZCollectibles") or 0, player:GetAttribute("FZFrags") or 0,
        player:GetAttribute("FZSmokes") or 0)
    fragButton.Text = "G " .. tostring(player:GetAttribute("FZFrags") or 0)
    smokeButton.Text = "F " .. tostring(player:GetAttribute("FZSmokes") or 0)
    healButton.Text = player:GetAttribute("FZUsingInjector") and "CURANDO" or "VIDA"
    reloadButton.Text = reloading and "REC..." or "REC."
    local radius = state:GetAttribute("ZoneRadius") or 2150
    local stage = state:GetAttribute("Stage") or 0
    zoneLabel.Text = string.format("ZONA %d/8  •  RAIO %d", stage, math.floor(radius))
    local cx = state:GetAttribute("ZoneX") or 0
    local cz = state:GetAttribute("ZoneZ") or 0
    local uiRadius = math.max(4, radius / 3072 * 256)
    zoneCircle.Position = mapPos(cx, cz)
    zoneCircle.Size = UDim2.fromOffset(uiRadius, uiRadius)
    local hasNextZone = state:GetAttribute("NextZoneVisible") == true
    nextZoneCircle.Visible = hasNextZone
    if hasNextZone then
        local nextX = state:GetAttribute("NextZoneX") or cx
        local nextZ = state:GetAttribute("NextZoneZ") or cz
        local r = state:GetAttribute("NextZoneRadius") or radius
        nextZoneCircle.Position = mapPos(nextX, nextZ)
        local diameter = math.max(4, r / 3072 * 256)
        nextZoneCircle.Size = UDim2.fromOffset(diameter, diameter)
    end
    local inLobby = player:GetAttribute("FZInLobby") == true
    if inLobby and state:GetAttribute("WinnerId") ~= player.UserId then
        lobbyHint.Text = "OBBY DE ESPERA  •  CHECKPOINT " .. tostring(player:GetAttribute("FZObbyCheckpoint") or 0)
    else
        lobbyHint.Text = ""
    end
    local winner = state:GetAttribute("WinnerId") or 0
    winBanner.Visible = winner > 0
    if winner > 0 then
        winBanner.Text = (winner == player.UserId and "🏆 BOOYAH! VOCÊ VENCEU" or "BOOYAH! " .. tostring(state:GetAttribute("WinnerName") or ""))
    end
    bridgeLabel.Text = "COBERTURAS " .. tostring(player:GetAttribute("FZBridges") or 0)
    if not isAlive then
        firing = false
        sprintHeld = false
        if aiming then setADS(false) end
        setSprint(false)
    end
    local hasOptic = gun ~= nil and gun.optic ~= nil
    for _, mark in ipairs(reticleElements) do
        mark.Visible = isAlive and not (aiming and hasOptic)
    end
    opticOverlay.Visible = isAlive and aiming and hasOptic
end
for _, attribute in ipairs({"Status", "Time", "Alive", "Stage", "ZoneX", "ZoneZ", "ZoneRadius", "NextZoneX", "NextZoneZ", "NextZoneRadius", "NextZoneVisible", "WinnerId", "WinnerName"}) do
    state:GetAttributeChangedSignal(attribute):Connect(updateHud)
end
for _, attribute in ipairs({"FZWeapon", "FZAmmo", "FZReserve", "FZReloading", "FZBoltCycling", "FZKills", "FZDeaths", "FZWins", "FZAlive", "FZBridges", "FZInLobby", "FZObbyCheckpoint", "FZArmor", "FZInjectors", "FZCollectibles", "FZUsingInjector"}) do
    player:GetAttributeChangedSignal(attribute):Connect(updateHud)
end
updateHud()
player:GetAttributeChangedSignal("FZWeapon"):Connect(function()
    if aiming then setADS(false) end
end)

-- Sons 3D emitidos a partir do ponto de disparo validado pelo servidor.
-- O efeito visual e o som nao compartilham o mesmo tempo de vida.
local AudioConfig = require(ReplicatedStorage:WaitForChild("FZ22_AudioConfig"))
local audibleShots = {}
local function playVerifiedGunSound(origin, index)
    local weapon = Catalog.Weapons[tonumber(index) or -1]
    if not weapon then return end
    local specific = AudioConfig.WeaponIds and tonumber(AudioConfig.WeaponIds[index]) or 0
    local soundFolder = ReplicatedStorage:FindFirstChild("FZ23_AudioIDs")
    local classValue = soundFolder and soundFolder:FindFirstChild(weapon.weaponClass)
    local editorId = classValue and classValue:IsA("IntValue") and classValue.Value or 0
    local classId = editorId > 0 and editorId
        or (AudioConfig.ClassIds and tonumber(AudioConfig.ClassIds[weapon.weaponClass]) or 0)
    local legacy = Catalog.AudioIds and tonumber(weapon.sniper and Catalog.AudioIds.Sniper or Catalog.AudioIds.Rifle) or 0
    local id = (specific and specific > 0 and specific)
        or (classId and classId > 0 and classId)
        or (legacy and legacy > 0 and legacy)
    if not id then
        if RunService:IsStudio() and not AudioConfig._FZ23Warned then
            AudioConfig._FZ23Warned = true
            warn("[FRAGMENT ZERO AUDIO] Sem IDs: configure ReplicatedStorage > FZ23_AudioIDs (SMG, ASSAULT, DMR, SNIPER, LMG). WAVs do ZIP nao sao reproduzidos sem upload.")
        end
        return
    end
    local host = Instance.new("Part")
    host.Name = "FZ22_EmissorDisparo3D"
    host.Size = Vector3.new(0.1, 0.1, 0.1)
    host.Anchored = true
    host.CanCollide = false
    host.CanTouch = false
    host.CanQuery = false
    host.Transparency = 1
    host.CFrame = CFrame.new(origin)
    host.Parent = Workspace
    local s = Instance.new("Sound")
    s.Name = "FZ22_Tiro_" .. tostring(index)
    s.SoundId = "rbxassetid://" .. tostring(math.floor(id))
    s.Volume = tonumber(AudioConfig.GunVolume) or 0.85
    s.RollOffMode = Enum.RollOffMode.InverseTapered
    s.RollOffMinDistance = weapon.sniper and 24 or 11
    s.RollOffMaxDistance = weapon.sniper and 580 or weapon.weaponClass == "SMG" and 245 or 410
    s.PlaybackSpeed = 1
    s.Parent = host
    s:Play()
    table.insert(audibleShots, host)
    if #audibleShots > 36 then
        local first = table.remove(audibleShots, 1)
        if first and first.Parent then first:Destroy() end
    end
    Debris:AddItem(host, 3.0)
end
muzzleRemote.OnClientEvent:Connect(function(origin, sniper, weaponId)
    if typeof(origin) ~= "Vector3" then return end
    local flash = Instance.new("Part")
    flash.Name = "ClarãoDeDisparo"
    flash.Shape = Enum.PartType.Ball
    flash.Size = Vector3.new(sniper and .55 or .28, sniper and .4 or .24, sniper and .45 or .28)
    flash.Color = Color3.fromRGB(255, 214, 116)
    flash.Material = Enum.Material.Neon
    flash.Anchored = true
    flash.CanCollide = false
    flash.CanTouch = false
    flash.CanQuery = false
    flash.CFrame = CFrame.new(origin)
    flash.Parent = Workspace
    -- Cartucho expelido perto de quem disparou (efeito local e leve).
    local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if myRoot and (myRoot.Position - origin).Magnitude < 7 then
        local casing = Instance.new("Part")
        casing.Name = "EstojoDeMunicao"
        casing.Shape = Enum.PartType.Cylinder
        casing.Size = Vector3.new(.10, .22, .10)
        casing.Color = Color3.fromRGB(180, 145, 82)
        casing.Material = Enum.Material.Metal
        casing.CanCollide = false
        casing.CanTouch = false
        casing.CanQuery = false
        casing.Massless = true
        casing.CFrame = CFrame.new(origin + myRoot.CFrame.RightVector * .55)
            * CFrame.Angles(math.rad(90), 0, 0)
        casing.Parent = Workspace
        casing.AssemblyLinearVelocity = myRoot.CFrame.RightVector * 11 + Vector3.new(0, 8, 0)
        casing.AssemblyAngularVelocity = Vector3.new(1, 10, 6)
        Debris:AddItem(casing, .85)
    end
    local light = Instance.new("PointLight")
    light.Color = Color3.fromRGB(255, 201, 117)
    light.Brightness = sniper and 2.2 or 1.3
    light.Range = sniper and 13 or 9
    light.Parent = flash
    task.delay(0.045, function() if light.Parent then light.Enabled = false end end)
    -- Som continua apos desaparecer o clarão (nao e cortado em 0.085s).
    playVerifiedGunSound(origin, weaponId)
    Debris:AddItem(flash, .085)
end)
local impactMarks = {}
local function placeBulletMark(point, normal, materialName)
    if typeof(normal) ~= "Vector3" or normal.Magnitude < 0.9 then return end
    local cam = Workspace.CurrentCamera
    if cam and (cam.CFrame.Position-point).Magnitude > 170 then return end
    local mark = Instance.new("Part")
    mark.Name = "FZMarcaDeBala"
    mark.Anchored = true
    mark.CanCollide = false
    mark.CanTouch = false
    mark.CanQuery = false
    mark.Material = Enum.Material.SmoothPlastic
    mark.Color = (materialName == "Metal" or materialName == "DiamondPlate")
        and Color3.fromRGB(35, 33, 30) or Color3.fromRGB(44, 42, 39)
    mark.Size = Vector3.new(0.18, 0.18, 0.02)
    mark.CFrame = CFrame.lookAt(point + normal.Unit * 0.017, point + normal.Unit)
    mark.Parent = Workspace
    table.insert(impactMarks, mark)
    if #impactMarks > 120 then
        local oldMark = table.remove(impactMarks, 1)
        if oldMark then oldMark:Destroy() end
    end
    Debris:AddItem(mark, 35)
end
traceRemote.OnClientEvent:Connect(function(origin, point, color, materialName, isSniper, surfaceNormal)
    if typeof(origin) ~= "Vector3" or typeof(point) ~= "Vector3" then return end
    local delta = point - origin
    local length = delta.Magnitude
    if length < 0.1 or length > 2200 then return end
    local direction = delta.Unit
    local near = (Workspace.CurrentCamera and (Workspace.CurrentCamera.CFrame.Position - origin).Magnitude) or 0
    -- Trail curto e sutil, nao um feixe neon de ponta a ponta.
    local trailLength = math.min(length, isSniper and 32 or 13)
    local finish = point
    local start = finish - direction * trailLength
    local tracer = Instance.new("Part")
    tracer.Name = "RastroProjetil"
    tracer.Anchored = true
    tracer.CanCollide = false
    tracer.CanTouch = false
    tracer.CanQuery = false
    tracer.Material = Enum.Material.SmoothPlastic
    tracer.Color = Color3.fromRGB(226, 199, 144)
    tracer.Transparency = 0.25
    tracer.Size = Vector3.new(isSniper and 0.07 or 0.035, isSniper and 0.07 or 0.035, trailLength)
    tracer.CFrame = CFrame.lookAt((start + finish)/2, finish)
    tracer.Parent = Workspace
    TweenService:Create(tracer, TweenInfo.new(0.095), {Transparency = 1}):Play()
    Debris:AddItem(tracer, 0.14)
    local whizId = Catalog.AudioIds and Catalog.AudioIds.Whiz or 0
    if typeof(whizId) == "number" and whizId > 0 and near > 20 then
        local camera = Workspace.CurrentCamera
        if camera then
            local relative = camera.CFrame.Position - origin
            local projection = math.clamp(relative:Dot(direction), 0, length)
            local closest = origin + direction * projection
            if (closest - camera.CFrame.Position).Magnitude < 16 then
                local sound = Instance.new("Sound")
                sound.SoundId = "rbxassetid://" .. tostring(whizId)
                sound.Volume = 0.6
                sound.Parent = camera
                sound:Play()
                Debris:AddItem(sound, 2)
            end
        end
    end
    if materialName ~= "Air" then
        if surfaceNormal then placeBulletMark(point, surfaceNormal, materialName) end
        local dirt = materialName == "Grass" or materialName == "Ground" or materialName == "Sand" or materialName == "LeafyGrass"
        local metal = materialName == "Metal" or materialName == "DiamondPlate" or materialName == "CorrodedMetal"
        local impactColor = metal and Color3.fromRGB(255, 206, 116) or dirt and Color3.fromRGB(126, 118, 89) or Color3.fromRGB(173, 178, 179)
        if metal then
            local impactId = Catalog.AudioIds and Catalog.AudioIds.ImpactMetal or 0
            if typeof(impactId) == "number" and impactId > 0 then
                local impactAudio = Instance.new("Sound")
                impactAudio.SoundId = "rbxassetid://" .. tostring(impactId)
                impactAudio.Volume = .48
                impactAudio.RollOffMaxDistance = 135
                -- Audio pontual: emissao a partir do ponto de impacto.
                local emitter = Instance.new("Part")
                emitter.Name = "AudioDoImpacto"
                emitter.Size = Vector3.new(.2,.2,.2)
                emitter.Anchored = true
                emitter.Transparency = 1
                emitter.CanCollide = false
                emitter.CanTouch = false
                emitter.CanQuery = false
                emitter.CFrame = CFrame.new(point)
                emitter.Parent = Workspace
                impactAudio.Parent = emitter
                impactAudio:Play()
                Debris:AddItem(emitter, 2)
            end
        end
        local impact = Instance.new("Part")
        impact.Name = metal and "FaiscaDeImpacto" or "PoeiraDeImpacto"
        impact.Shape = Enum.PartType.Ball
        impact.Size = Vector3.new(.18,.18,.18)
        impact.Color = impactColor
        impact.Material = metal and Enum.Material.Neon or Enum.Material.SmoothPlastic
        impact.Transparency = .15
        impact.Anchored = true
        impact.CanCollide = false
        impact.CanTouch = false
        impact.CanQuery = false
        impact.CFrame = CFrame.new(point)
        impact.Parent = Workspace
        TweenService:Create(impact, TweenInfo.new(.20), {Size = Vector3.new(.55,.55,.55), Transparency = 1}):Play()
        Debris:AddItem(impact,.26)
    end
end)

-- Explosao visual local. O dano real ja foi aplicado pelo servidor.
grenadeFXRemote.OnClientEvent:Connect(function(kind, position, radius)
    if typeof(position) ~= "Vector3" or (kind ~= "frag" and kind ~= "smoke") then return end
    if kind == "smoke" then return end  -- fumaca replicada pelo ParticleEmitter do servidor
    local shell = Instance.new("Part")
    shell.Name = "FZExplosaoVisual"
    shell.Shape = Enum.PartType.Ball
    shell.Size = Vector3.new(2.4, 2.4, 2.4)
    shell.Position = position
    shell.Anchored = true
    shell.CanCollide = false
    shell.CanQuery = false
    shell.CanTouch = false
    shell.Material = Enum.Material.Neon
    shell.Color = Color3.fromRGB(255, 185, 101)
    shell.Transparency = .24
    shell.Parent = Workspace
    local light = Instance.new("PointLight")
    light.Color = shell.Color
    light.Brightness = 5
    light.Range = 25
    light.Parent = shell
    TweenService:Create(shell, TweenInfo.new(.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(15, 15, 15), Transparency = 1,
    }):Play()
    Debris:AddItem(shell, .3)
end)

-- Indicador de dano: o servidor confirma o acerto.
local hitMarker = label("AcertoConfirmado", UDim2.new(0.5, -70, 0.5, 28), UDim2.fromOffset(140, 36),
    "", 17, Color3.fromRGB(255, 255, 255), Enum.TextXAlignment.Center, screen)
hitMarker.ZIndex = 18
local lastHitMark = 0
hitMarkerRemote.OnClientEvent:Connect(function(isHeadshot, damage)
    if typeof(damage) ~= "number" or typeof(isHeadshot) ~= "boolean" then return end
    lastHitMark += 1
    local markerId = lastHitMark
    hitMarker.Text = isHeadshot and ("✕ HEADSHOT +" .. tostring(damage)) or ("✕ +" .. tostring(damage))
    hitMarker.TextColor3 = isHeadshot and Color3.fromRGB(255, 207, 93) or Color3.fromRGB(242, 247, 252)
    hitMarker.TextTransparency = 0
    task.delay(.40, function()
        if hitMarker.Parent and markerId == lastHitMark then
            TweenService:Create(hitMarker, TweenInfo.new(.16), {TextTransparency=1}):Play()
        end
    end)
end)

-- Reticulo varia com movimento e rajada. O servidor calcula a dispersao real.
RunService:BindToRenderStep("FZReticuloDinamico", Enum.RenderPriority.Camera.Value + 2, function(dt)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local speed = 0
    if root then
        local velocity = root.AssemblyLinearVelocity
        speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
    end
    local gun = GUNS[player:GetAttribute("FZWeapon") or 0]
    local burst = math.max(0, 1 - (os.clock() - lastLocalShot) / 0.46)
    local opening = 11 + (speed > 6 and (sprintRequested and 14 or 6) or 0) + burst * (gun and gun.sniper and 14 or 6)
    if aiming then opening = 6 end
    local offsets = {
        UDim2.new(0.5, -opening, 0.5, 0),
        UDim2.new(0.5, opening, 0.5, 0),
        UDim2.new(0.5, 0, 0.5, -opening),
        UDim2.new(0.5, 0, 0.5, opening),
    }
    for i = 2, 5 do
        reticleElements[i].Position = offsets[i - 1]
    end
end)

-- Oscilacao leve de mira optica, com estabilizacao temporaria via Shift.
RunService:BindToRenderStep("FZSniperBreathing", Enum.RenderPriority.Camera.Value + 1, function(dt)
    local now = os.clock()
    local delta = math.clamp(now - breathLast, 0, 0.1)
    breathLast = now
    if holdingBreath and aiming and breathRemaining > 0 then
        breathRemaining = math.max(0, breathRemaining - delta)
    else
        breathRemaining = math.min(3, breathRemaining + delta * .5)
    end
    local gun = GUNS[player:GetAttribute("FZWeapon") or 0]
    if aiming and gun and gun.sniper and Workspace.CurrentCamera then
        local stabilized = holdingBreath and breathRemaining > 0
        local amplitude = stabilized and 0.008 or 0.065
        local sway = math.sin(now*1.7) * amplitude
        Workspace.CurrentCamera.CFrame = Workspace.CurrentCamera.CFrame * CFrame.Angles(math.rad(sway), math.rad(math.sin(now*.92)*amplitude*.65), 0)
    end
end)

task.spawn(function()
    while screen.Parent do
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        healthLabel.Text = "VIDA " .. tostring(humanoid and math.max(0, math.floor(humanoid.Health)) or 0)
        local root = character and character:FindFirstChild("HumanoidRootPart")
        selfMarker.Visible = root ~= nil
        if root then selfMarker.Position = mapPos(root.Position.X, root.Position.Z) end
        task.wait(0.2)
    end
end)
