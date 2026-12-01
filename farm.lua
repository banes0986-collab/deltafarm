-- DeltaFarm v2.0 | Blox Fruits | Optimized + Animated GUI
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera

local cfg = {
    autofarm    = true,
    farm_m1     = true,
    farm_skills = true,
    farm_bones  = true,
    target_range= 40,
    auto_tp     = true,
    pvp_farm    = false,
    aimbot      = false,
    aim_assist  = false,
    aimbot_fov  = 120,
    aimbot_smooth = 0.18,
    aimbot_bone = "Head",
    aimbot_key  = Enum.KeyCode.Q,
    esp         = true,
    esp_box     = true,
    esp_name    = true,
    esp_health  = true,
    esp_distance= true,
    menu_key    = Enum.KeyCode.Insert,
}

-- ═══════════════════════════════════════
--  UTIL
-- ═══════════════════════════════════════
local function w2s(pos)
    local s, v = cam:WorldToViewportPoint(pos)
    return Vector2.new(s.X, s.Y), v > 0
end
local function getRoot(p)
    local c = p and (p.Character or p)
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function getHum(p)
    local c = p and (p.Character or p)
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function isAlive(e)
    local h = getHum(e); return h and h.Health > 0
end
local function isMob(m)
    if not m:IsA("Model") then return false end
    local h = m:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return false end
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl.Character == m then return false end
    end
    return m:FindFirstChild("HumanoidRootPart") ~= nil
end

-- ═══════════════════════════════════════
--  CACHED MOB SCAN (her 0.5s bir tara)
-- ═══════════════════════════════════════
local mobCache = {}
local lastScan = 0
local function scanMobs()
    local t = tick()
    if t - lastScan < 0.5 then return end
    lastScan = t
    mobCache = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isMob(obj) then
            table.insert(mobCache, obj)
        end
    end
end

local function getNearestMob()
    local lroot = getRoot(lp)
    if not lroot then return nil end
    local best, bestDist = nil, cfg.target_range
    for _, obj in ipairs(mobCache) do
        local root = obj:FindFirstChild("HumanoidRootPart")
        if root then
            local d = (lroot.Position - root.Position).Magnitude
            if d < bestDist then bestDist = d; best = obj end
        end
    end
    return best
end

local function getNearestPlayer()
    local lroot = getRoot(lp)
    if not lroot then return nil end
    local best, bestDist = nil, math.huge
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= lp and isAlive(pl) then
            local root = getRoot(pl)
            if root then
                local d = (lroot.Position - root.Position).Magnitude
                if d < bestDist then bestDist = d; best = pl end
            end
        end
    end
    return best
end

-- ═══════════════════════════════════════
--  FARM
-- ═══════════════════════════════════════
local function tpTo(model)
    local root = model:FindFirstChild("HumanoidRootPart")
    local lroot = getRoot(lp)
    if root and lroot then
        lroot.CFrame = CFrame.new(root.Position + Vector3.new(0,3,0))
    end
end

local function fireM1()
    local char = lp.Character; if not char then return end
    local tool = char:FindFirstChildOfClass("Tool"); if not tool then return end
    local re = tool:FindFirstChildOfClass("RemoteEvent")
    if re then re:FireServer("M1")
    else local a = tool:FindFirstChild("Activate"); if a then a:FireServer() end end
end

local function fireSkill(slot)
    local keys = {Enum.KeyCode.Z,Enum.KeyCode.X,Enum.KeyCode.C,Enum.KeyCode.V}
    if not keys[slot] then return end
    game:GetService("VirtualInputManager"):SendKeyEvent(true, keys[slot], false, game)
    task.wait(0.05)
    game:GetService("VirtualInputManager"):SendKeyEvent(false, keys[slot], false, game)
end

local function collectBones()
    local lroot = getRoot(lp); if not lroot then return end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name:lower():find("bone") then
            local pos
            if obj:IsA("BasePart") then pos = obj.Position
            elseif obj:IsA("Model") and obj.PrimaryPart then pos = obj.PrimaryPart.Position end
            if pos then lroot.CFrame = CFrame.new(pos); task.wait(0.08) end
        end
    end
end

