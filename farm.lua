-- KitsuneHub v2.0 | Blox Fruits
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local VIM              = game:GetService("VirtualInputManager")
local lp               = Players.LocalPlayer
local cam              = workspace.CurrentCamera

-- ══════════════════════════════════════
--  CONFIG
-- ══════════════════════════════════════
local cfg = {
    autofarm      = false,
    auto_tp       = true,
    farm_m1       = true,
    farm_skills   = true,
    auto_bone     = false,
    kill_range    = 15,
    skill_cd      = 2.0,

    fruit_tp      = false,
    fruit_eat     = false,
    fruit_range   = 500,

    aimbot        = false,
    aim_assist    = false,
    silent_aim    = false,
    aimbot_fov    = 360,
    aimbot_smooth = 10,
    aimbot_bone   = "Head",

    esp           = false,
    esp_box       = true,
    esp_name      = true,
    esp_health    = true,
    esp_distance  = true,
    esp_level     = true,
    esp_fruit     = true,

    menu_key      = Enum.KeyCode.Insert,
}

-- ══════════════════════════════════════
--  ISLAND TABLE
-- ══════════════════════════════════════
local ISLANDS = {
    {0,   15,  Vector3.new(977,   124, 1430),  "Starter Island"},
    {15,  30,  Vector3.new(-1748, 8,  -423),   "Jungle"},
    {30,  60,  Vector3.new(-3084, 8,  3310),   "Pirate Village"},
    {60,  90,  Vector3.new(5016,  8,  -3827),  "Desert"},
    {90,  120, Vector3.new(-376,  8,  6300),   "Snow Mountain"},
    {120, 150, Vector3.new(-3680, 8,  876),    "Marine Fortress"},
    {150, 190, Vector3.new(4230,  8,  -3010),  "Skylands"},
    {190, 250, Vector3.new(-2700, 8,  -1900),  "Prison"},
    {250, 325, Vector3.new(2130,  32, -5600),  "Colosseum"},
    {325, 375, Vector3.new(-6900, 8,  2300),   "Magma Village"},
    {375, 450, Vector3.new(2200,  8,  5500),   "Upper Skylands"},
    {450, 550, Vector3.new(-8700, 8,  -1200),  "Ice Castle"},
    {550, 650, Vector3.new(2900,  56, -9700),  "Underwater City"},
    {650, 700, Vector3.new(-11000,8,  -3200),  "Fountain City"},
    {700, 850,  Vector3.new(2093,  73, -16600), "Kingdom of Rose"},
    {850, 950,  Vector3.new(-3600, 8,  -16000), "Graveyard"},
    {950, 1050, Vector3.new(5700,  8,  -18000), "Green Zone"},
    {1050,1200, Vector3.new(-6700, 8,  -18000), "Flower Hill"},
    {1200,1350, Vector3.new(2200,  8,  -22000), "Great Tree"},
    {1350,1500, Vector3.new(-3400, 8,  -22000), "Mansion"},
    {1500,1575, Vector3.new(5000,  8,  -25000), "Dressrosa"},
    {1575,1725, Vector3.new(-13000,8,  -3500),  "Port Town"},
    {1725,1875, Vector3.new(-16000,8,  -4200),  "Hydra Island"},
    {1875,1975, Vector3.new(-19000,8,  -4000),  "Floating Turtle"},
    {1975,2075, Vector3.new(-22000,8,  -4500),  "Haunted Castle"},
    {2075,2300, Vector3.new(-25000,8,  -4000),  "Sea of Treats"},
    {2300,2450, Vector3.new(-28000,8,  -4000),  "Cake Island"},
    {2450,2550, Vector3.new(-31000,8,  -4000),  "Candy Island"},
    {2550,2700, Vector3.new(-34000,8,  -4000),  "Ice Cream Island"},
    {2700,9999, Vector3.new(-37000,8,  -4000),  "Dragon's Den"},
}

local function getLevel()
    local ls = lp:FindFirstChild("leaderstats")
    if ls then
        local v = ls:FindFirstChild("Level") or ls:FindFirstChild("Lvl")
        if v then return tonumber(v.Value) or 1 end
    end
    return 1
end

local function getBestIsland(lvl)
    for _, isl in ipairs(ISLANDS) do
        if lvl >= isl[1] and lvl < isl[2] then return isl end
    end
    return ISLANDS[1]
end

-- ══════════════════════════════════════
--  UTIL
-- ══════════════════════════════════════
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
local function getStat(pl, key)
    local ls = pl:FindFirstChild("leaderstats")
    if ls then local v = ls:FindFirstChild(key); if v then return tostring(v.Value) end end
    return "?"
end
local function getPlFruit(pl)
    local f = getStat(pl, "Fruit")
    if f ~= "?" then return f end
    local c = pl.Character
    if c then
        for _, t in ipairs(c:GetChildren()) do
            if t:IsA("Tool") and t.Name:lower():find("fruit") then return t.Name end
        end
    end
    return "None"
end

-- ══════════════════════════════════════
--  MOB CACHE (0.5s throttle)
-- ══════════════════════════════════════
local mobCache = {}
local scanT    = 0

local function scanMobs()
    local lroot = getRoot(lp)
    if not lroot then mobCache = {}; return end
    local lpos = lroot.Position
    mobCache = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isMob(obj) then
            local root = obj:FindFirstChild("HumanoidRootPart")
            if root and (root.Position - lpos).Magnitude < 200 then
                table.insert(mobCache, obj)
            end
        end
    end
end

local function nearestMob()
    local lroot = getRoot(lp); if not lroot then return nil end
    local best, bd = nil, math.huge
    for _, obj in ipairs(mobCache) do
        local root = obj:FindFirstChild("HumanoidRootPart")
        if root then
            local d = (lroot.Position - root.Position).Magnitude
            if d < bd then bd = d; best = obj end
        end
    end
    return best
