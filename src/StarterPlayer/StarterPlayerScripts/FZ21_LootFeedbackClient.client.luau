-- FRAGMENT ZERO v2.1: feedback para coleta de loot. Somente interface.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "FZ21_LootFeedback"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 130
gui.Parent = player:WaitForChild("PlayerGui")
local msg = Instance.new("TextLabel")
msg.Name = "MensagemDeColeta"
msg.AnchorPoint = Vector2.new(0.5, 1)
msg.Position = UDim2.fromScale(0.5, 0.86)
msg.Size = UDim2.new(0.80, 0, 0, 40)
msg.BackgroundColor3 = Color3.fromRGB(14, 20, 30)
msg.BackgroundTransparency = 1
msg.BorderSizePixel = 0
msg.TextColor3 = Color3.fromRGB(243, 249, 255)
msg.TextSize = 17
msg.Font = Enum.Font.GothamBold
msg.TextTransparency = 1
msg.Visible = false
msg.ZIndex = 15
msg.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = msg
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(75, 130, 165)
stroke.Thickness = 1
stroke.Transparency = 0.6
stroke.Parent = msg
local serial = 0
local activeTween
player:GetAttributeChangedSignal("FZPickupSeq"):Connect(function()
    local text = player:GetAttribute("FZPickupNotice")
    if type(text) ~= "string" or text == "" then return end
    serial += 1
    local mine = serial
    if activeTween then activeTween:Cancel() end
    msg.Text = text
    msg.Visible = true
    msg.TextTransparency = 0
    msg.BackgroundTransparency = 0.20
    task.delay(1.85, function()
        if mine ~= serial or not msg.Parent then return end
        activeTween = TweenService:Create(msg, TweenInfo.new(0.35), {
            TextTransparency = 1, BackgroundTransparency = 1
        })
        activeTween:Play()
        activeTween.Completed:Wait()
        if mine == serial then msg.Visible = false end
    end)
end)