local skillTimer = 0
RunService.Heartbeat:Connect(function(dt)
    scanMobs()
    if not cfg.autofarm then return end
    local hum = getHum(lp); if not hum or hum.Health <= 0 then return end
    local mob = getNearestMob()
    if mob then
        if cfg.auto_tp then tpTo(mob) end
        if cfg.farm_m1 then fireM1() end
        skillTimer = skillTimer + dt
        if cfg.farm_skills and skillTimer > 2 then
            skillTimer = 0
            for i=1,4 do fireSkill(i); task.wait(0.25) end
        end
    else
        if cfg.farm_bones then collectBones() end
    end
end)

-- ═══════════════════════════════════════
--  AIMBOT
-- ═══════════════════════════════════════
RunService.RenderStepped:Connect(function()
    if not cfg.aimbot and not cfg.aim_assist then return end
    if cfg.aimbot and not UserInputService:IsKeyDown(cfg.aimbot_key) then return end
    local target = getNearestPlayer() or getNearestMob()
    if not target then return end
    local char = target.Character or target
    local bone = char:FindFirstChild(cfg.aimbot_bone) or char:FindFirstChild("HumanoidRootPart")
    if not bone then return end
    local sp, onScreen = w2s(bone.Position)
    if not onScreen then return end
    local center = Vector2.new(cam.ViewportSize.X/2, cam.ViewportSize.Y/2)
    local delta = sp - center
    if delta.Magnitude > cfg.aimbot_fov then return end
    local smooth = cfg.aim_assist and 0.07 or cfg.aimbot_smooth
    mousemoverel(delta.X * smooth, delta.Y * smooth)
end)

-- ═══════════════════════════════════════
--  ESP (Heartbeat, throttled per entity)
-- ═══════════════════════════════════════
local espCache = {}
local function mkDraw(t, props)
    local d = Drawing.new(t)
    for k,v in pairs(props) do d[k]=v end
    return d
end

RunService.Heartbeat:Connect(function()
    if not cfg.esp then
        for _, t in pairs(espCache) do
            for _, d in pairs(t) do if d.Remove then d:Remove() end end
        end
        espCache = {}
        return
    end

    local all = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= lp and pl.Character then
            local h = getHum(pl)
            table.insert(all, {model=pl.Character, name=pl.Name, isPlayer=true,
                health=h and h.Health, maxhealth=h and h.MaxHealth})
        end
    end
    for _, obj in ipairs(mobCache) do
        local h = obj:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 then
            table.insert(all, {model=obj, name=obj.Name, isPlayer=false,
                health=h.Health, maxhealth=h.MaxHealth})
        end
    end

    local alive = {}
    for _, e in ipairs(all) do alive[tostring(e.model)] = true end
    for key in pairs(espCache) do
        if not alive[key] then
            for _, d in pairs(espCache[key]) do if d.Remove then d:Remove() end end
            espCache[key] = nil
        end
    end

    local lroot = getRoot(lp)
    for _, e in ipairs(all) do
        local root = e.model:FindFirstChild("HumanoidRootPart")
        if not root then continue end
        local key = tostring(e.model)
        if not espCache[key] then
            espCache[key] = {
                box    = mkDraw("Square",{Visible=false,Color=Color3.fromRGB(255,50,50),Thickness=1,Filled=false}),
                name   = mkDraw("Text",  {Visible=false,Color=Color3.fromRGB(255,255,255),Size=13,Center=true,Outline=true}),
                health = mkDraw("Text",  {Visible=false,Color=Color3.fromRGB(50,255,50),Size=12,Center=true,Outline=true}),
                dist   = mkDraw("Text",  {Visible=false,Color=Color3.fromRGB(180,200,255),Size=11,Center=true,Outline=true}),
            }
        end
        local d = espCache[key]
        local tp, tv = w2s(root.Position + Vector3.new(0,3,0))
        local bp, bv = w2s(root.Position - Vector3.new(0,3,0))
        if tv and bv then
            local h = math.abs(tp.Y - bp.Y)
            local w = h * 0.5
            if cfg.esp_box then
                d.box.Size=Vector2.new(w,h); d.box.Position=Vector2.new(tp.X-w/2,tp.Y)
                d.box.Color = e.isPlayer and Color3.fromRGB(255,50,50) or Color3.fromRGB(255,165,0)
                d.box.Visible=true
            else d.box.Visible=false end
            if cfg.esp_name then
                d.name.Text=e.name; d.name.Position=Vector2.new(tp.X,tp.Y-15); d.name.Visible=true
            else d.name.Visible=false end
            if cfg.esp_health and e.health then
                d.health.Text=string.format("HP %d/%d",math.floor(e.health),math.floor(e.maxhealth or 100))
                d.health.Position=Vector2.new(tp.X,bp.Y+2); d.health.Visible=true
            else d.health.Visible=false end
            if cfg.esp_distance and lroot then
                local dst=math.floor((lroot.Position-root.Position).Magnitude)
                d.dist.Text=dst.."m"; d.dist.Position=Vector2.new(tp.X,bp.Y+15); d.dist.Visible=true
            else d.dist.Visible=false end
        else
            for _,dr in pairs(d) do dr.Visible=false end
        end
    end
end)

