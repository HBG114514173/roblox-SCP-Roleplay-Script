--===========================================================================================
-- SCP:Roleplay 完整智能版（标签页菜单 + 全功能）
-- 功能：自瞄（只打敌人）、透视（按阵营分色）、ESP2、夜视、热能、粒子特效、小窗信息
-- 菜单：悬浮按钮 + 底部标签页切换（自瞄/透视/其他）
-- 快捷键：Q 快速开关自瞄 | M 开关菜单
--===========================================================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- ==================== 配置 ====================
local AimConfig = {
    fovsize = 80,
    fovlookAt = false,
    distance = 250,
    smoothness = 0.3,
    teamCheck = true,
    wallCheck = true,
    aliveCheck = true,
    prejudgingselfsighting = false,
    prejudgingselfsightingdistance = 100,
    priorityMode = "Smart",
    aimModeType = "普通",
    autoFire = false,
    fireRate = 10,
    -- 动态颜色相关
    colorSpeed = 2.0,
    fovcolorMode = "固定",
    fovcolorFixed = Color3.fromRGB(0, 255, 0),
    textColorMode = "固定",
    textColorFixed = Color3.fromRGB(255, 255, 255),
    lineColorMode = "固定",
    lineColorFixed = Color3.fromRGB(255, 0, 0),
    espBoxColorMode = "固定",
    espBoxColorFixed = Color3.fromRGB(255, 255, 255),
    espTracerColorMode = "固定",
    espTracerColorFixed = Color3.fromRGB(255, 0, 0),
    espHeadCircleColorMode = "固定",
    espHeadCircleColorFixed = Color3.fromRGB(0, 255, 0),
}

local ESPConfig = {
    enabled = false,
    showBox = false,
    showHealth = false,
    showName = false,
    showDistance = false,
    showTracer = false,
    showHeadCircle = false,
    teamCheck = true,
}

local ESP2_Settings = {
    Enabled = false,
    ShowBox = true,
    ShowName = true,
    ShowHealth = true,
    ShowChams = true,
    TeamCheck = true,
    MaxDistance = 5000,
    BoxColor = Color3.fromRGB(255, 255, 255),
    BoxColorMode = "固定",
    NameColor = Color3.fromRGB(255, 255, 255),
    NameColorMode = "固定",
    HealthBarColor = Color3.fromRGB(0, 255, 0),
    HealthBarColorMode = "固定",
}

local NightVision = { enabled = false, originalSettings = nil, connection = nil }
local ThermalESP = { enabled = false, color = Color3.fromRGB(255, 0, 0), colorMode = "固定", highlights = {} }
local PanelConfig = { enabled = true, dynamicIslandEnabled = true }

local ParticleConfig = {
    shape = "圆形",
    count = 12,
    size = 10,
    colorFixed = Color3.fromRGB(255, 200, 100),
    colorMode = "固定",
}
local heartSymbols = {"❤","🧡","💛","💚","💙","💜","🤎","🖤","💔","❣","💕","💞","💓","💗","💖","💝","💘","💟","💥","💦","💫"}
local ParticleShapes = {"圆形", "爱心", "🩸"}
local DynamicModes = {"循环色相", "瀑布", "波浪"}
local ColorPresets = {"红色","绿色","蓝色","黄色","青色","紫色","橙色","白色"}
local ColorValues = {
    ["红色"] = Color3.fromRGB(255,0,0),
    ["绿色"] = Color3.fromRGB(0,255,0),
    ["蓝色"] = Color3.fromRGB(0,0,255),
    ["黄色"] = Color3.fromRGB(255,255,0),
    ["青色"] = Color3.fromRGB(0,255,255),
    ["紫色"] = Color3.fromRGB(128,0,128),
    ["橙色"] = Color3.fromRGB(255,165,0),
    ["白色"] = Color3.fromRGB(255,255,255),
}
local BodyPartDisplay = {"头部", "躯干"}
local currentBodyPart = "头部"

-- ==================== 阵营识别与颜色表 ====================
local TeamKeywords = {
    ["D级"] = {"D", "Class-D", "D-", "D级"},
    ["混沌叛乱"] = {"混沌", "Chaos", "叛乱"},
    ["安全部门"] = {"Security", "安全", "安保"},
    ["科学部门"] = {"Scientist", "科学", "研究"},
    ["NU-7"] = {"NU-7", "NU7"},
    ["EPSILON-11"] = {"Epsilon", "E-11"},
    ["ALPHA-1"] = {"Alpha-1", "A-1"},
    ["BETA-7"] = {"Beta-7", "B-7"},
    ["情报机构"] = {"Intelligence", "情报"},
    ["内部安全部门"] = {"Internal", "内部"},
    ["战术反应小组"] = {"Tactical", "战术"},
    ["医疗部门"] = {"Medical", "医疗", "MEDICAL"},
    ["管理部门"] = {"Admin", "管理"},
}

local TeamColors = {
    ["D级"] = Color3.fromRGB(255, 170, 0),
    ["混沌叛乱"] = Color3.fromRGB(255, 0, 0),
    ["安全部门"] = Color3.fromRGB(0, 170, 255),
    ["科学部门"] = Color3.fromRGB(255, 255, 255),
    ["NU-7"] = Color3.fromRGB(0, 255, 0),
    ["EPSILON-11"] = Color3.fromRGB(0, 200, 200),
    ["ALPHA-1"] = Color3.fromRGB(200, 0, 200),
    ["BETA-7"] = Color3.fromRGB(100, 200, 100),
    ["情报机构"] = Color3.fromRGB(200, 200, 0),
    ["内部安全部门"] = Color3.fromRGB(128, 128, 128),
    ["战术反应小组"] = Color3.fromRGB(0, 100, 200),
    ["医疗部门"] = Color3.fromRGB(255, 100, 100),
    ["管理部门"] = Color3.fromRGB(150, 150, 255),
}

-- ==================== 动态颜色系统 ====================
local function getDynamicColor(mode, speed)
    speed = speed or AimConfig.colorSpeed
    local t = tick() * speed
    if mode == "循环色相" then
        local hue = (t % 2) / 2
        return Color3.fromHSV(hue, 1, 1)
    elseif mode == "瀑布" then
        local hue = (t % 2) / 2
        local brightness = (math.sin(t * 2) + 1) / 2
        return Color3.fromHSV(hue, 1, brightness)
    elseif mode == "波浪" then
        local r = (math.sin(t * 1.3) + 1) / 2
        local g = (math.sin(t * 1.7 + 2) + 1) / 2
        local b = (math.sin(t * 2.1 + 4) + 1) / 2
        return Color3.new(r, g, b)
    end
    return Color3.fromHSV(0, 1, 1)
