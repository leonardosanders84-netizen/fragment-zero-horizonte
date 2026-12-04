-- FZ v1.6 PRESERVADA | Visual-only LocalScript; no combat or movement writes.
-- Atmosphere is local to the player's view; GUI has LOW FX mode.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local state = ReplicatedStorage:WaitForChild("FZState")
local audioConfig = require(ReplicatedStorage:WaitForChild("FZ16_AudioConfig"))
local originalAtmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local colorGrade = Instance.new("ColorCorrectionEffect")
colorGrade.Name = "FZ16_BiomeAndWeather_Local"
colorGrade.Enabled = true
colorGrade.Parent = Lighting

local PRESETS = {
    ensolarado = {brightness=2.4, density=0.22, haze=1.20, contrast=0.06, saturation=0.01, tint=Color3.fromRGB(255,247,231), rain=0, wind=2.5},
    nublado = {brightness=1.85, density=0.29, haze=1.75, contrast=0.02, saturation=-0.08, tint=Color3.fromRGB(223,233,246), rain=0, wind=4},
    chuvoso = {brightness=1.62, density=0.35, haze=2.10, contrast=0.01, saturation=-0.10, tint=Color3.fromRGB(211,226,242), rain=115, wind=6},
    neblina = {brightness=1.68, density=0.44, haze=2.65, contrast=0.01, saturation=-0.13, tint=Color3.fromRGB(228,235,244), rain=0, wind=1.8},
}
local BIOMES = {
    {key="floresta", x=-1040, z=1050, tint=Color3.fromRGB(181,205,172), fog=0.040, haze=0.55, particles=4},
    {key="urbana", x=0, z=0, tint=Color3.fromRGB(217,218,210), fog=0.000, haze=0.08, particles=2},
    {key="costa", x=1070, z=1040, tint=Color3.fromRGB(241,232,216), fog=-0.065, haze=-0.55, particles=1},
    {key="arida", x=1060, z=-1030, tint=Color3.fromRGB(237,207,168), fog=-0.025, haze=0.33, particles=3},
    {key="montanha", x=-1050, z=-1020, tint=Color3.fromRGB(200,219,238), fog=0.060, haze=0.60, particles=1},
}

local soundTracks = {}
for _, key in ipairs({"floresta", "urbana", "costa", "arida", "montanha", "chuva", "trovao"}) do
    local id = audioConfig[key]
    if typeof(id) == "string" and string.match(id, "^rbxassetid://%d+$") then
        local sound = Instance.new("Sound")
        sound.Name = "FZ16_Ambient_" .. key
        sound.SoundId = id
        sound.Looped = key ~= "trovao"
        sound.Volume = 0
        sound.Parent = SoundService
        sound:Play()
        soundTracks[key] = sound
    end
end

local climate = "ensolarado"
local lowFX = false
local activeTweens = {}
local lastWeather = ""
local lastBiome = ""
local lastDensity = -1
local lastNight = -1
local lastTime = os.clock()

local gui = Instance.new("ScreenGui")
gui.Name = "FZ16_QualityOptions"
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.Parent = player:WaitForChild("PlayerGui")
local button = Instance.new("TextButton")
button.Name = "AlternarEfeitos"
button.AnchorPoint = Vector2.new(1, 0)
button.Position = UDim2.new(1, -14, 0, 12)
button.Size = UDim2.fromOffset(74, 29)
button.BackgroundColor3 = Color3.fromRGB(23, 29, 40)
button.BackgroundTransparency = 0.19
button.TextColor3 = Color3.new(1, 1, 1)
button.TextStrokeTransparency = 0.48
button.TextScaled = false
button.TextSize = 13
button.Font = Enum.Font.GothamBold
button.Text = "FX ALTO"
button.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 7)
corner.Parent = button

button.Activated:Connect(function()
    lowFX = not lowFX
    button.Text = lowFX and "FX BAIXO" or "FX ALTO"
    lastWeather = ""
end)