-- ═══════════════════════════════════════
--  GUI
-- ═══════════════════════════════════════
local sg = Instance.new("ScreenGui")
sg.Name = "DeltaFarm"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.IgnoreGuiInset = true
local ok = pcall(function() sg.Parent = game:GetService("CoreGui") end)
if not ok or not sg.Parent then sg.Parent = lp:WaitForChild("PlayerGui") end

-- Renk paleti
local C = {
    bg      = Color3.fromRGB(12,12,18),
    panel   = Color3.fromRGB(20,20,30),
    tab     = Color3.fromRGB(16,16,24),
    tabSel  = Color3.fromRGB(28,28,42),
    accent  = Color3.fromRGB(255,180,40),
    accent2 = Color3.fromRGB(100,180,255),
    on      = Color3.fromRGB(50,210,100),
    off     = Color3.fromRGB(70,70,85),
    text    = Color3.fromRGB(220,220,230),
    sub     = Color3.fromRGB(140,140,160),
    danger  = Color3.fromRGB(220,60,60),
}

local function tween(obj, props, t, style, dir)
    TweenService:Create(obj,
        TweenInfo.new(t or 0.2, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
        props):Play()
end

local function corner(parent, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 6); c.Parent = parent
end
local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke"); s.Color = color or Color3.fromRGB(50,50,70)
    s.Thickness = thickness or 1; s.Parent = parent
end
local function gradient(parent, c0, c1, rotation)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(c0, c1)
    g.Rotation = rotation or 90
    g.Parent = parent
end

-- Ana çerçeve
local main = Instance.new("Frame")
main.Size = UDim2.new(0,360,0,460)
main.Position = UDim2.new(0.5,-180,0.5,-230)
main.BackgroundColor3 = C.bg
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Parent = sg
corner(main, 10)
stroke(main, Color3.fromRGB(40,40,60), 1.5)

-- Başlangıç animasyonu
main.Size = UDim2.new(0,0,0,0)
main.Position = UDim2.new(0.5,0,0.5,0)
tween(main, {
    Size = UDim2.new(0,360,0,460),
    Position = UDim2.new(0.5,-180,0.5,-230)
}, 0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- Header gradient
local header = Instance.new("Frame")
header.Size = UDim2.new(1,0,0,48)
header.BackgroundColor3 = Color3.fromRGB(25,25,38)
header.BorderSizePixel = 0
header.Parent = main
corner(header, 10)
gradient(header,
    Color3.fromRGB(30,30,50),
    Color3.fromRGB(18,18,30))

-- Header accent line
local accentLine = Instance.new("Frame")
accentLine.Size = UDim2.new(0,60,0,2)
accentLine.Position = UDim2.new(0,14,1,-1)
accentLine.BackgroundColor3 = C.accent
accentLine.BorderSizePixel = 0
accentLine.Parent = header
corner(accentLine, 2)
gradient(accentLine, C.accent, C.accent2)

-- Logo dot
local dot = Instance.new("Frame")
dot.Size = UDim2.new(0,8,0,8)
dot.Position = UDim2.new(0,14,0.5,-4)
dot.BackgroundColor3 = C.accent
dot.BorderSizePixel = 0
dot.Parent = header
corner(dot, 4)

-- Pulse animasyonu
local function pulse()
    tween(dot, {BackgroundColor3 = C.accent2}, 0.8)
    task.delay(0.8, function()
        tween(dot, {BackgroundColor3 = C.accent}, 0.8)
        task.delay(0.8, pulse)
    end)
end
pulse()

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(1,-50,1,0)
titleLbl.Position = UDim2.new(0,28,0,0)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "Delta AutoFarm"
titleLbl.TextColor3 = Color3.fromRGB(240,240,250)
titleLbl.TextSize = 15
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Parent = header

local subLbl = Instance.new("TextLabel")
subLbl.Size = UDim2.new(1,-50,0,14)
subLbl.Position = UDim2.new(0,28,0,28)
subLbl.BackgroundTransparency = 1
subLbl.Text = "Blox Fruits  •  v2.0"
subLbl.TextColor3 = C.sub
subLbl.TextSize = 11
subLbl.Font = Enum.Font.Gotham
subLbl.TextXAlignment = Enum.TextXAlignment.Left
subLbl.Parent = header

-- Kapat butonu
local xBtn = Instance.new("TextButton")
xBtn.Size = UDim2.new(0,28,0,28)
xBtn.Position = UDim2.new(1,-38,0.5,-14)
xBtn.BackgroundColor3 = Color3.fromRGB(180,50,50)
xBtn.Text = "✕"
xBtn.TextColor3 = Color3.fromRGB(255,255,255)
xBtn.TextSize = 13
xBtn.Font = Enum.Font.GothamBold
xBtn.BorderSizePixel = 0
xBtn.Parent = header
corner(xBtn, 6)
xBtn.MouseButton1Click:Connect(function()
    tween(main, {Size=UDim2.new(0,0,0,0), Position=UDim2.new(0.5,0,0.5,0)},
        0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    task.delay(0.3, function() main.Visible = false end)
end)
xBtn.MouseEnter:Connect(function() tween(xBtn, {BackgroundColor3=Color3.fromRGB(220,70,70)}, 0.1) end)
xBtn.MouseLeave:Connect(function() tween(xBtn, {BackgroundColor3=Color3.fromRGB(180,50,50)}, 0.1) end)

-- Tab bar
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1,0,0,36)
tabBar.Position = UDim2.new(0,0,0,48)
tabBar.BackgroundColor3 = C.tab
tabBar.BorderSizePixel = 0
tabBar.Parent = main

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Parent = tabBar

-- Ayraç
local divider = Instance.new("Frame")
divider.Size = UDim2.new(1,0,0,1)
divider.Position = UDim2.new(0,0,0,84)
divider.BackgroundColor3 = Color3.fromRGB(35,35,52)
divider.BorderSizePixel = 0
divider.Parent = main

-- İçerik alanı
local content = Instance.new("Frame")
content.Size = UDim2.new(1,-16,1,-92)
content.Position = UDim2.new(0,8,0,88)
content.BackgroundTransparency = 1
content.Parent = main

local tabFrames = {}
local tabButtons = {}
local tabNames = {"FARM","AIMBOT","ESP","MISC"}
local activeTab = nil

-- Indicator bar (tab altında kayan çizgi)
local tabIndicator = Instance.new("Frame")
tabIndicator.Size = UDim2.new(0,60,0,2)
tabIndicator.Position = UDim2.new(0,0,1,-2)
tabIndicator.BackgroundColor3 = C.accent
tabIndicator.BorderSizePixel = 0
tabIndicator.Parent = tabBar
corner(tabIndicator, 2)
gradient(tabIndicator, C.accent, C.accent2)

local function switchTab(name)
    for n, f in pairs(tabFrames) do
        if n == name then
            f.Visible = true
            tween(f, {Position=UDim2.new(0,0,0,0)}, 0.15)
        else
            f.Visible = false
        end
    end
    for n, b in pairs(tabButtons) do
        if n == name then
            tween(b, {TextColor3=C.accent}, 0.15)
            tween(tabIndicator, {Position=UDim2.new(0, b.AbsolutePosition.X - tabBar.AbsolutePosition.X, 1, -2),
                Size=UDim2.new(0, b.AbsoluteSize.X, 0, 2)}, 0.2, Enum.EasingStyle.Quad)
        else
            tween(b, {TextColor3=C.sub}, 0.15)
        end
    end
    activeTab = name
end

for _, name in ipairs(tabNames) do
    local f = Instance.new("ScrollingFrame")
    f.Size = UDim2.new(1,0,1,0)
    f.Position = UDim2.new(0,0,0,0)
    f.BackgroundTransparency = 1
    f.ScrollBarThickness = 2
    f.ScrollBarImageColor3 = Color3.fromRGB(80,80,110)
    f.CanvasSize = UDim2.new(0,0,0,350)
    f.Visible = false
    f.Parent = content
    tabFrames[name] = f

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0,90,1,0)
    btn.BackgroundTransparency = 1
    btn.Text = name
    btn.TextColor3 = C.sub
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.Parent = tabBar
    tabButtons[name] = btn

    btn.MouseButton1Click:Connect(function() switchTab(name) end)
    btn.MouseEnter:Connect(function()
        if activeTab ~= name then tween(btn,{TextColor3=C.text},0.1) end
    end)
    btn.MouseLeave:Connect(function()
        if activeTab ~= name then tween(btn,{TextColor3=C.sub},0.1) end
    end)
end

-- Toggle builder
local function makeToggle(parent, label, desc, cfgKey, y)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1,0,0,52)
    row.Position = UDim2.new(0,0,0,y)
    row.BackgroundColor3 = C.panel
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row, 7)
    stroke(row, Color3.fromRGB(35,35,52))

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1,-70,0,22)
    lbl.Position = UDim2.new(0,12,0,8)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = C.text
    lbl.TextSize = 13
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    if desc then
        local sub = Instance.new("TextLabel")
        sub.Size = UDim2.new(1,-70,0,16)
        sub.Position = UDim2.new(0,12,0,30)
        sub.BackgroundTransparency = 1
        sub.Text = desc
        sub.TextColor3 = C.sub
        sub.TextSize = 11
        sub.Font = Enum.Font.Gotham
        sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.Parent = row
    end

    -- Toggle pill
    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0,44,0,24)
    pill.Position = UDim2.new(1,-54,0.5,-12)
    pill.BackgroundColor3 = cfg[cfgKey] and C.on or C.off
    pill.BorderSizePixel = 0
    pill.Parent = row
    corner(pill, 12)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0,18,0,18)
    knob.Position = cfg[cfgKey] and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9)
    knob.BackgroundColor3 = Color3.fromRGB(255,255,255)
    knob.BorderSizePixel = 0
    knob.Parent = pill
    corner(knob, 9)

    local clickZone = Instance.new("TextButton")
    clickZone.Size = UDim2.new(1,0,1,0)
    clickZone.BackgroundTransparency = 1
    clickZone.Text = ""
    clickZone.Parent = row

    clickZone.MouseButton1Click:Connect(function()
        cfg[cfgKey] = not cfg[cfgKey]
        if cfg[cfgKey] then
            tween(pill, {BackgroundColor3=C.on}, 0.15)
            tween(knob, {Position=UDim2.new(1,-21,0.5,-9)}, 0.15, Enum.EasingStyle.Back)
        else
            tween(pill, {BackgroundColor3=C.off}, 0.15)
            tween(knob, {Position=UDim2.new(0,3,0.5,-9)}, 0.15, Enum.EasingStyle.Back)
        end
    end)

    row.MouseEnter:Connect(function() tween(row,{BackgroundColor3=Color3.fromRGB(26,26,38)},0.1) end)
    row.MouseLeave:Connect(function() tween(row,{BackgroundColor3=C.panel},0.1) end)