end

local function nearestPlayer()
    local lroot = getRoot(lp); if not lroot then return nil end
    local best, bd = nil, math.huge
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= lp and isAlive(pl) then
            local root = getRoot(pl)
            if root then
                local d = (lroot.Position - root.Position).Magnitude
                if d < bd then bd = d; best = pl end
            end
        end
    end
    return best
end

-- ══════════════════════════════════════
--  FARM
-- ══════════════════════════════════════
local function tpTo(target, off)
    local lroot = getRoot(lp); if not lroot then return end
    local pos
    if typeof(target) == "Vector3" then
        pos = target
    else
        local r = target:FindFirstChild("HumanoidRootPart")
        if r then pos = r.Position else return end
    end
    lroot.CFrame = CFrame.new(pos + (off or Vector3.new(0, 2.5, 0)))
end

local function fireM1()
    local char = lp.Character; if not char then return end
    local tool = char:FindFirstChildOfClass("Tool"); if not tool then return end
    local re = tool:FindFirstChildOfClass("RemoteEvent")
    if re then re:FireServer("M1")
    else local a = tool:FindFirstChild("Activate"); if a then a:FireServer() end end
end

local SKILL_KEYS = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V}
local function fireSkill(i)
    local k = SKILL_KEYS[i]; if not k then return end
    VIM:SendKeyEvent(true,  k, false, game)
    task.wait(0.04)
    VIM:SendKeyEvent(false, k, false, game)
end

local function tpToFruit()
    local lroot = getRoot(lp); if not lroot then return end
    for _, obj in ipairs(workspace:GetDescendants()) do
        local name = obj.Name:lower()
        if name:find("fruit") or name:find("meyve") then
            local pos
            if obj:IsA("BasePart") then pos = obj.Position
            elseif obj:IsA("Model") and obj.PrimaryPart then pos = obj.PrimaryPart.Position end
            if pos and (lroot.Position - pos).Magnitude < cfg.fruit_range then
                lroot.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0))
                task.wait(0.1)
                if cfg.fruit_eat then
                    local re = obj:FindFirstChildOfClass("RemoteEvent")
                    if re then re:FireServer() end
                end
            end
        end
    end
end

-- Farm loop
local farmAccum  = 0
local skillAccum = 0
local islandCd   = 0

RunService.Heartbeat:Connect(function(dt)
    scanT = scanT + dt
    if scanT >= 0.5 then scanT = 0; scanMobs() end

    if cfg.fruit_tp then tpToFruit() end

    if not cfg.autofarm then return end
    local hum = getHum(lp)
    if not hum or hum.Health <= 0 then return end

    -- Her 6s: lvl'e göre doğru adada mı?
    islandCd = islandCd + dt
    if islandCd >= 6 then
        islandCd = 0
        local isl   = getBestIsland(getLevel())
        local lroot = getRoot(lp)
        if lroot and (lroot.Position - isl[3]).Magnitude > 300 then
            tpTo(isl[3])
            task.wait(0.8)
            scanMobs()
        end
    end

    farmAccum  = farmAccum + dt
    skillAccum = skillAccum + dt
    if farmAccum < 0.07 then return end
    farmAccum = 0

    local mob = nearestMob()
    if not mob then
        -- ada spawn noktasına dön
        local isl = getBestIsland(getLevel())
        tpTo(isl[3])
        return
    end

    -- Moba git ve üstüne çık
    if cfg.auto_tp then
        local root = mob:FindFirstChild("HumanoidRootPart")
        if root then
            local lroot = getRoot(lp)
            if lroot and (lroot.Position - root.Position).Magnitude > 5 then
                tpTo(mob, Vector3.new(0, 2, 0))
            end
        end
    end

    -- M1 vur
    if cfg.farm_m1 then fireM1() end

    -- Skill at
    if cfg.farm_skills and skillAccum >= cfg.skill_cd then
        skillAccum = 0
        task.spawn(function()
            for i = 1, 4 do fireSkill(i); task.wait(0.18) end
        end)
    end
end)

-- ══════════════════════════════════════
--  SILENT AIM hook (aimbot açıksa her zaman)
-- ══════════════════════════════════════
pcall(function()
    local mt  = getrawmetatable(game)
    local old = mt.__namecall
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
        local m = getnamecallmethod()
        if (m == "FireServer" or m == "InvokeServer") and (cfg.silent_aim or cfg.aimbot) then
            local t = nearestPlayer() or nearestMob()
            if t then
                local c = t.Character or t
                local b = c:FindFirstChild(cfg.aimbot_bone) or c:FindFirstChild("HumanoidRootPart")
                if b then
                    local args = {...}
                    local hit  = false
                    for i, v in ipairs(args) do
                        if typeof(v) == "Vector3" then args[i] = b.Position; hit = true end
                        if typeof(v) == "CFrame"  then args[i] = CFrame.new(b.Position); hit = true end
                    end
                    if hit then return old(self, table.unpack(args)) end
                end
            end
        end
        return old(self, ...)
    end)
    setreadonly(mt, true)
end)

-- ══════════════════════════════════════
--  AIMBOT — Q yok, aimbot açıksa sürekli
-- ══════════════════════════════════════
RunService.RenderStepped:Connect(function()
    if not cfg.aimbot and not cfg.aim_assist then return end

    local t = nearestPlayer() or nearestMob()
    if not t then return end
    local c = t.Character or t
    local b = c:FindFirstChild(cfg.aimbot_bone) or c:FindFirstChild("HumanoidRootPart")
    if not b then return end

    local sp, on = w2s(b.Position)
    if not on then return end
    local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local delta  = sp - center
    if delta.Magnitude > cfg.aimbot_fov then return end

    local s = math.clamp(cfg.aimbot_smooth / 100, 0.01, 1)
    mousemoverel(delta.X * s, delta.Y * s)
end)