end

local function getCurrentColor(mode, fixedColor)
    if mode == "固定" then return fixedColor end
    return getDynamicColor(mode)
end

local function getParticleColor()
    if ParticleConfig.colorMode == "固定" then return ParticleConfig.colorFixed end
    return getDynamicColor(ParticleConfig.colorMode)
end

-- ==================== 敌友判断核心 ====================
local function getPlayerTeam(player)
    if player.Team and player.Team.Name ~= "" then return player.Team.Name end
    local name = player.Name
    for team, keywords in pairs(TeamKeywords) do
        for _, kw in ipairs(keywords) do
            if string.find(name, kw, 1, true) then
                return team
            end
        end
    end
    return "Unknown"
end

local function hasWeapon(player)
    if not player or not player.Character then return false end
    return player.Character:FindFirstChildOfClass("Tool") ~= nil
end

local FoundationTeams = {
    "安全部门", "科学部门", "NU-7", "EPSILON-11", "ALPHA-1",
    "BETA-7", "情报机构", "内部安全部门", "战术反应小组",
    "医疗部门", "管理部门"
}

local function IsFriend(player)
    if not player then return false end
    local myTeam = getPlayerTeam(LocalPlayer)
    local targetTeam = getPlayerTeam(player)
    if myTeam == targetTeam then return true end
    if myTeam == "混沌叛乱" then return targetTeam == "D级" end
    if myTeam == "D级" then return targetTeam == "混沌叛乱" end
    if table.find(FoundationTeams, myTeam) then
        return table.find(FoundationTeams, targetTeam) ~= nil
    end
    return false
end

local function IsEnemy(player)
    if not player then return false end
    if not AimConfig.teamCheck then return true end
    if IsFriend(player) then return false end
    local myTeam = getPlayerTeam(LocalPlayer)
    local targetTeam = getPlayerTeam(player)
    if myTeam == "D级" and table.find(FoundationTeams, targetTeam) then
        return hasWeapon(player)
    end
    return true
end

local function IsAlive(player)
    return player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0
end

-- ==================== 自瞄目标获取 ====================
local function getTargetPart(character)
    if not character then return nil end
    if currentBodyPart == "头部" then return character:FindFirstChild("Head") end
    if currentBodyPart == "躯干" then return character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") end
    return character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
end

local function CheckWall(targetPos, targetPlayer)
    if not AimConfig.wallCheck then return true end
    local origin = Camera.CFrame.Position
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Blacklist
    params.FilterDescendantsInstances = {LocalPlayer.Character}
    local ray = workspace:Raycast(origin, (targetPos - origin), params)
    if ray then
        local hit = ray.Instance
        if hit and hit:IsDescendantOf(targetPlayer.Character) then return true end
        return false
    end
    return true
end

local function GetBestTarget()
    local bestScore = -math.huge
    local bestTarget = nil
    local myPos = Camera.CFrame.Position
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if AimConfig.aliveCheck and not IsAlive(player) then continue end
        if not IsEnemy(player) then continue end
        local targetPart = getTargetPart(player.Character)
        if not targetPart then continue end
        local dist = (targetPart.Position - myPos).Magnitude
        if dist > AimConfig.distance then continue end
        if not CheckWall(targetPart.Position, player) then continue end
        local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
        if not onScreen then continue end
        local crossDist = (Vector2.new(screenPos.X, screenPos.Y) - Camera.ViewportSize/2).Magnitude
        if crossDist > AimConfig.fovsize then continue end
        local score = -dist * 0.4 - crossDist * 0.6
        if AimConfig.priorityMode == "Distance" then score = -dist
        elseif AimConfig.priorityMode == "Crosshair" then score = -crossDist
        elseif AimConfig.priorityMode == "Smart" then score = -dist*0.4 - crossDist*0.6 end
        if score > bestScore then
            bestScore = score
            bestTarget = player
        end
    end
    return bestTarget
end

-- ==================== 自瞄执行 ====================
local function AimAt(player)
    if not player or not player.Character then return end
    local targetPart = getTargetPart(player.Character)
    if not targetPart then return end
    local pos = targetPart.Position
    if AimConfig.prejudgingselfsighting then
        local dist = (pos - Camera.CFrame.Position).Magnitude
        if dist <= AimConfig.prejudgingselfsightingdistance then
            local vel = targetPart.AssemblyLinearVelocity
            local time = dist / 1000
            pos = pos + vel * time + 0.5 * Vector3.new(0, -workspace.Gravity, 0) * time^2
        end
    end
    local cur = Camera.CFrame
    local targetCF = CFrame.new(cur.Position, pos)
    local alpha = AimConfig.aimModeType == "强锁" and 1 or math.clamp(1 / AimConfig.smoothness, 0.02, 0.8)
    Camera.CFrame = cur:Lerp(targetCF, alpha)
end

-- ==================== 绘图对象（FOV圈、红线、文字） ====================
local fovCircle, redLine, textDrawings = nil, nil, {}
local showFOV = false

local function CreateFOV()
    if fovCircle then fovCircle:Remove() end
    fovCircle = Drawing.new("Circle")
    fovCircle.Visible = false
    fovCircle.Thickness = 2
    fovCircle.Color = getCurrentColor(AimConfig.fovcolorMode, AimConfig.fovcolorFixed)
    fovCircle.Filled = false
    fovCircle.Radius = AimConfig.fovsize
    fovCircle.Position = Camera.ViewportSize / 2
    fovCircle.Transparency = 0.5
end

local function UpdateFOV()
    if fovCircle then
        fovCircle.Visible = showFOV and AimConfig.fovlookAt
        fovCircle.Radius = AimConfig.fovsize
        fovCircle.Position = Camera.ViewportSize / 2
        fovCircle.Color = getCurrentColor(AimConfig.fovcolorMode, AimConfig.fovcolorFixed)
    end
end

local function UpdateRedLine(target)
    if not AimConfig.fovlookAt or not target then
        if redLine then redLine.Visible = false end
        return
    end
    local targetPart = getTargetPart(target.Character)
    if not targetPart then return end
    local sp, on = Camera:WorldToViewportPoint(targetPart.Position)
    if not on then redLine.Visible = false; return end
    if not redLine then
        redLine = Drawing.new("Line")
        redLine.Thickness = 2
        redLine.Transparency = 0.5
    end
    redLine.From = Camera.ViewportSize / 2
    redLine.To = Vector2.new(sp.X, sp.Y)
    redLine.Color = getCurrentColor(AimConfig.lineColorMode, AimConfig.lineColorFixed)
    redLine.Visible = true
end