end

-- Slider builder
local function makeSlider(parent, label, cfgKey, min, max, y)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1,0,0,60)
    row.Position = UDim2.new(0,0,0,y)
    row.BackgroundColor3 = C.panel
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row,7)
    stroke(row, Color3.fromRGB(35,35,52))

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.6,0,0,20)
    lbl.Position = UDim2.new(0,12,0,8)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = C.text
    lbl.TextSize = 13
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.new(0.4,0,0,20)
    valLbl.Position = UDim2.new(0.6,0,0,8)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = tostring(cfg[cfgKey])
    valLbl.TextColor3 = C.accent
    valLbl.TextSize = 13
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Parent = row

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1,-24,0,6)
    track.Position = UDim2.new(0,12,0,38)
    track.BackgroundColor3 = Color3.fromRGB(40,40,58)
    track.BorderSizePixel = 0
    track.Parent = row
    corner(track,3)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((cfg[cfgKey]-min)/(max-min),0,1,0)
    fill.BackgroundColor3 = C.accent
    fill.BorderSizePixel = 0
    fill.Parent = track
    corner(fill,3)
    gradient(fill, C.accent, C.accent2)

    local dragging = false
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1,0,1,0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = track
    btn.MouseButton1Down:Connect(function() dragging = true end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    RunService.RenderStepped:Connect(function()
        if not dragging then return end
        local mouse = UserInputService:GetMouseLocation()
        local abs = track.AbsolutePosition; local sz = track.AbsoluteSize
        local t = math.clamp((mouse.X-abs.X)/sz.X,0,1)
        cfg[cfgKey] = math.floor(min + t*(max-min))
        fill.Size = UDim2.new(t,0,1,0)
        valLbl.Text = tostring(cfg[cfgKey])
    end)
end

-- Section header
local function makeSection(parent, label, y)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1,0,0,20)
    lbl.Position = UDim2.new(0,0,0,y)
    lbl.BackgroundTransparency = 1
    lbl.Text = "  " .. label
    lbl.TextColor3 = C.accent
    lbl.TextSize = 11
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parent
end