-- skill kill aura yok: biz atıyoruz, hookSA hedefe yönlendiriyor

-- ══════════════════════════════════════
--  ESP
-- ══════════════════════════════════════
local espCache = {}
local espT     = 0

local function mkD(t, p)
    local d = Drawing.new(t)
    for k, v in pairs(p) do d[k] = v end
    return d
end

RunService.Heartbeat:Connect(function(dt)
    espT = espT + dt
    if espT < 0.05 then return end
    espT = 0

    if not cfg.esp then
        for _, tb in pairs(espCache) do
            for _, d in pairs(tb) do if d.Remove then d:Remove() end end
        end
        espCache = {}
        return
    end

    local all = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= lp and pl.Character then
            local h = getHum(pl)
            table.insert(all, {
                model=pl.Character, name=pl.Name, isPlayer=true,
                health=h and h.Health, maxhp=h and h.MaxHealth,
                level=getStat(pl,"Level"), fruit=getPlFruit(pl)
            })
        end
    end
    for _, obj in ipairs(mobCache) do
        local h = obj:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 then
            table.insert(all, {
                model=obj, name=obj.Name, isPlayer=false,
                health=h.Health, maxhp=h.MaxHealth
            })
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
        local root = e.model:FindFirstChild("HumanoidRootPart"); if not root then continue end
        local key  = tostring(e.model)
        if not espCache[key] then
            espCache[key] = {
                box   = mkD("Square",{Visible=false,Filled=false,Thickness=1.5}),
                fill  = mkD("Square",{Visible=false,Filled=true,Thickness=0,Transparency=0.88}),
                name  = mkD("Text",  {Visible=false,Size=13,Color=Color3.fromRGB(255,255,255),Outline=true,Center=true,Font=2}),
                info  = mkD("Text",  {Visible=false,Size=11,Outline=true,Center=true,Font=2}),
                hpbg  = mkD("Square",{Visible=false,Filled=true,Thickness=0,Color=Color3.fromRGB(15,15,25),Transparency=0.3}),
                hpbar = mkD("Square",{Visible=false,Filled=true,Thickness=0}),
                dist  = mkD("Text",  {Visible=false,Size=10,Color=Color3.fromRGB(160,200,255),Outline=true,Center=true,Font=2}),
            }
        end
        local d  = espCache[key]
        local tp, tv = w2s(root.Position + Vector3.new(0,3.2,0))
        local bp, bv = w2s(root.Position - Vector3.new(0,3,0))
        if tv and bv then
            local h   = math.abs(tp.Y - bp.Y)
            local w   = h * 0.45
            local x   = tp.X - w / 2
            local col = e.isPlayer and Color3.fromRGB(0,160,255) or Color3.fromRGB(255,140,0)
            local hpR = math.clamp((e.health or 0) / (e.maxhp or 1), 0, 1)
            local hpC = Color3.fromRGB(math.floor(255*(1-hpR)), math.floor(220*hpR), 40)

            if cfg.esp_box then
                d.box.Position=Vector2.new(x,tp.Y); d.box.Size=Vector2.new(w,h); d.box.Color=col; d.box.Visible=true
                d.fill.Position=Vector2.new(x+1,tp.Y+1); d.fill.Size=Vector2.new(w-2,h-2); d.fill.Color=col; d.fill.Visible=true
            else d.box.Visible=false; d.fill.Visible=false end

            if cfg.esp_name then
                local ns = e.name
                if e.isPlayer and cfg.esp_level then ns = "[Lv"..e.level.."] "..e.name end
                d.name.Text=ns; d.name.Position=Vector2.new(tp.X,tp.Y-16); d.name.Visible=true
            else d.name.Visible=false end

            if e.isPlayer and cfg.esp_fruit then
                d.info.Text="🍎 "..e.fruit; d.info.Color=Color3.fromRGB(255,200,80)
                d.info.Position=Vector2.new(tp.X,tp.Y-29); d.info.Visible=true
            else d.info.Visible=false end

            if cfg.esp_health and e.health then
                local bw=4; local bx=x-bw-2
                d.hpbg.Position=Vector2.new(bx,tp.Y); d.hpbg.Size=Vector2.new(bw,h); d.hpbg.Visible=true
                d.hpbar.Position=Vector2.new(bx,tp.Y+h*(1-hpR)); d.hpbar.Size=Vector2.new(bw,h*hpR)
                d.hpbar.Color=hpC; d.hpbar.Visible=true
            else d.hpbg.Visible=false; d.hpbar.Visible=false end

            if cfg.esp_distance and lroot then
                local dst = math.floor((lroot.Position-root.Position).Magnitude)
                d.dist.Text=dst.."m"; d.dist.Position=Vector2.new(tp.X,bp.Y+4); d.dist.Visible=true
            else d.dist.Visible=false end
        else
            for _, dr in pairs(d) do dr.Visible=false end
        end
    end
end)

-- ══════════════════════════════════════
--  GUI
-- ══════════════════════════════════════
local sg = Instance.new("ScreenGui")
sg.Name = "KitsuneHub"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local _ok = pcall(function() sg.Parent = game:GetService("CoreGui") end)
if not _ok or not sg.Parent then sg.Parent = lp:WaitForChild("PlayerGui") end

local function TW(o, p, t, s, d)
    TweenService:Create(o, TweenInfo.new(t or .2, s or Enum.EasingStyle.Quad, d or Enum.EasingDirection.Out), p):Play()
end
local function corner(p, r) local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or 6); c.Parent=p end
local function stroke(p, c, t) local s=Instance.new("UIStroke"); s.Color=c; s.Thickness=t or 1; s.Parent=p end
local function grad(p, c0, c1, rot)
    local g=Instance.new("UIGradient"); g.Color=ColorSequence.new(c0,c1); g.Rotation=rot or 90; g.Parent=p