local function UpdateTextDrawings()
    for _, t in pairs(textDrawings) do if t.drawing then t.drawing:Remove() end end
    textDrawings = {}
    if not AimConfig.fovlookAt then return end
    local center = Camera.ViewportSize / 2
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer or not IsEnemy(player) then continue end
        local targetPart = getTargetPart(player.Character)
        if not targetPart then continue end
        local sp, on = Camera:WorldToViewportPoint(targetPart.Position)
        if not on then continue end
        local dist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
        if dist > AimConfig.fovsize then continue end
        local hum = player.Character:FindFirstChild("Humanoid")
        local hp = hum and math.floor(hum.Health) or 0
        local txt = Drawing.new("Text")
        txt.Text = string.format("%s [%d HP]", player.Name, hp)
        txt.Position = Vector2.new(sp.X, sp.Y - 30)
        txt.Size = 16
        txt.Center = true
        txt.Outline = true
        txt.OutlineColor = Color3.new(0,0,0)
        txt.Color = getCurrentColor(AimConfig.textColorMode, AimConfig.textColorFixed)
        txt.Visible = true
        table.insert(textDrawings, {drawing = txt})
    end
end

-- ==================== ESP（Drawing）按阵营分色 ====================
local espDrawings = {}

local function CreateESP(player)
    if espDrawings[player] then return end
    local d = {
        box = Drawing.new("Square"),
        name = Drawing.new("Text"),
        health = Drawing.new("Text"),
        distance = Drawing.new("Text"),
        tracer = Drawing.new("Line"),
        headCircle = Drawing.new("Circle"),
    }
    d.box.Visible = false; d.box.Thickness = 1; d.box.Filled = false
    d.name.Visible = false; d.name.Size = 14; d.name.Center = true; d.name.Outline = true; d.name.OutlineColor = Color3.new(0,0,0)
    d.health.Visible = false; d.health.Size = 12; d.health.Center = true; d.health.Outline = true; d.health.OutlineColor = Color3.new(0,0,0)
    d.distance.Visible = false; d.distance.Size = 12; d.distance.Center = true; d.distance.Outline = true; d.distance.OutlineColor = Color3.new(0,0,0)
    d.tracer.Visible = false; d.tracer.Thickness = 1
    d.headCircle.Visible = false; d.headCircle.Thickness = 2; d.headCircle.Filled = false
    espDrawings[player] = d
end

local function DestroyESP(player)
    local d = espDrawings[player]
    if d then
        for _, obj in pairs(d) do pcall(function() obj:Remove() end) end
        espDrawings[player] = nil
    end
end

local function UpdateESP()
    if not ESPConfig.enabled then
        for p, _ in pairs(espDrawings) do DestroyESP(p) end
        return
    end
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if not IsAlive(player) then
            if espDrawings[player] then DestroyESP(player) end
            continue
        end
        if ESPConfig.teamCheck and IsFriend(player) then
            if espDrawings[player] then DestroyESP(player) end
            continue
        end
        if ESPConfig.teamCheck then
            local myTeam = getPlayerTeam(LocalPlayer)
            local targetTeam = getPlayerTeam(player)
            if myTeam == "D级" and targetTeam ~= "混沌叛乱" and not hasWeapon(player) then
                if espDrawings[player] then DestroyESP(player) end
                continue
            end
        end
        if not espDrawings[player] then CreateESP(player) end
        local d = espDrawings[player]
        if not d then continue end
        local char = player.Character
        local head = char:FindFirstChild("Head")
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not head or not hrp then continue end
        local headPos, onScreen = Camera:WorldToViewportPoint(head.Position)
        if not onScreen then
            for _, obj in pairs(d) do if obj and obj.Visible then obj.Visible = false end end
            continue
        end
        local team = getPlayerTeam(player)
        local color = TeamColors[team] or Color3.fromRGB(255,255,255)

        if ESPConfig.showBox then
            local footWorld = hrp.Position - Vector3.new(0, 3, 0)
            local footPos = Camera:WorldToViewportPoint(footWorld)
            local topY = headPos.Y
            local bottomY = footPos.Y
            local height = math.abs(topY - bottomY)
            local width = height * 0.5
            d.box.Size = Vector2.new(width, height)
            d.box.Position = Vector2.new(headPos.X - width/2, topY)
            d.box.Color = color
            d.box.Visible = true
        else d.box.Visible = false end

        if ESPConfig.showName then
            d.name.Text = player.Name
            d.name.Position = Vector2.new(headPos.X, headPos.Y - 30)
            d.name.Color = color
            d.name.Visible = true
        else d.name.Visible = false end

        if ESPConfig.showHealth then
            local hum = char:FindFirstChild("Humanoid")
            local hp = hum and math.floor(hum.Health) or 0
            d.health.Text = "❤ " .. hp
            d.health.Position = Vector2.new(headPos.X, headPos.Y + 10)
            d.health.Color = Color3.fromRGB(255,80,80)
            d.health.Visible = true
        else d.health.Visible = false end

        if ESPConfig.showDistance then
            local dist = (hrp.Position - Camera.CFrame.Position).Magnitude
            d.distance.Text = math.floor(dist) .. "m"
            d.distance.Position = Vector2.new(headPos.X, headPos.Y + 25)
            d.distance.Color = Color3.fromRGB(255,255,100)
            d.distance.Visible = true
        else d.distance.Visible = false end

        if ESPConfig.showTracer then
            d.tracer.From = Camera.ViewportSize / 2
            d.tracer.To = Vector2.new(headPos.X, headPos.Y)
            d.tracer.Color = color
            d.tracer.Visible = true
        else d.tracer.Visible = false end

        if ESPConfig.showHeadCircle then
            d.headCircle.Position = Vector2.new(headPos.X, headPos.Y)
            d.headCircle.Radius = 15
            d.headCircle.Color = color
            d.headCircle.Visible = true
        else d.headCircle.Visible = false end
    end
    for p, _ in pairs(espDrawings) do
        if not Players:FindFirstChild(p.Name) then DestroyESP(p) end
    end
end

-- ==================== 粒子特效 ====================
local particleObjects = {}
local function ClearAllParticles()
    for _, obj in pairs(particleObjects) do pcall(function() obj:Destroy() end) end
    particleObjects = {}
end