-- ═══════════ FARM TAB ═══════════
local ft = tabFrames["FARM"]
makeSection(ft, "GENEL",         2)
makeToggle(ft,  "Auto Farm",    "Moblara otomatik saldır",   "autofarm",    24)
makeToggle(ft,  "Auto Teleport","Moba ışınlan",              "auto_tp",     80)
makeSection(ft, "SALDIRI",      138)
makeToggle(ft,  "Farm M1",      "Yakın dövüş / meyve M1",   "farm_m1",    160)
makeToggle(ft,  "Farm Skills",  "Z X C V skilleri kullan",  "farm_skills", 216)
makeSection(ft, "TOPLAMA",      274)
makeToggle(ft,  "Collect Bones","Öldükten sonra kemik topla","farm_bones",  296)
makeToggle(ft,  "PVP Zone Farm","PVP bölgesinde farm",       "pvp_farm",    352)

-- ═══════════ AIMBOT TAB ═══════════
local at = tabFrames["AIMBOT"]
makeSection(at, "AIMBOT",         2)
makeToggle(at,  "Aimbot",        "Q basılıyken aktif",        "aimbot",      24)
makeToggle(at,  "Aim Assist",    "Sürekli yumuşak hedef",     "aim_assist",  80)
makeSection(at, "AYARLAR",      138)
makeSlider(at,  "FOV",           "aimbot_fov",  10, 300,      160)
makeSlider(at,  "Smooth",        "aimbot_smooth_x100", 1, 100, 224) -- 0.01-1.00