end
local function newLabel(parent, props)
    local l=Instance.new("TextLabel"); for k,v in pairs(props) do l[k]=v end; l.Parent=parent; return l
end
local function newBtn(parent, props)
    local b=Instance.new("TextButton"); for k,v in pairs(props) do b[k]=v end; b.Parent=parent; return b
end

-- Renkler
local BG    = Color3.fromRGB(10,10,18)
local BG2   = Color3.fromRGB(14,16,28)
local PANEL = Color3.fromRGB(14,16,28)
local PANELH= Color3.fromRGB(18,22,38)
local BORD  = Color3.fromRGB(40,80,180)
local ACC   = Color3.fromRGB(80,140,255)
local ACC2  = Color3.fromRGB(140,200,255)
local ON    = Color3.fromRGB(50,210,100)
local OFF   = Color3.fromRGB(50,52,70)
local TEXT  = Color3.fromRGB(220,225,255)
local SUB   = Color3.fromRGB(100,120,180)
local WHITE = Color3.fromRGB(255,255,255)
local RED   = Color3.fromRGB(220,50,50)

-- Shadow
local shad = Instance.new("ImageLabel")
shad.BackgroundTransparency = 1
shad.Size = UDim2.new(0,520,0,580)
shad.Image = "rbxassetid://6014261993"
shad.ImageColor3 = Color3.fromRGB(20,60,180)
shad.ImageTransparency = 0.5
shad.ScaleType = Enum.ScaleType.Slice
shad.SliceCenter = Rect.new(49,49,450,450)
shad.ZIndex = 0
shad.Parent = sg

-- Main window
local W, H = 420, 510
local main = Instance.new("Frame")
main.Name = "KitsuneHub"
main.Size = UDim2.new(0,W,0,H)
main.Position = UDim2.new(0,0,0,0) -- sonra ortaya alınacak
main.BackgroundColor3 = BG
main.BorderSizePixel = 0
main.Active = true
main.ClipsDescendants = false
main.ZIndex = 1
main.Parent = sg
corner(main, 10)
stroke(main, BORD, 1.5)

-- BG
local bgf = Instance.new("Frame")
bgf.Size = UDim2.new(1,0,1,0); bgf.BackgroundColor3 = BG
bgf.BorderSizePixel=0; bgf.ZIndex=1; bgf.Parent=main; corner(bgf,10)
grad(bgf, Color3.fromRGB(12,14,30), BG)

-- Shadow sync
RunService.RenderStepped:Connect(function()
    local ap = main.AbsolutePosition
    shad.Position = UDim2.new(0, ap.X + W/2 - 260, 0, ap.Y + H/2 - 290)
end)

-- ── DRAG — tüm main'e basınca sürükle ──
local _drag, _ds, _do = false, nil, nil
main.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
        _drag = true
        _ds   = UserInputService:GetMouseLocation()
        _do   = Vector2.new(main.Position.X.Offset, main.Position.Y.Offset)
    end
end)
main.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then _drag = false end
end)
UserInputService.InputChanged:Connect(function(inp)
    if _drag and inp.UserInputType == Enum.UserInputType.MouseMovement then
        local cur = UserInputService:GetMouseLocation()
        local d   = cur - _ds
        main.Position = UDim2.new(0, _do.X + d.X, 0, _do.Y + d.Y)
    end
end)

-- ── Animated glow lines ──
local function makeGlowBar(parent, color, startY, endY, delay)
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0,2,0,60); bar.Position = UDim2.new(0,-1,0,startY)
    bar.BackgroundColor3 = color; bar.BorderSizePixel=0; bar.ZIndex=10; bar.Parent=parent
    corner(bar,2)
    local function anim()
        bar.Position = UDim2.new(0,-1,0,startY)
        TW(bar, {Position=UDim2.new(0,-1,0,endY), Size=UDim2.new(0,2,0,20)}, 2, Enum.EasingStyle.Quad)
        task.delay(2.1, anim)
    end
    task.delay(delay, anim)
end
makeGlowBar(main, ACC,  30, 440, 0)
makeGlowBar(main, ACC2, 200, 60, 1)

-- ── HEADER ──
local header = Instance.new("Frame")
header.Size = UDim2.new(1,0,0,56)
header.BackgroundColor3 = Color3.fromRGB(8,10,22)
header.BorderSizePixel = 0; header.ZIndex = 5; header.Parent = main
corner(header, 10)
grad(header, Color3.fromRGB(10,15,40), Color3.fromRGB(6,8,18))
stroke(header, BORD, 1)

-- header alt glow çizgisi
local hline = Instance.new("Frame")
hline.Size = UDim2.new(1,0,0,1); hline.Position = UDim2.new(0,0,1,-1)
hline.BackgroundColor3 = ACC; hline.BorderSizePixel=0; hline.ZIndex=6; hline.Parent=header
grad(hline, Color3.fromRGB(0,0,20), ACC2, 0)

-- Logo
local logo = Instance.new("Frame")
logo.Size = UDim2.new(0,36,0,36); logo.Position = UDim2.new(0,12,0.5,-18)
logo.BackgroundColor3 = ACC; logo.BorderSizePixel=0; logo.ZIndex=6; logo.Parent=header
corner(logo,8); grad(logo, ACC, Color3.fromRGB(40,80,200))
newLabel(logo,{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,
    Text="K",TextColor3=WHITE,TextSize=20,Font=Enum.Font.GothamBold,ZIndex=7})

local function pulseLogo()
    TW(logo,{BackgroundColor3=ACC2},0.9)
    task.delay(0.9,function() TW(logo,{BackgroundColor3=ACC},0.9); task.delay(0.9,pulseLogo) end)
end pulseLogo()

