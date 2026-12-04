-- FRAGMENT ZERO v2.0 | Interface de salto e paraquedas PC / celular.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("FZRemotes"):WaitForChild("FZ20_FlightAction")
local impact = ReplicatedStorage:WaitForChild("FZRemotes"):WaitForChild("FZ20_ImpactFX")
local guiParent = player:WaitForChild("PlayerGui")
local old = guiParent:FindFirstChild("FZ20_ParaquedasHUD")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "FZ20_ParaquedasHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 90
gui.Parent = guiParent

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 115)
panel.Size = UDim2.fromOffset(400, 116)
panel.BackgroundColor3 = Color3.fromRGB(12, 23, 38)
panel.BackgroundTransparency = 0.13
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = panel
local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(74, 199, 227)
outline.Thickness = 2
outline.Transparency = 0.25
outline.Parent = panel
local function text(name, y, size, color)
    local obj = Instance.new("TextLabel")
    obj.Name = name
    obj.Position = UDim2.fromOffset(9, y)
    obj.Size = UDim2.new(1, -18, 0, size + 9)
    obj.BackgroundTransparency = 1
    obj.Font = Enum.Font.GothamBold
    obj.TextSize = size
    obj.TextColor3 = color
    obj.TextXAlignment = Enum.TextXAlignment.Center
    obj.Text = ""
    obj.Parent = panel
    return obj
end
local title = text("Titulo", 5, 18, Color3.fromRGB(132, 236, 246))
local desc = text("Instrucao", 36, 14, Color3.fromRGB(238, 245, 249))
local altitude = text("Altitude", 66, 17, Color3.fromRGB(255, 198, 103))
local warning = text("Aviso", 92, 12, Color3.fromRGB(250, 106, 92))

local action = Instance.new("TextButton")
action.Name = "AcaoSaltoParaquedas"
action.AnchorPoint = Vector2.new(0.5, 1)
action.Position = UDim2.new(0.5, 0, 1, -116)
action.Size = UDim2.fromOffset(270, 58)
action.BackgroundColor3 = Color3.fromRGB(20, 137, 171)
action.Font = Enum.Font.GothamBold
action.TextSize = 20
action.TextColor3 = Color3.fromRGB(255, 255, 255)
action.Text = ""
action.Visible = false
action.Parent = gui
local rounded = Instance.new("UICorner")
rounded.CornerRadius = UDim.new(0, 12)
rounded.Parent = action

local flash = Instance.new("Frame")
flash.BackgroundColor3 = Color3.fromRGB(174, 23, 24)
flash.BackgroundTransparency = 1
flash.Size = UDim2.fromScale(1,1)
flash.Visible = false
flash.ZIndex = 100
flash.Parent = gui

local function phase()
    return player:GetAttribute("FZFlightPhase") or ""
end
local lastSent = -1
local function requestAction()
    local mode = phase()
    local now = os.clock()
    if now - lastSent < .3 then return end
    if mode == "PLANE" then
        lastSent = now
        remote:FireServer("JUMP")
    elseif mode == "FREEFALL" then
        lastSent = now
        remote:FireServer("DEPLOY")
    end
end
action.Activated:Connect(requestAction)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.F then
        if phase() == "PLANE" or phase() == "FREEFALL" then
            requestAction()
        end
    end
end)

local function altitudeAboveSurface()
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return 0 end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local excludes = {character}
    local plane = Workspace:FindFirstChild("FZ20_AviaoEmMovimento")
    if plane then table.insert(excludes, plane) end
    params.FilterDescendantsInstances = excludes
    params.RespectCanCollide = true
    local hit = Workspace:Raycast(root.Position, Vector3.new(0, -1600, 0), params)
    return math.floor(hit and root.Position.Y - hit.Position.Y or root.Position.Y)
end

-- Camêra externa acompanhando o avião. Sem isso o passageiro vê o interior
-- da fuselagem e não percebe o deslocamento sobre o mapa.
local planeCameraActive = false
local frameAccumulator = 0
RunService.RenderStepped:Connect(function(dt)
    local mode = phase()
    local camera = Workspace.CurrentCamera
    if mode == "PLANE" then
        local plane = Workspace:FindFirstChild("FZ20_AviaoEmMovimento")
        if plane and camera then
            if not planeCameraActive then
                planeCameraActive = true
                camera.CameraType = Enum.CameraType.Scriptable
            end
            local pivot = plane:GetPivot()
            local eye = (pivot * CFrame.new(72, 39, 118)).Position
            local look = (pivot * CFrame.new(0, 2, -8)).Position
            camera.CFrame = CFrame.lookAt(eye, look)
            camera.Focus = CFrame.new(look)
        end
    elseif planeCameraActive and camera then
        planeCameraActive = false
        camera.CameraType = Enum.CameraType.Custom
        local char = player.Character
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        if humanoid then camera.CameraSubject = humanoid end
    end
    frameAccumulator += dt
    if frameAccumulator < 0.12 then return end
    frameAccumulator = 0
    local mode = phase()
    local visible = mode == "PLANE" or mode == "FREEFALL" or mode == "CHUTE"
    panel.Visible = visible
    action.Visible = mode == "PLANE" or mode == "FREEFALL"
    if not visible then return end
    if mode == "PLANE" then
        title.Text = "AVIAO EM MOVIMENTO"
        desc.Text = "ESCOLHA ONDE SALTAR"
        action.Text = "SALTAR  [ ESPACO / F ]"
    elseif mode == "FREEFALL" then
        title.Text = "QUEDA LIVRE"
        desc.Text = "ABRA O PARAQUEDAS ANTES DO SOLO"
        action.Text = "ABRIR PARAQUEDAS  [ F ]"
    else
        title.Text = "PARAQUEDAS ABERTO"
        desc.Text = "CONTROLE A DIRECAO E POUSO"
    end
    local h = altitudeAboveSurface()
    altitude.Text = "ALTITUDE: " .. tostring(math.max(0, h)) .. " studs"
    local msg = player:GetAttribute("FZFlightWarning") or ""
    if mode == "FREEFALL" and h < 90 then msg = "PERIGO: ABRA O PARAQUEDAS!" end
    warning.Text = msg
end)

impact.OnClientEvent:Connect(function(effect)
    if effect ~= "IMPACT" then return end
    flash.BackgroundTransparency = .66
    flash.Visible = true
    local camera = Workspace.CurrentCamera
    if camera then
        local original = camera.FieldOfView
        camera.FieldOfView = math.max(35, original - 8)
        task.delay(.35, function()
            if camera and camera.Parent then camera.FieldOfView = original end
        end)
    end
    TweenService:Create(flash, TweenInfo.new(.55), {BackgroundTransparency = 1}):Play()
    task.delay(.65, function() flash.Visible = false end)
end)
