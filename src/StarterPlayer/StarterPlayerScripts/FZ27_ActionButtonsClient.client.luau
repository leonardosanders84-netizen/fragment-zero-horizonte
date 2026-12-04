-- FRAGMENT ZERO v2.7 | Botoes de VIDA e GRANADA para PC
-- Apenas interface. O servidor continua validando cura, inventario e lancamentos.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- No celular os botoes TouchHeal e TouchFrag ja existem no HUD original.
-- Evitar controles duplicados e manter o posicionamento mobile da v2.6.
if UserInputService.TouchEnabled then
    return
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("FZRemotes")
local healRemote = remotes:WaitForChild("UseInjector")
local throwRemote = remotes:WaitForChild("ThrowGrenade")

local previous = playerGui:FindFirstChild("FZ27QuickActions")
if previous then previous:Destroy() end

local screen = Instance.new("ScreenGui")
screen.Name = "FZ27QuickActions"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 35
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = playerGui

local tray = Instance.new("Frame")
tray.Name = "AcoesRapidas"
tray.AnchorPoint = Vector2.new(1, 1)
tray.Position = UDim2.new(1, -14, 1, -14)
tray.Size = UDim2.fromOffset(194, 48)
tray.BackgroundTransparency = 1
tray.Parent = screen

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 8)
layout.Parent = tray

local function makeButton(name, order, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.LayoutOrder = order
    button.Size = UDim2.fromOffset(93, 48)
    button.BackgroundColor3 = color
    button.BackgroundTransparency = .12
    button.AutoButtonColor = true
    button.Font = Enum.Font.GothamBold
    button.TextColor3 = Color3.fromRGB(245, 250, 255)
    button.TextSize = 12
    button.TextWrapped = true
    button.Parent = tray

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = button
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(190, 210, 225)
    stroke.Thickness = 1.0
    stroke.Transparency = .35
    stroke.Parent = button
    return button
end

local healButton = makeButton("InjetorVida", 1, Color3.fromRGB(34, 125, 82))
local fragButton = makeButton("GranadaFrag", 2, Color3.fromRGB(156, 90, 49))
local lastHealPress = 0
local lastFragPress = 0

local function getHumanoid()
    local char = player.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function refresh()
    local alive = player:GetAttribute("FZAlive") == true
    local inLobby = player:GetAttribute("FZInLobby") == true
    tray.Visible = alive and not inLobby

    local injections = math.max(0, math.floor(player:GetAttribute("FZInjectors") or 0))
    local grenades = math.max(0, math.floor(player:GetAttribute("FZFrags") or 0))
    local healing = player:GetAttribute("FZUsingInjector") == true
    local humanoid = getHumanoid()
    local canHeal = alive and not inLobby and injections > 0 and not healing
        and humanoid ~= nil and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth
    local canFrag = alive and not inLobby and grenades > 0

    healButton.Text = healing and "CURANDO..." or ("VIDA  " .. tostring(injections) .. "
[H]")
    fragButton.Text = "GRANADA  " .. tostring(grenades) .. "
[G]"
    healButton.Active = canHeal
    fragButton.Active = canFrag
    healButton.AutoButtonColor = canHeal
    fragButton.AutoButtonColor = canFrag
    healButton.BackgroundTransparency = canHeal and .12 or .65
    fragButton.BackgroundTransparency = canFrag and .12 or .65
end

healButton.Activated:Connect(function()
    if not healButton.Active then return end
    local now = os.clock()
    if now - lastHealPress < .35 then return end
    lastHealPress = now
    healRemote:FireServer()
end)

fragButton.Activated:Connect(function()
    if not fragButton.Active then return end
    local now = os.clock()
    if now - lastFragPress < .3 then return end
    local camera = Workspace.CurrentCamera
    if not camera then return end
    lastFragPress = now
    throwRemote:FireServer("frag", camera.CFrame.LookVector)
end)

for _, name in ipairs({"FZAlive", "FZInLobby", "FZInjectors", "FZFrags", "FZUsingInjector"}) do
    player:GetAttributeChangedSignal(name):Connect(refresh)
end

local healthChangedConnection
local function onCharacter(character)
    if healthChangedConnection then
        healthChangedConnection:Disconnect()
        healthChangedConnection = nil
    end
    local humanoid = character:WaitForChild("Humanoid", 10)
    if humanoid then
        healthChangedConnection = humanoid.HealthChanged:Connect(refresh)
    end
    refresh()
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
    task.defer(onCharacter, player.Character)
end
refresh()