newLabel(header,{Size=UDim2.new(0,220,0,24),Position=UDim2.new(0,56,0,8),
    BackgroundTransparency=1,Text="KitsuneHub",TextColor3=WHITE,
    TextSize=18,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=6})
newLabel(header,{Size=UDim2.new(0,220,0,14),Position=UDim2.new(0,56,0,34),
    BackgroundTransparency=1,Text="Blox Fruits  ·  v2.0",TextColor3=SUB,
    TextSize=10,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=6})

-- Close
local xBtn = newBtn(header,{Size=UDim2.new(0,28,0,28),Position=UDim2.new(1,-40,0.5,-14),
    BackgroundColor3=Color3.fromRGB(140,20,20),Text="✕",TextColor3=WHITE,
    TextSize=13,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=7})
corner(xBtn,6)
xBtn.MouseEnter:Connect(function() TW(xBtn,{BackgroundColor3=RED},0.1) end)
xBtn.MouseLeave:Connect(function() TW(xBtn,{BackgroundColor3=Color3.fromRGB(140,20,20)},0.1) end)
xBtn.MouseButton1Click:Connect(function()
    local cp = Vector2.new(main.Position.X.Offset + W/2, main.Position.Y.Offset + H/2)
    TW(main,{Size=UDim2.new(0,0,0,0), Position=UDim2.new(0,cp.X,0,cp.Y)},0.3,Enum.EasingStyle.Back,Enum.EasingDirection.In)
    TW(shad,{ImageTransparency=1},0.3)
    task.delay(0.3,function() main.Visible=false end)
end)

-- ── TAB BAR ──
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1,0,0,36); tabBar.Position = UDim2.new(0,0,0,56)
tabBar.BackgroundColor3 = Color3.fromRGB(8,9,20)
tabBar.BorderSizePixel=0; tabBar.ZIndex=5; tabBar.Parent=main
local tll = Instance.new("UIListLayout"); tll.FillDirection=Enum.FillDirection.Horizontal; tll.Parent=tabBar

local tabInd = Instance.new("Frame")
tabInd.Size = UDim2.new(0,84,0,2); tabInd.Position = UDim2.new(0,0,1,-2)
tabInd.BackgroundColor3 = ACC; tabInd.BorderSizePixel=0; tabInd.ZIndex=6; tabInd.Parent=tabBar
corner(tabInd,2); grad(tabInd, ACC, ACC2, 0)

-- divider
local div = Instance.new("Frame")
div.Size = UDim2.new(1,0,0,1); div.Position = UDim2.new(0,0,0,92)
div.BackgroundColor3 = BORD; div.BorderSizePixel=0; div.ZIndex=4; div.Parent=main

-- content
local content = Instance.new("Frame")
content.Size = UDim2.new(1,-16,1,-100); content.Position = UDim2.new(0,8,0,96)
content.BackgroundTransparency=1; content.ZIndex=5; content.Parent=main

local tabFrames, tabButtons = {}, {}
local tabDefs = {
    {name="FARM",   icon="⚔"},
    {name="AIMBOT", icon="🎯"},
    {name="ESP",    icon="👁"},
    {name="FRUIT",  icon="🍎"},
    {name="MISC",   icon="⚙"},
}
local activeTab = nil
local tabW = math.floor(W / #tabDefs)

local function switchTab(name)
    for n, f in pairs(tabFrames) do f.Visible = (n == name) end
    for n, b in pairs(tabButtons) do
        if n == name then
            TW(b,{TextColor3=ACC2},0.15)
            TW(tabInd,{
                Position=UDim2.new(0,b.AbsolutePosition.X-tabBar.AbsolutePosition.X,1,-2),
                Size=UDim2.new(0,b.AbsoluteSize.X,0,2)
            },0.2)
        else TW(b,{TextColor3=SUB},0.15) end
    end
    activeTab = name
end

for _, td in ipairs(tabDefs) do
    local f = Instance.new("ScrollingFrame")
    f.Size=UDim2.new(1,0,1,0); f.BackgroundTransparency=1
    f.ScrollBarThickness=2; f.ScrollBarImageColor3=BORD
    f.CanvasSize=UDim2.new(0,0,0,500); f.Visible=false; f.ZIndex=5; f.Parent=content
    tabFrames[td.name] = f

    local btn = newBtn(tabBar,{Size=UDim2.new(0,tabW,1,0),BackgroundTransparency=1,
        Text=td.icon.." "..td.name,TextColor3=SUB,TextSize=10,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=6})
    tabButtons[td.name] = btn
    btn.MouseButton1Click:Connect(function() switchTab(td.name) end)
    btn.MouseEnter:Connect(function() if activeTab~=td.name then TW(btn,{TextColor3=TEXT},0.1) end end)
    btn.MouseLeave:Connect(function() if activeTab~=td.name then TW(btn,{TextColor3=SUB},0.1) end end)
end

-- ── WIDGET BUILDERS ──
local function mkSection(parent, label, y)
    local lbl = Instance.new("TextLabel")
    lbl.Size=UDim2.new(1,0,0,16); lbl.Position=UDim2.new(0,0,0,y)
    lbl.BackgroundTransparency=1; lbl.Text="  "..string.upper(label)
    lbl.TextColor3=ACC; lbl.TextSize=10; lbl.Font=Enum.Font.GothamBold
    lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.ZIndex=6; lbl.Parent=parent
end

local function mkToggle(parent, label, desc, cfgKey, y)
    local row = Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,54); row.Position=UDim2.new(0,0,0,y)
    row.BackgroundColor3=PANEL; row.BorderSizePixel=0; row.ZIndex=6; row.Parent=parent
    corner(row,8); stroke(row,BORD,1)

    newLabel(row,{Size=UDim2.new(1,-70,0,22),Position=UDim2.new(0,12,0,7),
        BackgroundTransparency=1,Text=label,TextColor3=TEXT,
        TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})
    if desc then newLabel(row,{Size=UDim2.new(1,-70,0,16),Position=UDim2.new(0,12,0,30),
        BackgroundTransparency=1,Text=desc,TextColor3=SUB,
        TextSize=11,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7}) end

    local pill = Instance.new("Frame")
    pill.Size=UDim2.new(0,46,0,24); pill.Position=UDim2.new(1,-56,0.5,-12)
    pill.BackgroundColor3=cfg[cfgKey] and ON or OFF
    pill.BorderSizePixel=0; pill.ZIndex=7; pill.Parent=row; corner(pill,12)

    local pst = Instance.new("UIStroke")
    pst.Color=cfg[cfgKey] and ON or OFF; pst.Thickness=cfg[cfgKey] and 1.5 or 0; pst.Parent=pill

    local knob = Instance.new("Frame")
    knob.Size=UDim2.new(0,18,0,18)
    knob.Position=cfg[cfgKey] and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9)
    knob.BackgroundColor3=WHITE; knob.BorderSizePixel=0; knob.ZIndex=8; knob.Parent=pill; corner(knob,9)

    local cz = newBtn(row,{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Text="",ZIndex=9})
    cz.MouseButton1Click:Connect(function()
        cfg[cfgKey] = not cfg[cfgKey]
        if cfg[cfgKey] then
            TW(pill,{BackgroundColor3=ON},0.18); TW(pst,{Color=ON,Thickness=1.5},0.18)
            TW(knob,{Position=UDim2.new(1,-21,0.5,-9)},0.18,Enum.EasingStyle.Back)
        else
            TW(pill,{BackgroundColor3=OFF},0.18); TW(pst,{Color=OFF,Thickness=0},0.18)
            TW(knob,{Position=UDim2.new(0,3,0.5,-9)},0.18,Enum.EasingStyle.Back)
        end
    end)
    row.MouseEnter:Connect(function() TW(row,{BackgroundColor3=PANELH},0.1) end)
    row.MouseLeave:Connect(function() TW(row,{BackgroundColor3=PANEL},0.1) end)