local function createParticle(centerX, centerY)
    local shape = ParticleConfig.shape
    local size = ParticleConfig.size
    local particle
    if shape == "圆形" then
        particle = Instance.new("Frame")
        particle.Size = UDim2.new(0, size, 0, size)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = particle
        particle.BackgroundColor3 = getParticleColor()
        particle.BackgroundTransparency = 0.3
        particle.BorderSizePixel = 0
    elseif shape == "爱心" then
        particle = Instance.new("TextLabel")
        local symbol = heartSymbols[math.random(1, #heartSymbols)]
        particle.Text = symbol
        particle.Font = Enum.Font.GothamBold
        particle.TextSize = size
        particle.TextColor3 = getParticleColor()
        particle.BackgroundTransparency = 1
        particle.Size = UDim2.new(0, size+6, 0, size+6)
    elseif shape == "🩸" then
        particle = Instance.new("TextLabel")
        particle.Text = "🩸"
        particle.Font = Enum.Font.GothamBold
        particle.TextSize = size
        particle.TextColor3 = getParticleColor()
        particle.BackgroundTransparency = 1
        particle.Size = UDim2.new(0, size+6, 0, size+6)
    end
    if not particle then return end
    particle.Name = "Particle"
    particle.Parent = game:GetService("CoreGui")
    local angle = math.random() * math.pi * 2
    local radius = math.random(20, 60)
    local offsetX = math.cos(angle) * radius
    local offsetY = math.sin(angle) * radius - 20
    particle.Position = UDim2.new(0, centerX + offsetX, 0, centerY + offsetY)
    local endPos = UDim2.new(0, centerX + offsetX * 1.8, 0, centerY + offsetY * 1.8 - 30)
    local tweenProps = (shape == "圆形") and {Position = endPos, BackgroundTransparency = 1} or {Position = endPos, TextTransparency = 1}
    local tween = TweenService:Create(particle, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), tweenProps)
    tween:Play()
    tween.Completed:Connect(function() pcall(function() particle:Destroy() end) end)
    table.insert(particleObjects, particle)
end

local function PlayHitEffect(avatarPos)
    if not PanelConfig.enabled then return end
    local center = avatarPos + Vector2.new(32, 32) -- 假设头像大小64x64
    for i = 1, ParticleConfig.count do
        task.spawn(function() createParticle(center.X, center.Y) end)
    end
end

-- ==================== 小窗目标信息面板 ====================
local TargetInfo = {
    Panel = nil, Avatar = nil, NameLabel = nil, HealthBarFill = nil, HealthText = nil, DistanceText = nil,
    CurrentTarget = nil, IsVisible = false, LastHealth = {},
}

local function CreateTargetInfoPanel()
    if TargetInfo.Panel then return end
    local sg = Instance.new("ScreenGui")
    sg.Name = "TargetInfoPanel"
    sg.ResetOnSpawn = false
    sg.Parent = game:GetService("CoreGui")

    local panel = Instance.new("Frame")
    panel.Size = UDim2.new(0, 220, 0, 90)
    panel.Position = UDim2.new(1, -240, 0.5, -45)
    panel.BackgroundColor3 = Color3.fromRGB(25,25,35)
    panel.BackgroundTransparency = 0.2
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.Parent = sg
    TargetInfo.Panel = panel
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0,12)

    local avatar = Instance.new("ImageLabel")
    avatar.Size = UDim2.new(0, 50, 0, 50)
    avatar.Position = UDim2.new(0, 8, 0.5, -25)
    avatar.BackgroundColor3 = Color3.fromRGB(40,40,50)
    avatar.BackgroundTransparency = 0.2
    avatar.BorderSizePixel = 0
    avatar.Image = "rbxasset://textures/ui/GuiImagePlaceholder.png"
    avatar.Parent = panel
    TargetInfo.Avatar = avatar
    Instance.new("UICorner", avatar).CornerRadius = UDim.new(1,0)

    local name = Instance.new("TextLabel")
    name.Size = UDim2.new(1, -70, 0, 22)
    name.Position = UDim2.new(0, 65, 0, 6)
    name.BackgroundTransparency = 1
    name.Text = ""
    name.TextColor3 = Color3.fromRGB(255,255,255)
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Font = Enum.Font.GothamBold
    name.TextSize = 14
    name.Parent = panel
    TargetInfo.NameLabel = name

    local healthBg = Instance.new("Frame")
    healthBg.Size = UDim2.new(1, -70, 0, 10)
    healthBg.Position = UDim2.new(0, 65, 0, 32)
    healthBg.BackgroundColor3 = Color3.fromRGB(60,60,70)
    healthBg.BorderSizePixel = 0
    healthBg.Parent = panel
    Instance.new("UICorner", healthBg).CornerRadius = UDim.new(0,4)

    local healthFill = Instance.new("Frame")
    healthFill.Size = UDim2.new(1,0,1,0)
    healthFill.BackgroundColor3 = Color3.fromRGB(0,200,80)
    healthFill.BorderSizePixel = 0
    healthFill.Parent = healthBg
    TargetInfo.HealthBarFill = healthFill
    Instance.new("UICorner", healthFill).CornerRadius = UDim.new(0,4)

    local healthText = Instance.new("TextLabel")
    healthText.Size = UDim2.new(1, -70, 0, 18)
    healthText.Position = UDim2.new(0, 65, 0, 46)
    healthText.BackgroundTransparency = 1
    healthText.Text = ""
    healthText.TextColor3 = Color3.fromRGB(220,220,220)
    healthText.TextXAlignment = Enum.TextXAlignment.Left
    healthText.Font = Enum.Font.Gotham
    healthText.TextSize = 12
    healthText.Parent = panel
    TargetInfo.HealthText = healthText

    local distanceText = Instance.new("TextLabel")
    distanceText.Size = UDim2.new(0, 70, 0, 18)
    distanceText.Position = UDim2.new(1, -78, 1, -22)
    distanceText.BackgroundTransparency = 1
    distanceText.Text = ""
    distanceText.TextColor3 = Color3.fromRGB(200,200,100)
    distanceText.TextXAlignment = Enum.TextXAlignment.Right
    distanceText.Font = Enum.Font.Gotham
    distanceText.TextSize = 12
    distanceText.Parent = panel
    TargetInfo.DistanceText = distanceText
end

local function SetPlayerAvatar(player)
    if not TargetInfo.Avatar then return end
    local userId = player.UserId
    TargetInfo.Avatar.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId)
end