local weatherPart = Instance.new("Part")
weatherPart.Name = "FZ16_LocalParticles"
weatherPart.Anchored = true
weatherPart.CanCollide = false
weatherPart.CanQuery = false
weatherPart.CanTouch = false
weatherPart.CastShadow = false
weatherPart.Transparency = 1
weatherPart.Size = Vector3.new(56, 0.5, 56)
weatherPart.Parent = Workspace

local rain = Instance.new("ParticleEmitter")
rain.Name = "FZ16_Chuva"
rain.Enabled = true
rain.Shape = Enum.ParticleEmitterShape.Box
rain.EmissionDirection = Enum.NormalId.Bottom
rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
rain.Size = NumberSequence.new(0.085)
rain.Transparency = NumberSequence.new(0.23)
rain.Color = ColorSequence.new(Color3.fromRGB(210, 224, 244))
rain.Speed = NumberRange.new(58, 76)
rain.Lifetime = NumberRange.new(0.5, 0.76)
rain.Rate = 0
rain.Acceleration = Vector3.new(-3, -12, 0)
rain.LightEmission = 0.05
rain.Parent = weatherPart

local airborne = Instance.new("ParticleEmitter")
airborne.Name = "FZ16_AmbientAir"
airborne.Enabled = true
airborne.Shape = Enum.ParticleEmitterShape.Box
airborne.Texture = "rbxasset://textures/particles/smoke_main.dds"
airborne.Size = NumberSequence.new(0.17)
airborne.Transparency = NumberSequence.new(0.75)
airborne.Speed = NumberRange.new(0.4, 1.6)
airborne.Lifetime = NumberRange.new(2, 4)
airborne.Rate = 0
airborne.EmissionDirection = Enum.NormalId.Top
airborne.Acceleration = Vector3.new(1, 0.2, 0)
airborne.LightEmission = 0.04
airborne.Parent = weatherPart

local function blend(a, b, alpha)
    return a + (b - a) * alpha
end
local function sampleBiomes(position)
    local weights = {}
    local total = 0
    local dominant = BIOMES[1]
    local maxWeight = 0
    for index, biome in ipairs(BIOMES) do
        local dx = position.X - biome.x
        local dz = position.Z - biome.z
        local distance = math.sqrt(dx * dx + dz * dz)
        local weight = 1 / (1 + (distance / 560) ^ 5)
        weights[index] = weight
        total += weight
        if weight > maxWeight then
            maxWeight = weight
            dominant = biome
        end
    end
    -- Color3 nao implementa multiplicacao/soma por operadores no Luau.
    -- Misture os canais RGB numericos e construa o Color3 apenas no fim.
    local red, green, blue = 0, 0, 0
    local fog = 0
    local haze = 0
    for i, biome in ipairs(BIOMES) do
        local w = weights[i] / total
        red += biome.tint.R * w
        green += biome.tint.G * w
        blue += biome.tint.B * w
        fog += biome.fog * w
        haze += biome.haze * w
    end
    local tint = Color3.new(red, green, blue)
    return dominant, tint, fog, haze
end

local function animate(object, properties, seconds)
    local previous = activeTweens[object]
    if previous then previous:Cancel() end
    local tween = TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), properties)
    activeTweens[object] = tween
    tween:Play()
end