end

local function mkSlider(parent, label, cfgKey, minV, maxV, y)
    local row = Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,62); row.Position=UDim2.new(0,0,0,y)
    row.BackgroundColor3=PANEL; row.BorderSizePixel=0; row.ZIndex=6; row.Parent=parent
    corner(row,8); stroke(row,BORD,1)

    newLabel(row,{Size=UDim2.new(0.6,0,0,20),Position=UDim2.new(0,12,0,8),
        BackgroundTransparency=1,Text=label,TextColor3=TEXT,
        TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})
    local valL = newLabel(row,{Size=UDim2.new(0.4,0,0,20),Position=UDim2.new(0.6,0,0,8),
        BackgroundTransparency=1,Text=tostring(cfg[cfgKey]),TextColor3=ACC2,
        TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=7})

    local track = Instance.new("Frame")
    track.Size=UDim2.new(1,-24,0,6); track.Position=UDim2.new(0,12,0,40)
    track.BackgroundColor3=Color3.fromRGB(12,14,32); track.BorderSizePixel=0; track.ZIndex=7; track.Parent=row
    corner(track,3); stroke(track,BORD,1)

    local fill = Instance.new("Frame")
    fill.Size=UDim2.new((cfg[cfgKey]-minV)/(maxV-minV),0,1,0)
    fill.BackgroundColor3=ACC; fill.BorderSizePixel=0; fill.ZIndex=8; fill.Parent=track
    corner(fill,3); grad(fill,ACC,ACC2,0)

    local kn = Instance.new("Frame")
    kn.Size=UDim2.new(0,12,0,12); kn.AnchorPoint=Vector2.new(.5,.5)
    kn.Position=UDim2.new((cfg[cfgKey]-minV)/(maxV-minV),0,.5,0)
    kn.BackgroundColor3=WHITE; kn.BorderSizePixel=0; kn.ZIndex=9; kn.Parent=track; corner(kn,6)

    local drag = false
    local sb = newBtn(track,{Size=UDim2.new(1,0,3,0),Position=UDim2.new(0,0,-1,0),
        BackgroundTransparency=1,Text="",ZIndex=10})
    sb.MouseButton1Down:Connect(function() drag=true end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end
    end)
    RunService.RenderStepped:Connect(function()
        if not drag then return end
        local m = UserInputService:GetMouseLocation()
        local abs = track.AbsolutePosition; local sz = track.AbsoluteSize
        local t = math.clamp((m.X-abs.X)/sz.X,0,1)
        cfg[cfgKey] = math.floor(minV + t*(maxV-minV))
        fill.Size=UDim2.new(t,0,1,0); kn.Position=UDim2.new(t,0,.5,0)
        valL.Text=tostring(cfg[cfgKey])
    end)
    row.MouseEnter:Connect(function() TW(row,{BackgroundColor3=PANELH},0.1) end)
    row.MouseLeave:Connect(function() TW(row,{BackgroundColor3=PANEL},0.1) end)
end

local function mkCycle(parent, label, cfgKey, opts, y)
    local row = Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,52); row.Position=UDim2.new(0,0,0,y)
    row.BackgroundColor3=PANEL; row.BorderSizePixel=0; row.ZIndex=6; row.Parent=parent
    corner(row,8); stroke(row,BORD,1)
    newLabel(row,{Size=UDim2.new(.5,0,1,0),Position=UDim2.new(0,12,0,0),
        BackgroundTransparency=1,Text=label,TextColor3=TEXT,
        TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})
    local btn = newBtn(row,{Size=UDim2.new(0,120,0,28),Position=UDim2.new(1,-132,.5,-14),
        BackgroundColor3=Color3.fromRGB(12,16,38),Text=tostring(cfg[cfgKey]),
        TextColor3=ACC2,TextSize=12,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=7})
    corner(btn,6); stroke(btn,BORD,1)
    local idx=1
    for i,v in ipairs(opts) do if v==cfg[cfgKey] then idx=i end end
    btn.MouseButton1Click:Connect(function()
        idx=idx%#opts+1; cfg[cfgKey]=opts[idx]; btn.Text=tostring(opts[idx])
        TW(btn,{BackgroundColor3=Color3.fromRGB(0,50,140)},0.08)
        task.delay(0.08,function() TW(btn,{BackgroundColor3=Color3.fromRGB(12,16,38)},0.12) end)
    end)
    row.MouseEnter:Connect(function() TW(row,{BackgroundColor3=PANELH},0.1) end)
    row.MouseLeave:Connect(function() TW(row,{BackgroundColor3=PANEL},0.1) end)