local function UpdateTargetPanel(targetPlayer)
    if not targetPlayer or not targetPlayer.Character then return false end
    if AimConfig.aliveCheck and not IsAlive(targetPlayer) then return false end
    if AimConfig.teamCheck and IsFriend(targetPlayer) then return false end
    if AimConfig.teamCheck then
        local myTeam = getPlayerTeam(LocalPlayer)
        local targetTeam = getPlayerTeam(targetPlayer)
        if myTeam == "D级" and table.find(FoundationTeams, targetTeam) and not hasWeapon(targetPlayer) then return false end
    end
    local hum = targetPlayer.Character:FindFirstChild("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    TargetInfo.NameLabel.Text = targetPlayer.DisplayName or targetPlayer.Name
    local health = hum.Health
    local maxHealth = hum.MaxHealth
    local percent = math.clamp(health / maxHealth, 0, 1)
    TargetInfo.HealthBarFill.Size = UDim2.new(percent, 0, 1, 0)
    TargetInfo.HealthBarFill.BackgroundColor3 = percent > 0.6 and Color3.fromRGB(0,200,80) or percent > 0.3 and Color3.fromRGB(250,180,30) or Color3.fromRGB(220,50,50)
    TargetInfo.HealthText.Text = string.format("%.0f / %.0f", health, maxHealth)
    local localChar = LocalPlayer.Character
    local targetRoot = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
    if localChar and localChar:FindFirstChild("HumanoidRootPart") and targetRoot then
        local dist = (localChar.HumanoidRootPart.Position - targetRoot.Position).Magnitude
        TargetInfo.DistanceText.Text = string.format("%.1f m", dist)
    else
        TargetInfo.DistanceText.Text = ""
    end
    SetPlayerAvatar(targetPlayer)
    -- 检测血量变化触发粒子
    local last = TargetInfo.LastHealth[targetPlayer] or health
    if health < last then
        local avatarPos = TargetInfo.Avatar.AbsolutePosition
        if avatarPos.X > 0 then PlayHitEffect(avatarPos) end
    end
    TargetInfo.LastHealth[targetPlayer] = health
    return true
end

local function ShowPanel()
    if not PanelConfig.enabled then return end
    if not TargetInfo.Panel then CreateTargetInfoPanel() end
    TargetInfo.IsVisible = true
    TargetInfo.Panel.Visible = true
end

local function HidePanel()
    TargetInfo.IsVisible = false
    if TargetInfo.Panel then TargetInfo.Panel.Visible = false end
end

local function RefreshTarget(target)
    if not PanelConfig.enabled then if TargetInfo.IsVisible then HidePanel() end; return end
    if not target then if TargetInfo.IsVisible then HidePanel() end; return end
    local success = UpdateTargetPanel(target)
    if not success then if TargetInfo.IsVisible then HidePanel() end; return end
    if TargetInfo.CurrentTarget ~= target then TargetInfo.CurrentTarget = target end
    if not TargetInfo.IsVisible or not TargetInfo.Panel.Visible then ShowPanel() end
end

local function OnRenderStep()
    if not TargetInfo.Panel then CreateTargetInfoPanel() end
    if not AimConfig.fovlookAt then if TargetInfo.IsVisible then HidePanel() end; return end
    local best = GetBestTarget()
    RefreshTarget(best)
end
RunService.RenderStepped:Connect(OnRenderStep)

-- 清理离开玩家
game.Players.PlayerRemoving:Connect(function(player)
    TargetInfo.LastHealth[player] = nil
    if TargetInfo.CurrentTarget == player then TargetInfo.CurrentTarget = nil; HidePanel() end
end)-- ==================== ESP2（GUI风格） ====================
local ESP2 = { ScreenGui = nil, PlayerElements = {}, Connections = {} }

local function ESP2_Create(Class, Properties)
    local inst = Instance.new(Class)
    for k, v in pairs(Properties) do inst[k] = v end
    return inst
end

local function CreateESP2ScreenGui()
    if ESP2.ScreenGui then return end
    ESP2.ScreenGui = ESP2_Create("ScreenGui", { Parent = game:GetService("CoreGui"), Name = "ESP2Holder", Enabled = true })
end

local function CreateESP2ForPlayer(plr)
    if ESP2.PlayerElements[plr] then return end
    local sg = ESP2.ScreenGui
    if not sg then return end
    local elements = {}
    elements.Name = ESP2_Create("TextLabel", { Parent = sg, Position = UDim2.new(0.5,0,0,-11), Size = UDim2.new(0,100,0,20), AnchorPoint = Vector2.new(0.5,0.5), BackgroundTransparency = 1, TextColor3 = Color3.new(1,1,1), Font = Enum.Font.Code, TextSize = 11, TextStrokeTransparency = 0, TextStrokeColor3 = Color3.new(0,0,0) })
    elements.Box = ESP2_Create("Frame", { Parent = sg, BackgroundColor3 = Color3.new(0,0,0), BackgroundTransparency = 0.75, BorderSizePixel = 0 })
    elements.Outline = ESP2_Create("UIStroke", { Parent = elements.Box, Enabled = false, Transparency = 0, Color = Color3.new(1,1,1), LineJoinMode = Enum.LineJoinMode.Miter })
    elements.Healthbar = ESP2_Create("Frame", { Parent = sg, BackgroundColor3 = Color3.new(1,1,1), BackgroundTransparency = 0 })
    elements.BehindHealthbar = ESP2_Create("Frame", { Parent = sg, ZIndex = -1, BackgroundColor3 = Color3.new(0,0,0), BackgroundTransparency = 0 })
    elements.HealthText = ESP2_Create("TextLabel", { Parent = sg, Position = UDim2.new(0.5,0,0,31), Size = UDim2.new(0,100,0,20), AnchorPoint = Vector2.new(0.5,0.5), BackgroundTransparency = 1, TextColor3 = Color3.new(1,1,1), Font = Enum.Font.Code, TextSize = 11, TextStrokeTransparency = 0, TextStrokeColor3 = Color3.new(0,0,0) })
    elements.Chams = ESP2_Create("Highlight", { Parent = sg, FillTransparency = 1, OutlineTransparency = 0, OutlineColor = Color3.fromRGB(119,120,255), DepthMode = "AlwaysOnTop" })
    for _, v in pairs(elements) do if v:IsA("GuiObject") then v.Visible = false end end
    if elements.Chams then elements.Chams.Enabled = false end
    ESP2.PlayerElements[plr] = elements
end

local function DestroyESP2ForPlayer(plr)
    local elements = ESP2.PlayerElements[plr]
    if elements then for _, v in pairs(elements) do pcall(function() v:Destroy() end) end end
    ESP2.PlayerElements[plr] = nil
end

local function UpdateESP2()
    if not ESP2_Settings.Enabled then
        for plr, _ in pairs(ESP2.PlayerElements) do DestroyESP2ForPlayer(plr) end
        return
    end
    local camera = Camera
    for plr, elements in pairs(ESP2.PlayerElements) do
        local shouldHide = true
        if plr and plr.Character then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character:FindFirstChild("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local skip = false
                if ESP2_Settings.TeamCheck and IsFriend(plr) then skip = true end
                if not skip and ESP2_Settings.TeamCheck then
                    local myTeam = getPlayerTeam(LocalPlayer)
                    local targetTeam = getPlayerTeam(plr)
                    if myTeam == "D级" and table.find(FoundationTeams, targetTeam) and not hasWeapon(plr) then skip = true end
                end
                if not skip then
                    local pos, onScreen = camera:WorldToScreenPoint(hrp.Position)
                    local dist = (camera.CFrame.Position - hrp.Position).Magnitude
                    if onScreen and dist <= ESP2_Settings.MaxDistance then
                        shouldHide = false
                        local w, h = 3 * (hrp.Size.Y * camera.ViewportSize.Y) / (pos.Z * 2), 4.5 * (hrp.Size.Y * camera.ViewportSize.Y) / (pos.Z * 2)
                        if ESP2_Settings.ShowBox then
                            elements.Box.Position = UDim2.new(0, pos.X - w/2, 0, pos.Y - h/2)
                            elements.Box.Size = UDim2.new(0, w, 0, h)
                            elements.Box.Visible = true
                            elements.Box.BackgroundColor3 = getCurrentColor(ESP2_Settings.BoxColorMode, ESP2_Settings.BoxColor)
                        else elements.Box.Visible = false end
                        if ESP2_Settings.ShowChams then
                            elements.Chams.Adornee = plr.Character
                            elements.Chams.Enabled = true
                            elements.Chams.FillColor = Color3.fromRGB(119,120,255)
                            elements.Chams.FillTransparency = 0.8
                            elements.Chams.OutlineColor = Color3.fromRGB(119,120,255)
                            elements.Chams.OutlineTransparency = 0.5
                        else elements.Chams.Enabled = false end
                        if ESP2_Settings.ShowName then
                            elements.Name.Text = string.format("%s [%dm]", plr.Name, math.floor(dist))
                            elements.Name.Position = UDim2.new(0, pos.X, 0, pos.Y - h/2 - 9)
                            elements.Name.TextColor3 = getCurrentColor(ESP2_Settings.NameColorMode, ESP2_Settings.NameColor)
                            elements.Name.Visible = true
                        else elements.Name.Visible = false end
                        if ESP2_Settings.ShowHealth then
                            local health = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                            elements.Healthbar.Position = UDim2.new(0, pos.X - w/2 - 6, 0, pos.Y - h/2 + h * (1 - health))
                            elements.Healthbar.Size = UDim2.new(0, 2.5, 0, h * health)
                            elements.Healthbar.BackgroundColor3 = getCurrentColor(ESP2_Settings.HealthBarColorMode, ESP2_Settings.HealthBarColor)
                            elements.Healthbar.Visible = true
                            elements.BehindHealthbar.Position = UDim2.new(0, pos.X - w/2 - 6, 0, pos.Y - h/2)
                            elements.BehindHealthbar.Size = UDim2.new(0, 2.5, 0, h)
                            elements.BehindHealthbar.Visible = true
                            local hpPct = math.floor(hum.Health / hum.MaxHealth * 100)
                            elements.HealthText.Position = UDim2.new(0, pos.X - w/2 - 6, 0, pos.Y - h/2 + h * (1 - hpPct/100) + 3)
                            elements.HealthText.Text = tostring(hpPct)
                            elements.HealthText.Visible = (hum.Health < hum.MaxHealth)
                        else
                            elements.Healthbar.Visible = false
                            elements.BehindHealthbar.Visible = false
                            elements.HealthText.Visible = false
                        end
                    end
                end
            end
        end
        if shouldHide then
            for _, v in pairs(elements) do if v:IsA("GuiObject") then v.Visible = false end end
            if elements.Chams then elements.Chams.Enabled = false end
        end
    end
end

local function InitESP2()
    game.Players.PlayerAdded:Connect(function(plr) if plr ~= LocalPlayer then CreateESP2ForPlayer(plr) end end)
    game.Players.PlayerRemoving:Connect(DestroyESP2ForPlayer)
    for _, plr in ipairs(Players:GetPlayers()) do if plr ~= LocalPlayer then CreateESP2ForPlayer(plr) end end
    RunService.RenderStepped:Connect(UpdateESP2)
end

-- ==================== 夜视 ====================
local Lighting = game:GetService("Lighting")
local origSettings = {}
local function ToggleNightVision(on)
    if on then
        origSettings = { Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, FogColor = Lighting.FogColor, FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows, ClockTime = Lighting.ClockTime }
        Lighting.Brightness = 3
        Lighting.Ambient = Color3.new(1,1,1)
        Lighting.OutdoorAmbient = Color3.new(1,1,1)
        Lighting.FogColor = Color3.new(0,0,0)
        Lighting.FogEnd = 1e9
        Lighting.GlobalShadows = false
        Lighting.ClockTime = 12
    else
        for k, v in pairs(origSettings) do Lighting[k] = v end
    end
end

-- ==================== 热能 ====================
local thermalHighlights = {}
local function UpdateThermal()
    if not ThermalESP.enabled then
        for _, h in pairs(thermalHighlights) do pcall(function() h:Destroy() end) end
        thermalHighlights = {}
        return
    end
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        local char = player.Character
        if char then
            local skip = false
            if ESPConfig.teamCheck and IsFriend(player) then skip = true end
            if not skip and ESPConfig.teamCheck then
                local myTeam = getPlayerTeam(LocalPlayer)
                local targetTeam = getPlayerTeam(player)
                if myTeam == "D级" and table.find(FoundationTeams, targetTeam) and not hasWeapon(player) then skip = true end
            end
            if not skip and IsAlive(player) then
                if not thermalHighlights[player] then
                    local h = Instance.new("Highlight")
                    h.Name = "Thermal"
                    h.Adornee = char
                    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    h.FillTransparency = 0.5
                    h.OutlineTransparency = 0
                    h.OutlineColor = Color3.new(1,1,1)
                    h.Parent = char
                    thermalHighlights[player] = h
                end
                thermalHighlights[player].FillColor = ThermalESP.colorMode == "固定" and ThermalESP.color or getDynamicColor(ThermalESP.colorMode)
                thermalHighlights[player].Enabled = true
            else
                if thermalHighlights[player] then thermalHighlights[player]:Destroy(); thermalHighlights[player] = nil end
            end
        else
            if thermalHighlights[player] then thermalHighlights[player]:Destroy(); thermalHighlights[player] = nil end
        end
    end
end

-- ==================== 标签页菜单（悬浮按钮 + 底部标签 + 完整功能） ====================
local Menu = {
    ScreenGui = nil,
    MainFrame = nil,
    FloatButton = nil,
    IsOpen = false,
    CurrentTab = "自瞄",
    Tabs = {"自瞄", "透视", "其他"},
}

function Menu:Create()
    if self.ScreenGui then self.ScreenGui:Destroy() end
    local sg = Instance.new("ScreenGui")
    sg.Name = "SCP_Menu"
    sg.ResetOnSpawn = false
    sg.Parent = game:GetService("CoreGui")
    self.ScreenGui = sg

    -- 悬浮按钮（右下角）
    local floatBtn = Instance.new("ImageButton")
    floatBtn.Size = UDim2.new(0, 50, 0, 50)
    floatBtn.Position = UDim2.new(1, -65, 1, -70)
    floatBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    floatBtn.BackgroundTransparency = 0.2
    floatBtn.BorderSizePixel = 0
    floatBtn.Image = "rbxassetid://6023426926"
    floatBtn.ImageColor3 = Color3.fromRGB(255,255,255)
    floatBtn.Parent = sg
    self.FloatButton = floatBtn
    Instance.new("UICorner", floatBtn).CornerRadius = UDim.new(1,0)

    floatBtn.MouseButton1Click:Connect(function()
        self:Toggle()
    end)

    -- 主菜单面板
    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 320, 0, 440)
    main.Position = UDim2.new(0.5, -160, 0.5, -220)
    main.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
    main.BackgroundTransparency = 0.15
    main.BorderSizePixel = 0
    main.Visible = false
    main.Parent = sg
    self.MainFrame = main
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)

    -- 标题
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1,0,0,36)
    title.BackgroundTransparency = 1
    title.Text = "SCP:Roleplay 设置"
    title.TextColor3 = Color3.fromRGB(255,255,255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 18
    title.Parent = main

    -- 内容容器
    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -20, 1, -80)
    content.Position = UDim2.new(0, 10, 0, 40)
    content.BackgroundTransparency = 1
    content.Parent = main
    self.ContentFrame = content

    -- 底部标签栏
    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, -20, 0, 40)
    tabBar.Position = UDim2.new(0, 10, 1, -44)
    tabBar.BackgroundTransparency = 1
    tabBar.Parent = main

    local tabLayout = Instance.new("UIListLayout")
    tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    tabLayout.Padding = UDim.new(0, 15)
    tabLayout.Parent = tabBar

    for _, name in ipairs(self.Tabs) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 80, 0, 32)
        btn.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
        btn.BackgroundTransparency = 0.3
        btn.BorderSizePixel = 0
        btn.Text = name
        btn.TextColor3 = Color3.fromRGB(255,255,255)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 14
        btn.Parent = tabBar
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        btn.MouseButton1Click:Connect(function()
            self:SwitchTab(name)
        end)
    end

    self:SwitchTab("自瞄")