-- bone selector
local boneRow = Instance.new("Frame")
boneRow.Size = UDim2.new(1,0,0,52)
boneRow.Position = UDim2.new(0,0,0,288)
boneRow.BackgroundColor3 = C.panel
boneRow.BorderSizePixel = 0
boneRow.Parent = at
corner(boneRow,7)
stroke(boneRow, Color3.fromRGB(35,35,52))

local boneLbl = Instance.new("TextLabel")
boneLbl.Size = UDim2.new(0.5,0,0,22)
boneLbl.Position = UDim2.new(0,12,0,8)
boneLbl.BackgroundTransparency = 1
boneLbl.Text = "Target Bone"
boneLbl.TextColor3 = C.text
boneLbl.TextSize = 13
boneLbl.Font = Enum.Font.GothamBold
boneLbl.TextXAlignment = Enum.TextXAlignment.Left
boneLbl.Parent = boneRow

local boneVal = Instance.new("TextButton")
boneVal.Size = UDim2.new(0,110,0,26)
boneVal.Position = UDim2.new(1,-122,0.5,-13)
boneVal.BackgroundColor3 = Color3.fromRGB(35,35,55)
boneVal.Text = cfg.aimbot_bone
boneVal.TextColor3 = C.accent2
boneVal.TextSize = 12
boneVal.Font = Enum.Font.GothamBold
boneVal.BorderSizePixel = 0
boneVal.Parent = boneRow
corner(boneVal,5)
stroke(boneVal, Color3.fromRGB(50,50,80))

local boneList = {"Head","HumanoidRootPart","Torso","UpperTorso"}
local boneIdx = 1
boneVal.MouseButton1Click:Connect(function()
    boneIdx = boneIdx % #boneList + 1
    cfg.aimbot_bone = boneList[boneIdx]
    boneVal.Text = cfg.aimbot_bone
    tween(boneVal, {BackgroundColor3=Color3.fromRGB(50,50,80)}, 0.05)
    task.delay(0.05, function() tween(boneVal,{BackgroundColor3=Color3.fromRGB(35,35,55)},0.1) end)
end)