end

local function mkButton(parent, label, desc, callback, y)
    local row = Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,52); row.Position=UDim2.new(0,0,0,y)
    row.BackgroundColor3=PANEL; row.BorderSizePixel=0; row.ZIndex=6; row.Parent=parent
    corner(row,8); stroke(row,BORD,1)
    newLabel(row,{Size=UDim2.new(1,-110,0,22),Position=UDim2.new(0,12,0,7),
        BackgroundTransparency=1,Text=label,TextColor3=TEXT,
        TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})
    if desc then newLabel(row,{Size=UDim2.new(1,-110,0,16),Position=UDim2.new(0,12,0,30),
        BackgroundTransparency=1,Text=desc,TextColor3=SUB,
        TextSize=11,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7}) end
    local btn = newBtn(row,{Size=UDim2.new(0,86,0,28),Position=UDim2.new(1,-98,.5,-14),
        BackgroundColor3=ACC,Text="Git",TextColor3=WHITE,TextSize=12,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=7})
    corner(btn,6); grad(btn,ACC,ACC2,0)
    btn.MouseButton1Click:Connect(function()
        TW(btn,{BackgroundColor3=Color3.fromRGB(40,80,160)},0.1)
        task.delay(0.1,function() TW(btn,{BackgroundColor3=ACC},0.15) end)
        callback()
    end)
    btn.MouseEnter:Connect(function() TW(btn,{BackgroundColor3=ACC2},0.1) end)
    btn.MouseLeave:Connect(function() TW(btn,{BackgroundColor3=ACC},0.1) end)
    row.MouseEnter:Connect(function() TW(row,{BackgroundColor3=PANELH},0.1) end)
    row.MouseLeave:Connect(function() TW(row,{BackgroundColor3=PANEL},0.1) end)
end

-- ════ FARM TAB ════
local ft = tabFrames["FARM"]
mkSection(ft,"⚔  Farm Ayarları", 2)
mkToggle(ft,"Auto Farm",     "Adana göre NPC'leri kes",  "autofarm",    20)
mkToggle(ft,"Auto Teleport", "Moba ışınla / üstüne çık", "auto_tp",     78)
mkToggle(ft,"Farm M1",       "M1 ile vur",               "farm_m1",    136)
mkToggle(ft,"Farm Skills",   "Skill at (Z X C V)",       "farm_skills",194)
mkSection(ft,"⚙  Ayarlar",  256)
mkSlider(ft,"Kill Range",    "kill_range",5,60,           274)
mkSlider(ft,"Skill CD (sn)", "skill_cd",  1,10,           340)

-- ════ AIMBOT TAB ════
local at = tabFrames["AIMBOT"]
mkSection(at,"🎯  Aimbot",2)
mkToggle(at,"Aimbot",        "Mouse hedefe döner, skiller hedefe gider","aimbot",    20)
mkToggle(at,"Aim Assist",    "Oyuncuya yumuşak kilit",             "aim_assist", 78)
mkToggle(at,"Silent Aim",    "Saldırı hedefe gider",               "silent_aim",136)
mkSection(at,"⚙  Ayarlar",194)
mkSlider(at,"FOV",           "aimbot_fov",  20,500, 212)
mkSlider(at,"Smooth",        "aimbot_smooth",1,100, 278)
mkCycle(at, "Bone",          "aimbot_bone",{"Head","HumanoidRootPart","Torso","UpperTorso"},344)

-- ════ ESP TAB ════
local et = tabFrames["ESP"]
mkSection(et,"👁  ESP",2)
mkToggle(et,"ESP",           "Hepsini aç/kapat",   "esp",          20)
mkToggle(et,"Kutu",          "Dikdörtgen",          "esp_box",      78)
mkToggle(et,"İsim",          "Oyuncu adı",          "esp_name",    136)
mkToggle(et,"Level",         "Oyuncu seviyesi",     "esp_level",   194)
mkToggle(et,"Fruit",         "Devil fruit",         "esp_fruit",   252)
mkToggle(et,"Can Barı",      "HP çubuğu",           "esp_health",  310)
mkToggle(et,"Mesafe",        "Metre",               "esp_distance",368)

-- ════ FRUIT TAB ════
local frt = tabFrames["FRUIT"]
mkSection(frt,"🍎  Meyve",2)
mkToggle(frt,"Meyve TP",     "Yerdeki meyvelere ışınlan", "fruit_tp",  20)
mkToggle(frt,"Otomatik Ye",  "Meyvenin üstünde ye",       "fruit_eat", 78)
mkSlider(frt,"Meyve Range",  "fruit_range",50,2000,         136)
mkSection(frt,"🗺  Ada TP",  200)