end

function Menu:SwitchTab(tabName)
    self.CurrentTab = tabName
    for _, child in pairs(self.ContentFrame:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end
    if tabName == "自瞄" then
        self:BuildAimTab()
    elseif tabName == "透视" then
        self:BuildESPTab()
    elseif tabName == "其他" then
        self:BuildOtherTab()
    end
end

-- 辅助控件函数
function Menu:AddToggle(parent, label, getter, setter)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1,0,0,38)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.65, -10, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(220,220,220)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 14
    lbl.Parent = frame

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 70, 0, 30)
    btn.Position = UDim2.new(1, -78, 0.5, -15)
    btn.BackgroundColor3 = getter() and Color3.fromRGB(0,170,100) or Color3.fromRGB(75,75,95)
    btn.Text = getter() and "开启" or "关闭"
    btn.TextColor3 = Color3.new(1,1,1)
    btn.TextSize = 13
    btn.Font = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)

    btn.MouseButton1Click:Connect(function()
        local newVal = not getter()
        setter(newVal)
        btn.BackgroundColor3 = newVal and Color3.fromRGB(0,170,100) or Color3.fromRGB(75,75,95)
        btn.Text = newVal and "开启" or "关闭"
    end)
end

function Menu:AddSlider(parent, label, min, max, getter, setter)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1,0,0,48)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -10, 0, 20)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label .. ": " .. tostring(getter())
    lbl.TextColor3 = Color3.fromRGB(220,220,220)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 14
    lbl.Parent = frame

    local slider = Instance.new("Slider")
    slider.Size = UDim2.new(0.8, 0, 0, 16)
    slider.Position = UDim2.new(0, 8, 0, 26)
    slider.MinValue = min
    slider.MaxValue = max
    slider.Value = getter()
    slider.Step = 1
    slider.BackgroundColor3 = Color3.fromRGB(60,60,75)
    slider.BorderSizePixel = 0
    slider.Parent = frame
    Instance.new("UICorner", slider).CornerRadius = UDim.new(0,4)

    slider:GetPropertyChangedSignal("Value"):Connect(function()
        local val = slider.Value
        setter(val)
        lbl.Text = label .. ": " .. tostring(val)
    end)