local function refresh(position, instant)
    local request = state:GetAttribute("FZ16_Clima")
    climate = PRESETS[request] and request or "ensolarado"
    local preset = PRESETS[climate]
    local biome, biomeTint, biomeFog, biomeHaze = sampleBiomes(position)
    local altitude = math.clamp((position.Y - 30) / 180, 0, 1)
    local mountainFactor = (biome.key == "montanha") and altitude or 0
    local dayClock = Lighting.ClockTime
    local night = (dayClock > 19.2 or dayClock < 6) and 0.65 or 1
    local density = math.clamp(preset.density + biomeFog + mountainFactor * ((climate == "neblina") and 0.12 or 0.03), 0.12, 0.65)
    local haze = math.clamp(preset.haze + biomeHaze + mountainFactor * 0.7, 0.1, 4.3)
    local changed = climate ~= lastWeather or biome.key ~= lastBiome or math.abs(density-lastDensity) > 0.025 or lastNight ~= night or instant
    rain.Rate = climate == "chuvoso" and (lowFX and 32 or preset.rain) or 0
    rain.Speed = NumberRange.new(60, 73)
    airborne.Rate = lowFX and 0 or (climate == "chuvoso" and 1 or biome.particles)
    airborne.Color = ColorSequence.new(biomeTint)
    if changed then
        lastWeather = climate
        lastBiome = biome.key
        lastDensity = density
        lastNight = night
        local duration = instant and 0.1 or 3.0
        animate(Lighting, {
            Brightness = preset.brightness * night,
            OutdoorAmbient = Color3.fromRGB(127, 137, 150):Lerp(biomeTint, 0.24),
        }, duration)
        if originalAtmosphere then
            animate(originalAtmosphere, {
                Density = lowFX and math.min(density, 0.31) or density,
                Haze = lowFX and haze * 0.7 or haze,
                Color = Color3.fromRGB(214, 226, 239):Lerp(biomeTint, 0.25),
            }, duration)
        end
        animate(colorGrade, {
            TintColor = preset.tint:Lerp(biomeTint, 0.31),
            Contrast = preset.contrast,
            Saturation = preset.saturation,
            Brightness = 0.008,
        }, duration)
    end
    for key, track in pairs(soundTracks) do
        if key ~= "trovao" then
            local volume = 0
            if key == biome.key then volume = lowFX and 0.09 or 0.20 end
            if key == "chuva" then volume = climate == "chuvoso" and (lowFX and 0.10 or 0.28) or 0 end
            animate(track, {Volume = volume}, 3)
        end
    end
    local bright = (Lighting.ClockTime >= 7 and Lighting.ClockTime < 18.5)
    button.TextColor3 = bright and Color3.fromRGB(250, 251, 255) or Color3.fromRGB(255, 244, 199)
end

state:GetAttributeChangedSignal("FZ16_Clima"):Connect(function()
    lastWeather = ""
end)

local t0 = os.clock()
local sinceThunder = os.clock()
local lastPosition = Vector3.zero
local first = true
local followElapsed = 0
RunService.Heartbeat:Connect(function(dt)
    followElapsed += dt
    if followElapsed < 0.12 then return end
    followElapsed = 0
    local camera = Workspace.CurrentCamera
    local avatar = player.Character
    local pivot = avatar and avatar:FindFirstChild("HumanoidRootPart")
    local pos = pivot and pivot.Position or (camera and camera.CFrame.Position)
    if pos then weatherPart.CFrame = CFrame.new(pos.X, pos.Y + 30, pos.Z) end
end)
while player.Parent do
    local camera = Workspace.CurrentCamera
    local avatar = player.Character
    local root = avatar and avatar:FindFirstChild("HumanoidRootPart")
    local position = root and root.Position or (camera and camera.CFrame.Position) or Vector3.zero
    lastPosition = position
    local elapsed = os.clock() - t0
    -- Each player's sky; does not modify player movement, bullets or physical wind.
    Lighting.ClockTime = (15.3 + elapsed / 160) % 24
    weatherPart.CFrame = CFrame.new(position.X, position.Y + 30, position.Z)
    refresh(position, first)
    first = false
    local thunder = soundTracks.trovao
    if climate == "chuvoso" and thunder and os.clock() - sinceThunder > 80 then
        sinceThunder = os.clock()
        thunder.Volume = lowFX and 0.12 or 0.23
        thunder:Play()
    end
    task.wait(3.5)
end