local adaNames = {
    {"Starter",    Vector3.new(977,  124,1430)},
    {"Jungle",     Vector3.new(-1748,8,  -423)},
    {"Desert",     Vector3.new(5016, 8,-3827)},
    {"Snow",       Vector3.new(-376, 8, 6300)},
    {"Skylands",   Vector3.new(4230, 8,-3010)},
    {"Colosseum",  Vector3.new(2130,32,-5600)},
    {"K.of Rose",  Vector3.new(2093,73,-16600)},
    {"Dressrosa",  Vector3.new(5000, 8,-25000)},
    {"Hydra",      Vector3.new(-16000,8,-4200)},
    {"Haunted",    Vector3.new(-22000,8,-4500)},
}
for i, ada in ipairs(adaNames) do
    mkButton(frt, ada[1], "Ada'ya ışınlan", function()
        local lroot = getRoot(lp)
        if lroot then lroot.CFrame = CFrame.new(ada[2] + Vector3.new(0,5,0)) end
    end, 218 + (i-1)*58)
end
frt.CanvasSize = UDim2.new(0,0,0,218 + #adaNames*58 + 10)

-- ════ MISC TAB ════
local mt = tabFrames["MISC"]
mkSection(mt,"📊  Durum",2)

local statCard = Instance.new("Frame")
statCard.Size=UDim2.new(1,0,0,90); statCard.Position=UDim2.new(0,0,0,20)
statCard.BackgroundColor3=PANEL; statCard.BorderSizePixel=0; statCard.ZIndex=6; statCard.Parent=mt
corner(statCard,8); stroke(statCard,BORD,1)

local statDot = Instance.new("Frame")
statDot.Size=UDim2.new(0,8,0,8); statDot.Position=UDim2.new(0,12,0,10)
statDot.BackgroundColor3=ON; statDot.BorderSizePixel=0; statDot.ZIndex=7; statDot.Parent=statCard; corner(statDot,4)
newLabel(statCard,{Size=UDim2.new(1,-30,0,18),Position=UDim2.new(0,26,0,4),
    BackgroundTransparency=1,Text="KitsuneHub Aktif",TextColor3=ON,
    TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})
local statInfo = newLabel(statCard,{Size=UDim2.new(1,-20,0,56),Position=UDim2.new(0,10,0,32),
    BackgroundTransparency=1,Text="",TextColor3=SUB,TextSize=11,Font=Enum.Font.Gotham,
    TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})

local islCard = Instance.new("Frame")
islCard.Size=UDim2.new(1,0,0,52); islCard.Position=UDim2.new(0,0,0,118)
islCard.BackgroundColor3=PANEL; islCard.BorderSizePixel=0; islCard.ZIndex=6; islCard.Parent=mt
corner(islCard,8); stroke(islCard,BORD,1)
local islLbl = newLabel(islCard,{Size=UDim2.new(1,-20,1,0),Position=UDim2.new(0,10,0,0),
    BackgroundTransparency=1,Text="Ada: ?  |  Level: ?",TextColor3=TEXT,
    TextSize=12,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})

mkSection(mt,"⌨  Kısayollar",178)
local keyCard = Instance.new("Frame")
keyCard.Size=UDim2.new(1,0,0,70); keyCard.Position=UDim2.new(0,0,0,196)
keyCard.BackgroundColor3=PANEL; keyCard.BorderSizePixel=0; keyCard.ZIndex=6; keyCard.Parent=mt
corner(keyCard,8); stroke(keyCard,BORD,1)
newLabel(keyCard,{Size=UDim2.new(1,-20,1,-16),Position=UDim2.new(0,10,0,8),
    BackgroundTransparency=1,
    Text="INSERT  →  Menü aç/kapat\nAimbot açıksa skill otomatik gider\nFarm açıksa adana göre kasılırsın",
    TextColor3=SUB,TextSize=11,Font=Enum.Font.Gotham,TextWrapped=true,
    TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})

RunService.Heartbeat:Connect(function()
    local lvl = getLevel()
    local isl = getBestIsland(lvl)
    statDot.BackgroundColor3 = cfg.autofarm and ON or RED
    statInfo.Text =
        "Farm: "..(cfg.autofarm and "✓ ON" or "✗ OFF").."  |  "..
        "Aimbot: "..(cfg.aimbot and "✓" or "✗").."  |  "..
        "Assist: "..(cfg.aim_assist and "✓" or "✗").."\n"..
        "ESP: "..(cfg.esp and "✓ ON" or "✗ OFF").."  |  "..
        "Meyve TP: "..(cfg.fruit_tp and "✓" or "✗")
    islLbl.Text = "Ada: "..isl[4].."  |  Level: "..lvl
end)

-- ══════════════════════════════════════
--  OPEN / TOGGLE — Ekran ortasında
-- ══════════════════════════════════════
local OSIZE = UDim2.new(0,W,0,H)

local function getCenter()
    local vp = cam.ViewportSize
    return UDim2.new(0, math.floor(vp.X/2 - W/2), 0, math.floor(vp.Y/2 - H/2))
end
local function getCollapse()
    local vp = cam.ViewportSize
    return UDim2.new(0, math.floor(vp.X/2), 0, math.floor(vp.Y/2))
end

main.Size     = UDim2.new(0,0,0,0)
main.Position = getCollapse()
shad.ImageTransparency = 1

task.defer(function()
    task.wait(0.1)
    TW(main, {Size=OSIZE, Position=getCenter()}, 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    TW(shad, {ImageTransparency=0.45}, 0.45)
    task.wait(0.2)
    switchTab("FARM")
end)

UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == cfg.menu_key then
        if main.Visible then
            local cp = getCollapse()
            TW(main, {Size=UDim2.new(0,0,0,0), Position=cp}, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)
            TW(shad, {ImageTransparency=1}, 0.3)
            task.delay(0.3, function() main.Visible = false end)
        else
            main.Size     = UDim2.new(0,0,0,0)
            main.Position = getCollapse()
            main.Visible  = true
            shad.ImageTransparency = 1
            TW(main, {Size=OSIZE, Position=getCenter()}, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            TW(shad, {ImageTransparency=0.45}, 0.35)
        end
    end
end)

print("[KitsuneHub v2.0] Yüklendi — INSERT = menü")