-- smooth fix (slider 1-100 → 0.01-1.00)
cfg.aimbot_smooth_x100 = math.floor(cfg.aimbot_smooth * 100)
RunService.Heartbeat:Connect(function()
    cfg.aimbot_smooth = cfg.aimbot_smooth_x100 / 100
end)

-- ═══════════ ESP TAB ═══════════
local et = tabFrames["ESP"]
makeSection(et, "ESP",             2)
makeToggle(et,  "ESP Aktif",      "Tüm ESP'yi aç/kapat",      "esp",          24)
makeToggle(et,  "ESP Box",        "Dikdörtgen kutu",           "esp_box",      80)
makeToggle(et,  "ESP İsim",       "Oyuncu / mob ismi",         "esp_name",    136)
makeToggle(et,  "ESP Can",        "HP göster",                 "esp_health",  192)
makeToggle(et,  "ESP Mesafe",     "Metre cinsinden",           "esp_distance",248)

-- ═══════════ MISC TAB ═══════════
local mt = tabFrames["MISC"]

local infoBox = Instance.new("Frame")
infoBox.Size = UDim2.new(1,0,0,100)
infoBox.Position = UDim2.new(0,0,0,4)
infoBox.BackgroundColor3 = C.panel
infoBox.BorderSizePixel = 0
infoBox.Parent = mt
corner(infoBox,7)
stroke(infoBox, Color3.fromRGB(35,35,52))

local infoTxt = Instance.new("TextLabel")
infoTxt.Size = UDim2.new(1,-20,1,-16)
infoTxt.Position = UDim2.new(0,10,0,8)
infoTxt.BackgroundTransparency = 1
infoTxt.Text = "INSERT  →  Menü aç / kapat\nQ (basılı tut)  →  Aimbot\nFarm açıksa otomatik başlar\n\nDeltaFarm v2.0 — Optimized"
infoTxt.TextColor3 = C.sub
infoTxt.TextSize = 12
infoTxt.Font = Enum.Font.Gotham
infoTxt.TextWrapped = true
infoTxt.TextXAlignment = Enum.TextXAlignment.Left
infoTxt.TextYAlignment = Enum.TextYAlignment.Top
infoTxt.Parent = infoBox

-- Status göstergesi
local statusRow = Instance.new("Frame")
statusRow.Size = UDim2.new(1,0,0,42)
statusRow.Position = UDim2.new(0,0,0,112)
statusRow.BackgroundColor3 = C.panel
statusRow.BorderSizePixel = 0
statusRow.Parent = mt
corner(statusRow,7)
stroke(statusRow, Color3.fromRGB(35,35,52))

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.new(0,8,0,8)
statusDot.Position = UDim2.new(0,12,0.5,-4)
statusDot.BackgroundColor3 = C.on
statusDot.BorderSizePixel = 0
statusDot.Parent = statusRow
corner(statusDot,4)

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1,-30,1,0)
statusLbl.Position = UDim2.new(0,26,0,0)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "Script aktif • Farm: ON"
statusLbl.TextColor3 = C.text
statusLbl.TextSize = 12
statusLbl.Font = Enum.Font.Gotham
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.Parent = statusRow

RunService.Heartbeat:Connect(function()
    statusLbl.Text = "Script aktif  •  Farm: "..(cfg.autofarm and "ON" or "OFF").."  •  ESP: "..(cfg.esp and "ON" or "OFF")
    statusDot.BackgroundColor3 = cfg.autofarm and C.on or C.danger
end)

-- ═══════════ INSERT TOGGLE ═══════════
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == cfg.menu_key then
        if main.Visible then
            tween(main, {Size=UDim2.new(0,0,0,0), Position=UDim2.new(0.5,0,0.5,0)},
                0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
            task.delay(0.25, function() main.Visible = false end)
        else
            main.Visible = true
            main.Size = UDim2.new(0,0,0,0)
            main.Position = UDim2.new(0.5,0,0.5,0)
            tween(main, {Size=UDim2.new(0,360,0,460), Position=UDim2.new(0.5,-180,0.5,-230)},
                0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        end
    end
end)

-- İlk tab
task.defer(function()
    switchTab("FARM")
end)

print("[DeltaFarm v2.0] Yuklendi. INSERT = menu.")
