-- FRAGMENT ZERO v1.9 | CONTROLE MANUAL DE PORTAS
-- Somente o servidor altera CFrame, colisao e estado da porta.
-- O jogador pressiona E para abrir e E novamente para fechar.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local DoorService = {}
local resets = {}
local initialized = false

local DURATION = 0.50
local MAX_DISTANCE = 12

local function setupEntrance(doorModel)
    local left = doorModel:FindFirstChild("FZPortaEsquerda")
    local right = doorModel:FindFirstChild("FZPortaDireita")
    local host = doorModel:FindFirstChild("FZ19_PontoDeInteracao")
    local prompt = host and host:FindFirstChildOfClass("ProximityPrompt")
    if not (left and right and host and prompt) then
        warn("FZ19: entrada incompleta em " .. doorModel:GetFullName())
        return
    end

    local leftClosed, rightClosed = left.CFrame, right.CFrame
    local leftHinge = leftClosed * CFrame.new(-2.08, 0, 0)
    local rightHinge = rightClosed * CFrame.new(2.08, 0, 0)
    local leftOpen = leftHinge * CFrame.Angles(0, math.rad(-102), 0) * CFrame.new(2.08, 0, 0)
    local rightOpen = rightHinge * CFrame.Angles(0, math.rad(102), 0) * CFrame.new(-2.08, 0, 0)
    local middle = (left.Position + right.Position) * 0.5
    local doorFrame = CFrame.new(middle) * leftClosed.Rotation

    local isOpen = false
    local busy = false
    local serial = 0
    local tweenLeft, tweenRight

    local function passageOccupied()
        for _, player in ipairs(Players:GetPlayers()) do
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local rootPart = character and character:FindFirstChild("HumanoidRootPart")
            if humanoid and humanoid.Health > 0 and rootPart then
                local localPosition = doorFrame:PointToObjectSpace(rootPart.Position)
                if math.abs(localPosition.X) < 4.65
                    and math.abs(localPosition.Y) < 6.8
                    and math.abs(localPosition.Z) < 2.2 then
                    return true
                end
            end
        end
        return false
    end

    local function cancelTweens()
        if tweenLeft then tweenLeft:Cancel(); tweenLeft = nil end
        if tweenRight then tweenRight:Cancel(); tweenRight = nil end
    end

    local function displayState()
        doorModel:SetAttribute("FZOpen", isOpen)
        prompt.ActionText = isOpen and "FECHAR PORTA" or "ABRIR PORTA"
        prompt.Enabled = not busy
    end

    local function reset()
        serial += 1
        cancelTweens()
        isOpen = false
        busy = false
        left.CFrame = leftClosed
        right.CFrame = rightClosed
        left.CanCollide = true
        right.CanCollide = true
        displayState()
    end

    local function animateTo(targetOpen)
        if busy or not doorModel.Parent then return end
        if not targetOpen and passageOccupied() then return end
        busy = true
        serial += 1
        local mySerial = serial
        displayState()
        -- Folhas livres de colisao durante o movimento: evita prender o jogador.
        left.CanCollide = false
        right.CanCollide = false
        local goalLeft = targetOpen and leftOpen or leftClosed
        local goalRight = targetOpen and rightOpen or rightClosed
        local timing = TweenInfo.new(DURATION, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
        tweenLeft = TweenService:Create(left, timing, {CFrame = goalLeft})
        tweenRight = TweenService:Create(right, timing, {CFrame = goalRight})
        tweenLeft:Play()
        tweenRight:Play()
        tweenLeft.Completed:Wait()
        if mySerial ~= serial or not doorModel.Parent then return end
        tweenLeft, tweenRight = nil, nil
        if not targetOpen and passageOccupied() then
            -- Alguem entrou na passagem durante o fechamento.
            -- Reabrir sem ativar colisao para nao prender personagens.
            left.CFrame = leftOpen
            right.CFrame = rightOpen
            targetOpen = true
        end
        isOpen = targetOpen
        left.CanCollide = not targetOpen
        right.CanCollide = not targetOpen
        busy = false
        displayState()
    end

    prompt.Triggered:Connect(function(player)
        if busy or player.Parent ~= Players then return end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not (humanoid and humanoid.Health > 0 and rootPart) then return end
        if (rootPart.Position - host.Position).Magnitude > MAX_DISTANCE then return end
        task.spawn(animateTo, not isOpen)
    end)
    reset()
    table.insert(resets, reset)
end

function DoorService.Setup(world)
    if initialized then return end
    initialized = true
    for _, node in ipairs(world:GetDescendants()) do
        if node:IsA("Model") and node.Name == "FZPortaDupla" then
            setupEntrance(node)
        end
    end
end

function DoorService.ResetAll()
    for _, reset in ipairs(resets) do
        reset()
    end
end

return DoorService
