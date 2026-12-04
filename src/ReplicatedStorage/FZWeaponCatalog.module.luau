-- FRAGMENT ZERO v1.5 | 19 armas / snipers com ferrolho / VIP individual
-- Defina cada gamePassId depois de criar o respectivo PASSE no Creator Dashboard.
-- suggestedRobux = somente sugestao editorial. O preco real e definido no painel Roblox.
-- PassId = 0 desativa a compra em jogo; nao invente IDs de terceiros.
local Catalog = {}
Catalog.Weapons = {
    [1] = {
        weaponClass = "ASSAULT", lootWeight = 17,
        optic = {type = "holo", zoom = 1.7, fov = 46}, adsSpreadFactor = 0.48,
        name = "PULSO-7", category = "COMUM", vip = false,
        mag = 24, damage = 21, delay = 0.25, range = 780, reload = 1.7, spread = 1.15, velocity = 900,
        recoilVertical = 0.56, recoilHorizontal = 0.21, bloomPerShot = 0.11, sprintSpreadFactor = 2.10,
        reserve = 220, color = Color3.fromRGB(57, 231, 252),
    },
    [2] = {
        weaponClass = "SMG", lootWeight = 15,
        adsSpreadFactor = 0.70,
        name = "VORTEX-X", category = "RARO", vip = false,
        mag = 32, damage = 17, delay = 0.115, range = 650, reload = 2.1, spread = 2.0, velocity = 760,
        recoilVertical = 0.35, recoilHorizontal = 0.23, bloomPerShot = 0.21, sprintSpreadFactor = 2.50,
        reserve = 220, color = Color3.fromRGB(80, 195, 255),
    },
    [3] = {
        weaponClass = "ASSAULT", lootWeight = 0,
        optic = {type = "scope", zoom = 2.0, fov = 38}, adsSpreadFactor = 0.42,
        name = "NEON PHANTOM", category = "VIP", vip = true,
        mag = 20, damage = 23, delay = 0.32, range = 850, reload = 1.65, spread = 0.90, velocity = 1050,
        recoilVertical = 0.42, recoilHorizontal = 0.17, bloomPerShot = 0.13, sprintSpreadFactor = 2.10,
        reserve = 220, color = Color3.fromRGB(253, 73, 200),
        suggestedRobux = 25, gamePassId = 0,
    },
    [4] = {
        weaponClass = "SMG", lootWeight = 0,
        adsSpreadFactor = 0.72,
        name = "STORM-X", category = "VIP", vip = true,
        mag = 36, damage = 13, delay = 0.15, range = 620, reload = 2.0, spread = 2.15, velocity = 760,
        recoilVertical = 0.40, recoilHorizontal = 0.30, bloomPerShot = 0.25, sprintSpreadFactor = 2.50,
        reserve = 220, color = Color3.fromRGB(255, 196, 68),
        suggestedRobux = 39, gamePassId = 0,
    },
    [5] = {
        weaponClass = "DMR", lootWeight = 0,
        optic = {type = "holo", zoom = 2.2, fov = 34}, adsSpreadFactor = 0.43,
        name = "PLASMA REAPER", category = "VIP", vip = true,
        mag = 18, damage = 26, delay = 0.36, range = 860, reload = 2.2, spread = 1.20, velocity = 990,
        recoilVertical = 0.72, recoilHorizontal = 0.20, bloomPerShot = 0.12, sprintSpreadFactor = 2.20,
        reserve = 220, color = Color3.fromRGB(130, 255, 125),
        suggestedRobux = 59, gamePassId = 0,
    },
    [6] = {
        weaponClass = "SNIPER", lootWeight = 0,
        optic = {type = "scope", zoom = 4.0, fov = 18}, adsSpreadFactor = 0.30,
        name = "OMEGA SNIPER", category = "VIP", vip = true, boltAction = true, boltCycle = 1.18,
        mag = 5, damage = 55, delay = 1.4, range = 1450, reload = 2.6, spread = 0.12, velocity = 1750,
        recoilVertical = 2.35, recoilHorizontal = 0.46, bloomPerShot = 0.22, sprintSpreadFactor = 3.40,
        reserve = 220, color = Color3.fromRGB(175, 122, 255),
        suggestedRobux = 89, gamePassId = 0,
    },
    [7] = {
        weaponClass = "DMR", lootWeight = 5,
        optic = {type = "scope", zoom = 3.0, fov = 25}, adsSpreadFactor = 0.33,
        name = "VIGIA DMR", category = "RARO", vip = false, sniper = true,
        mag = 12, damage = 39, delay = 0.55, range = 1450, reload = 2.4, spread = 0.24, velocity = 1500,
        recoilVertical = 1.05, recoilHorizontal = 0.28, bloomPerShot = 0.16, sprintSpreadFactor = 2.70,
        reserve = 220, color = Color3.fromRGB(175, 202, 179),
    },
    [8] = {
        weaponClass = "SNIPER", lootWeight = 2,
        optic = {type = "scope", zoom = 6.0, fov = 14}, adsSpreadFactor = 0.18,
        name = "FALCON SR", category = "RARO", vip = false, sniper = true, boltAction = true, boltCycle = 1.18,
        mag = 5, damage = 75, delay = 1.85, range = 2000, reload = 3.0, spread = 0.20, velocity = 1900,
        recoilVertical = 3.10, recoilHorizontal = 0.55, bloomPerShot = 0.22, sprintSpreadFactor = 3.80,
        reserve = 220, color = Color3.fromRGB(182, 185, 164),
    },
    [9] = {
        weaponClass = "SNIPER", lootWeight = 0,
        optic = {type = "scope", zoom = 8.0, fov = 11}, adsSpreadFactor = 0.20,
        name = "ARCTIC SHADOW", category = "VIP", vip = true, sniper = true, boltAction = true, boltCycle = 1.18,
        mag = 5, damage = 68, delay = 1.55, range = 2050, reload = 3.1, spread = 0.22, velocity = 2000,
        recoilVertical = 2.80, recoilHorizontal = 0.48, bloomPerShot = 0.20, sprintSpreadFactor = 3.60,
        reserve = 220, color = Color3.fromRGB(153, 220, 244),
        suggestedRobux = 119, gamePassId = 0,
    },
    [10] = {
        name = "COBRA-9", category = "COMUM", vip = false,
        weaponClass = "SMG", lootWeight = 15,
        optic = {type = "holo", zoom = 1.3, fov = 56}, adsSpreadFactor = 0.66,
        mag = 35, damage = 15, delay = 0.095, range = 490, reload = 1.8,
        spread = 1.90, velocity = 670,
        recoilVertical = 0.33, recoilHorizontal = 0.24, bloomPerShot = 0.22,
        sprintSpreadFactor = 2.45, reserve = 220, color = Color3.fromRGB(87, 204, 196),
    },
    [11] = {
        name = "FERRO-45", category = "COMUM", vip = false,
        weaponClass = "SMG", lootWeight = 12,
        mag = 25, damage = 19, delay = 0.135, range = 530, reload = 1.95,
        spread = 1.65, velocity = 710,
        recoilVertical = 0.46, recoilHorizontal = 0.31, bloomPerShot = 0.18,
        sprintSpreadFactor = 2.45, reserve = 220, color = Color3.fromRGB(117, 185, 190),
    },
    [12] = {
        name = "AKS-74U", category = "RARO", vip = false,
        weaponClass = "SMG", pattern = "AK", lootWeight = 9,
        optic = {type = "holo", zoom = 1.6, fov = 49}, adsSpreadFactor = 0.58,
        mag = 30, damage = 20, delay = 0.124, range = 680, reload = 2.20,
        spread = 1.60, velocity = 780,
        recoilVertical = 0.55, recoilHorizontal = 0.35, bloomPerShot = 0.18,
        sprintSpreadFactor = 2.30, reserve = 220, color = Color3.fromRGB(169, 126, 77),
    },
    [13] = {
        name = "AK-47", category = "RARO", vip = false,
        weaponClass = "ASSAULT", pattern = "AK", lootWeight = 11,
        optic = {type = "holo", zoom = 1.65, fov = 48}, adsSpreadFactor = 0.53,
        mag = 30, damage = 27, delay = 0.14, range = 950, reload = 2.65,
        spread = 1.38, velocity = 880,
        recoilVertical = 0.87, recoilHorizontal = 0.44, bloomPerShot = 0.17,
        sprintSpreadFactor = 2.45, reserve = 220, color = Color3.fromRGB(174, 134, 88),
    },
    [14] = {
        name = "RANGER M4", category = "COMUM", vip = false,
        weaponClass = "ASSAULT", lootWeight = 14,
        optic = {type = "holo", zoom = 1.65, fov = 46}, adsSpreadFactor = 0.49,
        mag = 30, damage = 22, delay = 0.105, range = 930, reload = 2.25,
        spread = 1.20, velocity = 940,
        recoilVertical = 0.56, recoilHorizontal = 0.27, bloomPerShot = 0.14,
        sprintSpreadFactor = 2.2, reserve = 220, color = Color3.fromRGB(91, 126, 143),
    },
    [15] = {
        name = "FAL-762", category = "RARO", vip = false,
        weaponClass = "DMR", lootWeight = 6,
        optic = {type = "scope", zoom = 2.5, fov = 30}, adsSpreadFactor = 0.39,
        mag = 20, damage = 34, delay = 0.24, range = 1120, reload = 2.7,
        spread = 0.85, velocity = 1120,
        recoilVertical = 1.28, recoilHorizontal = 0.39, bloomPerShot = 0.20,
        sprintSpreadFactor = 2.75, reserve = 220, color = Color3.fromRGB(146, 155, 138),
    },
    [16] = {
        name = "LYNX-16", category = "COMUM", vip = false,
        weaponClass = "ASSAULT", lootWeight = 13,
        optic = {type = "holo", zoom = 1.75, fov = 44}, adsSpreadFactor = 0.46,
        mag = 28, damage = 23, delay = 0.12, range = 840, reload = 2.0,
        spread = 1.08, velocity = 890,
        recoilVertical = 0.57, recoilHorizontal = 0.25, bloomPerShot = 0.13,
        sprintSpreadFactor = 2.30, reserve = 220, color = Color3.fromRGB(116, 176, 143),
    },
    [17] = {
        name = "TITAN-56 LMG", category = "EPICO", vip = false,
        weaponClass = "LMG", lootWeight = 3,
        optic = {type = "holo", zoom = 1.85, fov = 42}, adsSpreadFactor = 0.55,
        mag = 65, damage = 20, delay = 0.112, range = 940, reload = 4.15,
        spread = 1.58, velocity = 905,
        recoilVertical = 0.65, recoilHorizontal = 0.34, bloomPerShot = 0.20,
        sprintSpreadFactor = 2.9, reserve = 220, color = Color3.fromRGB(196, 140, 101),
    },
    [18] = {
        name = "SENTINELA M90", category = "RARO", vip = false,
        weaponClass = "SNIPER", sniper = true, boltAction = true, boltCycle = 1.22,
        lootWeight = 4, optic = {type = "scope", zoom = 6.0, fov = 15}, adsSpreadFactor = 0.22,
        mag = 5, damage = 69, delay = 1.64, range = 1900, reload = 3.2,
        spread = 0.19, velocity = 1750, recoilVertical = 2.65, recoilHorizontal = 0.48,
        bloomPerShot = 0.18, sprintSpreadFactor = 3.9, reserve = 220,
        color = Color3.fromRGB(121, 154, 133),
    },
    [19] = {
        name = "CORVO-7", category = "EPICO", vip = false,
        weaponClass = "SNIPER", sniper = true, boltAction = true, boltCycle = 1.55,
        lootWeight = 2, optic = {type = "scope", zoom = 8.0, fov = 11}, adsSpreadFactor = 0.16,
        mag = 4, damage = 83, delay = 2.05, range = 2250, reload = 3.65,
        spread = 0.14, velocity = 2050, recoilVertical = 3.65, recoilHorizontal = 0.58,
        bloomPerShot = 0.19, sprintSpreadFactor = 4.2, reserve = 220,
        color = Color3.fromRGB(161, 172, 177),
    },
}
-- Uma arma encontrada no mapa chega com carregador cheio + 220 tiros de reserva.
-- A selecao e feita no servidor por lootWeight (apenas armas gratuitas).
-- Em pickups de morte a municao restante do eliminado e preservada.
-- Recolher uma arma de um adversario preserva apenas a municao que ele possuia.
Catalog.MaxReserve = 220
Catalog.AudioIds = {
    Rifle = 0, -- Importar rifle_shot_original.wav e colocar o ID aqui
    Sniper = 0, -- Importar sniper_shot_original.wav e colocar o ID aqui
    Whiz = 0,   -- Opcional: bullet_whiz_original.wav para tiros que passam perto
    ImpactMetal = 0, -- Opcional: impact_metal_original.wav para impacto metalico
}
Catalog.StudioVIPPreview = true -- Somente RunService:IsStudio() aplica esta opcao
return Catalog
