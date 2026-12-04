-- FRAGMENT ZERO v1.8 | QUEBRA DE VIDRO AUTORITATIVA
-- Apenas janelas dos edificios no FZLandscape; nenhuma mudanca em armas/dano.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AudioConfig = require(ReplicatedStorage:WaitForChild("FZ22_AudioConfig"))
local landscape = Workspace:WaitForChild("FZLandscape")
local random = Random.new()
local Windows = {}
local shattered = {}

local function isWindow(part)
    if not part or not part:IsA("BasePart") then return false end
    if not part:IsDescendantOf(landscape) then return false end
    return part.Name:match("^FZJanelaVidro_%d+$") ~= nil
        or part.Name == "VitrineSuperior"
end

-- Somente disparos calculados pelo servidor podem chamar esta funcao.
function Windows.BreakOnHit(part, impactPosition)
    if not isWindow(part) then return false end
    if part:GetAttribute("FZ18_Shattered") == true then return false end
    shattered[part] = part.Transparency
    part:SetAttribute("FZ18_Shattered", true)
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.Transparency = 1
    -- Som espacial no local de quebra; a janela continua como hospedeiro invisivel.
    local audioFolder = ReplicatedStorage:FindFirstChild("FZ23_AudioIDs")
    local glassValue = audioFolder and audioFolder:FindFirstChild("VIDRO")
    local manualId = glassValue and glassValue:IsA("IntValue") and glassValue.Value or 0
    local glassId = manualId > 0 and manualId or (tonumber(AudioConfig.GlassBreakId) or 0)
    if glassId > 0 then
        local sound = Instance.new("Sound")
        sound.Name = "FZ22_VidroQuebrando"
        sound.SoundId = "rbxassetid://" .. tostring(math.floor(glassId))
        sound.Volume = tonumber(AudioConfig.GlassVolume) or 0.85
        sound.RollOffMode = Enum.RollOffMode.InverseTapered
        sound.RollOffMinDistance = 8
        sound.RollOffMaxDistance = 155
        sound.Parent = part
        sound:Play()
        Debris:AddItem(sound, 3)
    end
    local point = (typeof(impactPosition)=="Vector3") and impactPosition or part.Position
    local basis = part.CFrame
    for i = 1, 4 do
        local shard = Instance.new("WedgePart")
        shard.Name = "FZ18_CacoTemporario"
        shard.Size = Vector3.new(random:NextNumber(0.18,0.58),random:NextNumber(0.3,0.85),0.10)
        shard.Material = Enum.Material.Glass
        shard.Color = part.Color
        shard.Transparency = 0.30
        shard.Anchored = true
        shard.CanCollide = false
        shard.CanTouch = false
        shard.CanQuery = false
        shard.CastShadow = false
        shard.CFrame = CFrame.new(point) * CFrame.Angles(0,random:NextNumber(-3,3),random:NextNumber(-2,2))
        shard.Parent = Workspace
        local v = basis.RightVector*random:NextNumber(-2.2,2.2)
            + basis.UpVector*random:NextNumber(-1.8,0.6)
            + basis.LookVector*random:NextNumber(-1.1,1.1)
        TweenService:Create(shard,TweenInfo.new(0.55,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
            CFrame=shard.CFrame + v, Transparency=1,
        }):Play()
        Debris:AddItem(shard,0.65)
    end
    return true
end

-- No inicio de cada nova rodada, todos os vidros voltam a sua forma original.
function Windows.RestoreAll()
    for part, originalTransparency in pairs(shattered) do
        if part.Parent then
            part.Transparency = originalTransparency
            part.CanQuery = true
            part.CanCollide = true
            part.CanTouch = false
            part:SetAttribute("FZ18_Shattered", false)
        end
        shattered[part] = nil
    end
end
return Windows