end

function Menu:AddDropdown(parent, label, options, getter, setter)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1,0,0,38)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.5, -10, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(220,220,220)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 14
    lbl.Parent = frame

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 110, 0, 30)
    btn.Position = UDim2.new(1, -118, 0.5, -15)
    btn.BackgroundColor3 = Color3.fromRGB(55,55,75)
    btn.Text = getter()
    btn.TextColor3 = Color3.new(1,1,1)
    btn.TextSize = 13
    btn.Font = Enum.Font.Gotham
    btn.BorderSizePixel = 0
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)

    local idx = 1
    for i, v in ipairs(options) do if v == getter() then idx = i; break end end
    btn.MouseButton1Click:Connect(function()
        idx = idx % #options + 1
        local selected = options[idx]
        btn.Text = selected
        setter(selected)
    end)
end

function Menu:BuildAimTab()
    local parent = self.ContentFrame
    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1,0,1,0)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0,0,0,500)
    scroll.Parent = parent
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0,8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        scroll.CanvasSize = UDim2.new(0,0,0, layout.AbsoluteContentSize.Y + 20)
    end)

    self:AddToggle(scroll, "开启自瞄", function() return AimConfig.fovlookAt end, function(v) AimConfig.fovlookAt = v end)
    self:AddToggle(scroll, "显示FOV圈", function() return showFOV end, function(v) showFOV = v; if fovCircle then fovCircle.Visible = v and AimConfig.fovlookAt end end)
    self:AddToggle(scroll, "队伍检测", function() return AimConfig.teamCheck end, function(v) AimConfig.teamCheck = v; ESPConfig.teamCheck = v end)
    self:AddToggle(scroll, "墙壁检测", function() return AimConfig.wallCheck end, function(v) AimConfig.wallCheck = v end)
    self:AddToggle(scroll, "活体检测", function() return AimConfig.aliveCheck end, function(v) AimConfig.aliveCheck = v end)
    self:AddToggle(scroll, "预判自瞄", function() return AimConfig.prejudgingselfsighting end, function(v) AimConfig.prejudgingselfsighting = v end)
    self:AddToggle(scroll, "自动开火", function() return AimConfig.autoFire end, function(v) AimConfig.autoFire = v end)
    self:AddSlider(scroll, "FOV大小", 10, 300, function() return AimConfig.fovsize end, function(v) AimConfig.fovsize = v; if fovCircle then fovCircle.Radius = v end end)
    self:AddSlider(scroll, "自瞄距离", 10, 500, function() return AimConfig.distance end, function(v) AimConfig.distance = v end)
    self:AddSlider(scroll, "平滑度", 1, 20, function() return AimConfig.smoothness end, function(v) AimConfig.smoothness = v end)
    self:AddDropdown(scroll, "优先模式", {"Smart","Distance","Crosshair"}, function() return AimConfig.priorityMode end, function(v) AimConfig.priorityMode = v end)
    self:AddDropdown(scroll, "自瞄类型", {"普通","强锁"}, function() return AimConfig.aimModeType end, function(v) AimConfig.aimModeType = v end)
    self:AddDropdown(scroll, "瞄准部位", BodyPartDisplay, function() return currentBodyPart end, function(v) currentBodyPart = v end)
end

function Menu:BuildESPTab()
    local parent = self.ContentFrame
    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1,0,1,0)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0,0,0,600)
    scroll.Parent = parent
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0,8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        scroll.CanvasSize = UDim2.new(0,0,0, layout.AbsoluteContentSize.Y + 20)
    end)

    self:AddToggle(scroll, "ESP总开关", function() return ESPConfig.enabled end, function(v) ESPConfig.enabled = v end)
    self:AddToggle(scroll, "身体方框", function() return ESPConfig.showBox end, function(v) ESPConfig.showBox = v end)
    self:AddToggle(scroll, "血量显示", function() return ESPConfig.showHealth end, function(v) ESPConfig.showHealth = v end)
    self:AddToggle(scroll, "用户名显示", function() return ESPConfig.showName end, function(v) ESPConfig.showName = v end)
    self:AddToggle(scroll, "距离显示", function() return ESPConfig.showDistance end, function(v) ESPConfig.showDistance = v end)
    self:AddToggle(scroll, "天线(射线)", function() return ESPConfig.showTracer end, function(v) ESPConfig.showTracer = v end)
    self:AddToggle(scroll, "头部圆圈", function() return ESPConfig.showHeadCircle end, function(v) ESPConfig.showHeadCircle = v end)
    self:AddToggle(scroll, "队伍检测(同队不显示)", function() return ESPConfig.teamCheck end, function(v) ESPConfig.teamCheck = v; AimConfig.teamCheck = v end)

    self:AddToggle(scroll, "ESP2总开关", function() return ESP2_Settings.Enabled end, function(v) ESP2_Settings.Enabled = v; if v then CreateESP2ScreenGui(); InitESP2() end end)
    self:AddToggle(scroll, "ESP2方框", function() return ESP2_Settings.ShowBox end, function(v) ESP2_Settings.ShowBox = v end)
    self:AddToggle(scroll, "ESP2名字", function() return ESP2_Settings.ShowName end, function(v) ESP2_Settings.ShowName = v end)
    self:AddToggle(scroll, "ESP2血量", function() return ESP2_Settings.ShowHealth end, function(v) ESP2_Settings.ShowHealth = v end)
    self:AddToggle(scroll, "ESP2上色(Chams)", function() return ESP2_Settings.ShowChams end, function(v) ESP2_Settings.ShowChams = v end)
    self:AddSlider(scroll, "ESP2最大距离", 50, 5000, function() return ESP2_Settings.MaxDistance end, function(v) ESP2_Settings.MaxDistance = v end)
end

function Menu:BuildOtherTab()
    local parent = self.ContentFrame
    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1,0,1,0)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0,0,0,500)
    scroll.Parent = parent
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0,8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        scroll.CanvasSize = UDim2.new(0,0,0, layout.AbsoluteContentSize.Y + 20)
    end)

    self:AddToggle(scroll, "夜视", function() return NightVision.enabled end, function(v) NightVision.enabled = v; ToggleNightVision(v) end)
    self:AddToggle(scroll, "热能透视", function() return ThermalESP.enabled end, function(v) ThermalESP.enabled = v; UpdateThermal() end)
    self:AddToggle(scroll, "小窗人物信息", function() return PanelConfig.enabled end, function(v) PanelConfig.enabled = v end)
    self:AddToggle(scroll, "粒子特效", function() return ParticleConfig.enabled end, function(v) ParticleConfig.enabled = v end)
    self:AddDropdown(scroll, "粒子形状", ParticleShapes, function() return ParticleConfig.shape end, function(v) ParticleConfig.shape = v end)
    self:AddSlider(scroll, "粒子数量", 5, 20, function() return ParticleConfig.count end, function(v) ParticleConfig.count = v end)
    self:AddSlider(scroll, "粒子大小(px)", 5, 30, function() return ParticleConfig.size end, function(v) ParticleConfig.size = v end)
    -- 颜色模式（简化，只保留固定和循环色相）
    self:AddDropdown(scroll, "粒子颜色模式", {"固定","循环色相"}, function() return ParticleConfig.colorMode end, function(v) ParticleConfig.colorMode = v end)
end

function Menu:Toggle()
    self.IsOpen = not self.IsOpen
    self.MainFrame.Visible = self.IsOpen
    if self.IsOpen then self:SwitchTab(self.CurrentTab) end
end

local menu = Menu
menu:Create()

-- ==================== 快捷键 ====================
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.Q then
        AimConfig.fovlookAt = not AimConfig.fovlookAt
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "自瞄",
            Text = AimConfig.fovlookAt and "已开启" or "已关闭",
            Duration = 2
        })
    end
    if input.KeyCode == Enum.KeyCode.M then
        menu:Toggle()
    end
end)

-- ==================== 主循环 ====================
CreateFOV()
RunService.RenderStepped:Connect(function()
    if AimConfig.fovlookAt then
        local target = GetBestTarget()
        if target then
            AimAt(target)
            UpdateRedLine(target)
        else
            if redLine then redLine.Visible = false end
        end
        UpdateTextDrawings()
    else
        if redLine then redLine.Visible = false end
        UpdateTextDrawings()
    end
    UpdateFOV()
    UpdateESP()
    if ThermalESP.enabled then UpdateThermal() end
end)

game:GetService("StarterGui"):SetCore("SendNotification", {
    Title = "SCP:Roleplay 完整智能版加载成功",
    Text = "按 Q 开关自瞄 | 按 M 开关菜单",
    Duration = 5
})

print("★ SCP:Roleplay 完整智能版加载成功 ★")
print("按 Q 开关自瞄，按 M 开关菜单")