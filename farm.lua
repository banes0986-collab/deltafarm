-- ╔══════════════════════════════════════════════════════╗
-- ║          DeltaFarm v3.0 | Blox Fruits               ║
-- ║  Auto Island Farm • Auto Bone • ESP+ • Aimbot       ║
-- ╚══════════════════════════════════════════════════════╝

local Players        = game:GetService("Players")
local RunService     = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService   = game:GetService("TweenService")
local VIM            = game:GetService("VirtualInputManager")
local lp             = Players.LocalPlayer
local cam            = workspace.CurrentCamera

-- ═══════════════════════════════════════════════════════
--  CONFIG
-- ═══════════════════════════════════════════════════════
local cfg = {
    -- Farm
    autofarm        = false,
    farm_m1         = true,
    farm_skills     = true,
    auto_bone       = false,   -- bone düşüren mobları kes, kemiği topla
    auto_tp         = true,
    kill_aura_range = 10,      -- moba bu kadar studs içinde M1 bas
    farm_speed      = 0.08,    -- heartbeat arası bekleme (sn)

    -- Aimbot
    aimbot          = false,
    aim_assist      = false,
    silent_aim      = false,
    aimbot_fov      = 150,
    aimbot_smooth   = 12,      -- 1=instant 100=yavaş
    aimbot_bone     = "Head",
    aimbot_key      = Enum.KeyCode.Q,

    -- ESP
    esp             = false,
    esp_box         = true,
    esp_name        = true,
    esp_health      = true,
    esp_distance    = true,
    esp_level       = true,
    esp_fruit       = true,

    menu_key        = Enum.KeyCode.Insert,
}

-- ═══════════════════════════════════════════════════════
--  UTIL
-- ═══════════════════════════════════════════════════════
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

-- Leaderstats okuyucu
local function getStat(pl, key)
    local ls = pl:FindFirstChild("leaderstats")
    if ls then
        local v = ls:FindFirstChild(key)
        if v then return tostring(v.Value) end
    end
    return nil
end

-- Fruit tespiti (DataRemote / leaderstats / lokasyon)
local function getPlayerFruit(pl)
    -- Blox Fruits leaderstats genelde "Beli" veya ekstra value kullanır
    local fruit = getStat(pl, "Fruit") or getStat(pl, "Devil Fruit")
    if fruit then return fruit end
    -- Ekstra arama: karakter içinde tool
    local char = pl.Character
    if char then
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("Tool") and v.Name:lower():find("fruit") then
                return v.Name
            end
        end
    end
    return "?"
end

local function getPlayerLevel(pl)
    return getStat(pl, "Level") or getStat(pl, "Lvl") or "?"
end

-- ═══════════════════════════════════════════════════════
--  MOB CACHE (0.6s throttle)
-- ═══════════════════════════════════════════════════════
local mobCache   = {}
local scanTimer  = 0
local SCAN_RATE  = 0.6

local function isMob(m)
    if not m:IsA("Model") then return false end
    local hum = m:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl.Character == m then return false end
    end
    return m:FindFirstChild("HumanoidRootPart") ~= nil
end

-- Oyuncunun bulunduğu "adayı" yakınlık kümesiyle belirle
-- NPC'leri oyuncuya en yakın 150 studs içinde tara
local ISLAND_RADIUS = 150

local function scanMobs()
    local lroot = getRoot(lp)
    if not lroot then mobCache = {}; return end
    local lpos = lroot.Position
    mobCache = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isMob(obj) then
            local root = obj:FindFirstChild("HumanoidRootPart")
            if root and (root.Position - lpos).Magnitude < ISLAND_RADIUS then
                table.insert(mobCache, obj)
            end
        end
    end
end

local function getNearestMob(range)
    local lroot = getRoot(lp); if not lroot then return nil end
    local best, bd = nil, range or 9999
    for _, obj in ipairs(mobCache) do
        local root = obj:FindFirstChild("HumanoidRootPart")
        if root then
            local d = (lroot.Position - root.Position).Magnitude
            if d < bd then bd = d; best = obj end
        end
    end
    return best
end

local function getNearestPlayer()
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

-- ═══════════════════════════════════════════════════════
--  FARM CORE
-- ═══════════════════════════════════════════════════════
local function tpTo(model, offset)
    local root = model:FindFirstChild("HumanoidRootPart")
    local lroot = getRoot(lp)
    if root and lroot then
        lroot.CFrame = CFrame.new(root.Position + (offset or Vector3.new(0,2.5,0)))
    end
end

local function fireM1()
    local char = lp.Character; if not char then return end
    local tool = char:FindFirstChildOfClass("Tool"); if not tool then return end
    local re = tool:FindFirstChildOfClass("RemoteEvent")
    if re then
        re:FireServer("M1")
    else
        local a = tool:FindFirstChild("Activate")
        if a then a:FireServer() end
    end
end

local SKILL_KEYS = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V}
local function fireSkill(i)
    local k = SKILL_KEYS[i]; if not k then return end
    VIM:SendKeyEvent(true,  k, false, game)
    task.wait(0.04)
    VIM:SendKeyEvent(false, k, false, game)
end

local function collectBones()
    local lroot = getRoot(lp); if not lroot then return end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name:lower():find("bone") then
            local pos
            if obj:IsA("BasePart") then pos = obj.Position
            elseif obj:IsA("Model") and obj.PrimaryPart then pos = obj.PrimaryPart.Position end
            if pos and (lroot.Position - pos).Magnitude < 400 then
                lroot.CFrame = CFrame.new(pos + Vector3.new(0,2,0))
                task.wait(0.07)
            end
        end
    end
end

-- Kill Aura: moba çık, üstüne çık, M1 bas, skill at
local skillCd = 0
local function killAura(mob)
    if cfg.auto_tp then tpTo(mob) end
    if cfg.farm_m1  then fireM1() end
end

-- Ana farm loop
local farmAccum = 0
RunService.Heartbeat:Connect(function(dt)
    scanTimer = scanTimer + dt
    if scanTimer >= SCAN_RATE then scanTimer = 0; scanMobs() end

    if not cfg.autofarm then return end
    local hum = getHum(lp)
    if not hum or hum.Health <= 0 then return end

    farmAccum = farmAccum + dt
    if farmAccum < cfg.farm_speed then return end
    farmAccum = 0

    if cfg.auto_bone then
        -- Bone modunda: bone düşüren moba git, öldür, kemiği topla
        local mob = getNearestMob(ISLAND_RADIUS)
        if mob then
            killAura(mob)
            skillCd = skillCd + cfg.farm_speed
            if cfg.farm_skills and skillCd >= 2 then
                skillCd = 0
                for i = 1,4 do fireSkill(i); task.wait(0.2) end
            end
        else
            collectBones()
        end
    else
        local mob = getNearestMob(ISLAND_RADIUS)
        if mob then
            killAura(mob)
            skillCd = skillCd + cfg.farm_speed
            if cfg.farm_skills and skillCd >= 2 then
                skillCd = 0
                for i = 1,4 do fireSkill(i); task.wait(0.2) end
            end
        end
    end
end)

-- ═══════════════════════════════════════════════════════
--  AIMBOT / AIM ASSIST / SILENT AIM
-- ═══════════════════════════════════════════════════════
-- Silent aim: skill / attack remote'larını intercept edip hedef pozisyonunu patch'le
-- Blox Fruits hit remote'ları farklı isimler kullanıyor; genel hook:
local function hookSilentAim()
    local mt = getrawmetatable(game)
    if not mt then return false end  -- executor metatable erişimi kapalıysa çalışmaz
    local oldIndex = mt.__namecall
    local ok = pcall(function()
        setreadonly(mt, false)
        mt.__namecall = newcclosure(function(self, ...)
            local method = getnamecallmethod()
            if (method == "FireServer" or method == "InvokeServer") and cfg.silent_aim then
                local target = getNearestPlayer() or getNearestMob()
                if target then
                    local char = target.Character or target
                    local bone = char:FindFirstChild(cfg.aimbot_bone) or char:FindFirstChild("HumanoidRootPart")
                    if bone then
                        local args = {...}
                        for i, v in ipairs(args) do
                            if typeof(v) == "Vector3" then args[i] = bone.Position end
                            if typeof(v) == "CFrame"  then args[i] = CFrame.new(bone.Position) end
                        end
                        return oldIndex(self, table.unpack(args))
                    end
                end
            end
            return oldIndex(self, ...)
        end)
        setreadonly(mt, true)
    end)
    return ok
end
local silentHooked = hookSilentAim()

RunService.RenderStepped:Connect(function()
    -- Aim assist: her zaman en yakın oyuncuya yumuşak kilit
    if cfg.aim_assist then
        local target = getNearestPlayer()
        if target then
            local char = target.Character
            local bone = char and (char:FindFirstChild(cfg.aimbot_bone) or char:FindFirstChild("HumanoidRootPart"))
            if bone then
                local sp, onScreen = w2s(bone.Position)
                if onScreen then
                    local center = Vector2.new(cam.ViewportSize.X/2, cam.ViewportSize.Y/2)
                    local delta  = sp - center
                    -- sadece hedef FOV içindeyse
                    if delta.Magnitude < cfg.aimbot_fov then
                        local s = math.clamp(cfg.aimbot_smooth/100, 0.01, 1)
                        mousemoverel(delta.X * s, delta.Y * s)
                    end
                end
            end
        end
    end

    -- Aimbot: Q basılıyken oyuncu + mob hedef
    if cfg.aimbot and UserInputService:IsKeyDown(cfg.aimbot_key) then
        local target = getNearestPlayer() or getNearestMob()
        if target then
            local char = target.Character or target
            local bone = char:FindFirstChild(cfg.aimbot_bone) or char:FindFirstChild("HumanoidRootPart")
            if bone then
                local sp, onScreen = w2s(bone.Position)
                if onScreen then
                    local center = Vector2.new(cam.ViewportSize.X/2, cam.ViewportSize.Y/2)
                    local delta  = sp - center
                    if delta.Magnitude < cfg.aimbot_fov then
                        local s = math.clamp(cfg.aimbot_smooth/100, 0.01, 1)
                        mousemoverel(delta.X * s, delta.Y * s)
                    end
                end
            end
        end
    end
end)

-- ═══════════════════════════════════════════════════════
--  ESP DRAWING
-- ═══════════════════════════════════════════════════════
local espCache = {}
local function mkD(t, p)
    local d = Drawing.new(t)
    for k,v in pairs(p) do d[k]=v end
    return d
end

local espAccum = 0
RunService.Heartbeat:Connect(function(dt)
    espAccum = espAccum + dt
    if espAccum < 0.05 then return end   -- ~20fps ESP, kast azaltır
    espAccum = 0

    if not cfg.esp then
        for _, t in pairs(espCache) do for _, d in pairs(t) do if d.Remove then d:Remove() end end end
        espCache = {}
        return
    end

    local all = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= lp and pl.Character then
            local h = getHum(pl)
            table.insert(all, {
                model    = pl.Character,
                name     = pl.Name,
                isPlayer = true,
                health   = h and h.Health,
                maxhp    = h and h.MaxHealth,
                level    = getPlayerLevel(pl),
                fruit    = getPlayerFruit(pl),
            })
        end
    end
    for _, obj in ipairs(mobCache) do
        local h = obj:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 then
            table.insert(all, {model=obj, name=obj.Name, isPlayer=false,
                health=h.Health, maxhp=h.MaxHealth, level=nil, fruit=nil})
        end
    end

    -- temizle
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
                box    = mkD("Square",{Visible=false,Filled=false,Thickness=1.5,Color=Color3.fromRGB(0,120,255)}),
                fill   = mkD("Square",{Visible=false,Filled=true, Thickness=0, Color=Color3.fromRGB(0,80,180),Transparency=0.85}),
                name   = mkD("Text",  {Visible=false,Size=13,Color=Color3.fromRGB(255,255,255),Outline=true,Center=true,Font=2}),
                info   = mkD("Text",  {Visible=false,Size=11,Color=Color3.fromRGB(100,180,255),Outline=true,Center=true,Font=2}),
                hpbg   = mkD("Square",{Visible=false,Filled=true,Thickness=0,Color=Color3.fromRGB(20,20,30),Transparency=0.4}),
                hpbar  = mkD("Square",{Visible=false,Filled=true,Thickness=0,Color=Color3.fromRGB(50,220,80),Transparency=0.0}),
                dist   = mkD("Text",  {Visible=false,Size=10,Color=Color3.fromRGB(160,200,255),Outline=true,Center=true,Font=2}),
            }
        end
        local d = espCache[key]
        local tp, tv = w2s(root.Position + Vector3.new(0,3.2,0))
        local bp, bv = w2s(root.Position - Vector3.new(0,3,0))
        if tv and bv then
            local h   = math.abs(tp.Y - bp.Y)
            local w   = h * 0.45
            local x   = tp.X - w/2
            local col = e.isPlayer and Color3.fromRGB(0,140,255) or Color3.fromRGB(255,140,0)
            local hpR = math.clamp((e.health or 0)/(e.maxhp or 1), 0, 1)
            local hpC = Color3.fromRGB(math.floor(255*(1-hpR)), math.floor(220*hpR), 40)

            -- box + fill
            if cfg.esp_box then
                d.box.Position=Vector2.new(x,tp.Y); d.box.Size=Vector2.new(w,h)
                d.box.Color=col; d.box.Visible=true
                d.fill.Position=Vector2.new(x+1,tp.Y+1); d.fill.Size=Vector2.new(w-2,h-2)
                d.fill.Color=col; d.fill.Visible=true
            else d.box.Visible=false; d.fill.Visible=false end

            -- name
            if cfg.esp_name then
                local nameStr = e.name
                if e.isPlayer and cfg.esp_level then nameStr = "[" .. e.level .. "] " .. e.name end
                d.name.Text=nameStr; d.name.Position=Vector2.new(tp.X, tp.Y-16); d.name.Visible=true
            else d.name.Visible=false end

            -- fruit (sadece oyuncular)
            if e.isPlayer and cfg.esp_fruit then
                local info = "🍎 " .. e.fruit
                d.info.Text=info; d.info.Position=Vector2.new(tp.X, tp.Y-28); d.info.Visible=true
            else d.info.Visible=false end

            -- hp bar (sol taraf)
            if cfg.esp_health and e.health then
                local bw = 4; local bx = x - bw - 2
                d.hpbg.Position=Vector2.new(bx, tp.Y); d.hpbg.Size=Vector2.new(bw,h); d.hpbg.Visible=true
                d.hpbar.Position=Vector2.new(bx, tp.Y + h*(1-hpR))
                d.hpbar.Size=Vector2.new(bw, h*hpR)
                d.hpbar.Color=hpC; d.hpbar.Visible=true
            else d.hpbg.Visible=false; d.hpbar.Visible=false end

            -- dist
            if cfg.esp_distance and lroot then
                local dst = math.floor((lroot.Position-root.Position).Magnitude)
                d.dist.Text=dst.."m"; d.dist.Position=Vector2.new(tp.X,bp.Y+4); d.dist.Visible=true
            else d.dist.Visible=false end
        else
            for _,dr in pairs(d) do dr.Visible=false end
        end
    end
end)

-- ═══════════════════════════════════════════════════════
--  GUI — BLACK / BLUE THEME, CANLOU SHADOW, ANİMASYONLU
-- ═══════════════════════════════════════════════════════
local sg = Instance.new("ScreenGui")
sg.Name = "DeltaFarm"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local ok2 = pcall(function() sg.Parent = game:GetService("CoreGui") end)
if not ok2 or not sg.Parent then sg.Parent = lp:WaitForChild("PlayerGui") end

-- Renk Paleti
local C = {
    bg       = Color3.fromRGB(5,   5,   12),
    panel    = Color3.fromRGB(10,  12,  22),
    panelHov = Color3.fromRGB(14,  18,  32),
    border   = Color3.fromRGB(0,   60,  140),
    accent   = Color3.fromRGB(0,   120, 255),
    accent2  = Color3.fromRGB(0,   200, 255),
    glow     = Color3.fromRGB(0,   80,  200),
    on       = Color3.fromRGB(0,   200, 100),
    off      = Color3.fromRGB(40,  40,  60),
    text     = Color3.fromRGB(220, 230, 255),
    sub      = Color3.fromRGB(90,  110, 160),
    danger   = Color3.fromRGB(220, 50,  50),
    white    = Color3.fromRGB(255, 255, 255),
}

local function tw(obj, props, t, style, dir)
    TweenService:Create(obj,
        TweenInfo.new(t or 0.2, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
        props):Play()
end
local function corner(p, r) local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or 6); c.Parent=p end
local function stroke(p, col, th) local s=Instance.new("UIStroke"); s.Color=col or C.border; s.Thickness=th or 1; s.Parent=p end
local function grad(p, c0, c1, rot) local g=Instance.new("UIGradient"); g.Color=ColorSequence.new(c0,c1); g.Rotation=rot or 90; g.Parent=p end

-- Shadow layer (outer glow)
local shadow = Instance.new("ImageLabel")
shadow.Name = "Shadow"
shadow.AnchorPoint = Vector2.new(0.5,0.5)
shadow.BackgroundTransparency = 1
shadow.Position = UDim2.new(0.5,0,0.5,0)
shadow.Size = UDim2.new(0,420,0,520)
shadow.Image = "rbxassetid://6014261993"  -- softglow
shadow.ImageColor3 = C.glow
shadow.ImageTransparency = 0.3
shadow.ScaleType = Enum.ScaleType.Slice
shadow.SliceCenter = Rect.new(49,49,450,450)
shadow.Parent = sg

-- Main frame
local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5,0.5)
main.Size = UDim2.new(0,370,0,470)
main.Position = UDim2.new(0.5,0,0.5,0)
main.BackgroundColor3 = C.bg
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.ClipsDescendants = false
main.Parent = sg
corner(main, 10)
stroke(main, C.border, 1.5)

-- Sync shadow to main drag
RunService.RenderStepped:Connect(function()
    shadow.Position = UDim2.new(0, main.AbsolutePosition.X + main.AbsoluteSize.X/2,
                                 0, main.AbsolutePosition.Y + main.AbsoluteSize.Y/2)
end)

-- Gradient overlay
local bgGrad = Instance.new("Frame")
bgGrad.Size = UDim2.new(1,0,0.5,0)
bgGrad.BackgroundColor3 = Color3.fromRGB(0,20,60)
bgGrad.BorderSizePixel = 0
bgGrad.ZIndex = 0
bgGrad.Parent = main
corner(bgGrad,10)
grad(bgGrad, Color3.fromRGB(0,20,60), C.bg)
local clip = Instance.new("Frame")
clip.Size = UDim2.new(1,0,1,0)
clip.BackgroundTransparency = 1
clip.ClipsDescendants = true
clip.ZIndex = 1
clip.Parent = main

-- Animated glow lines (decorative)
local glowLine = Instance.new("Frame")
glowLine.Size = UDim2.new(0,2,0,80)
glowLine.Position = UDim2.new(0,-2,0,40)
glowLine.BackgroundColor3 = C.accent
glowLine.BorderSizePixel = 0
glowLine.ZIndex = 10
glowLine.Parent = main
corner(glowLine, 2)

local function animGlowLine()
    tw(glowLine, {Position=UDim2.new(0,-2,0,40),  Size=UDim2.new(0,2,0,80)},  0.0)
    tw(glowLine, {Position=UDim2.new(0,-2,0,350), Size=UDim2.new(0,2,0,30)},  1.8, Enum.EasingStyle.Quad)
    task.delay(1.9, animGlowLine)
end
animGlowLine()

-- Header
local header = Instance.new("Frame")
header.Size = UDim2.new(1,0,0,52)
header.BackgroundColor3 = Color3.fromRGB(0,10,30)
header.BorderSizePixel = 0
header.ZIndex = 5
header.Parent = main
corner(header,10)
grad(header, Color3.fromRGB(0,15,45), Color3.fromRGB(0,8,22))
stroke(header, Color3.fromRGB(0,70,160), 1)

-- Header bottom separator glow
local sepGlow = Instance.new("Frame")
sepGlow.Size = UDim2.new(1,0,0,1)
sepGlow.Position = UDim2.new(0,0,1,-1)
sepGlow.BackgroundColor3 = C.accent
sepGlow.BorderSizePixel = 0
sepGlow.Parent = header
grad(sepGlow, Color3.fromRGB(0,0,0), C.accent2, 0)

-- Logo + Title
local logoFrame = Instance.new("Frame")
logoFrame.Size = UDim2.new(0,30,0,30)
logoFrame.Position = UDim2.new(0,12,0.5,-15)
logoFrame.BackgroundColor3 = C.accent
logoFrame.BorderSizePixel = 0
logoFrame.ZIndex = 6
logoFrame.Parent = header
corner(logoFrame, 6)
grad(logoFrame, C.accent, C.accent2)

local logoTxt = Instance.new("TextLabel")
logoTxt.Size = UDim2.new(1,0,1,0)
logoTxt.BackgroundTransparency = 1
logoTxt.Text = "DF"
logoTxt.TextColor3 = C.white
logoTxt.TextSize = 13
logoTxt.Font = Enum.Font.GothamBold
logoTxt.ZIndex = 7
logoTxt.Parent = logoFrame

local titleMain = Instance.new("TextLabel")
titleMain.Size = UDim2.new(0,160,0,22)
titleMain.Position = UDim2.new(0,50,0,8)
titleMain.BackgroundTransparency = 1
titleMain.Text = "Delta Farm"
titleMain.TextColor3 = C.white
titleMain.TextSize = 16
titleMain.Font = Enum.Font.GothamBold
titleMain.TextXAlignment = Enum.TextXAlignment.Left
titleMain.ZIndex = 6
titleMain.Parent = header

local titleSub = Instance.new("TextLabel")
titleSub.Size = UDim2.new(0,180,0,14)
titleSub.Position = UDim2.new(0,50,0,30)
titleSub.BackgroundTransparency = 1
titleSub.Text = "Blox Fruits  ·  v3.0"
titleSub.TextColor3 = C.sub
titleSub.TextSize = 10
titleSub.Font = Enum.Font.Gotham
titleSub.TextXAlignment = Enum.TextXAlignment.Left
titleSub.ZIndex = 6
titleSub.Parent = header

-- Animated dot on logo
local function pulseLogo()
    tw(logoFrame, {BackgroundColor3 = C.accent2}, 0.9)
    task.delay(0.9, function()
        tw(logoFrame, {BackgroundColor3 = C.accent}, 0.9)
        task.delay(0.9, pulseLogo)
    end)
end
pulseLogo()

-- Close button
local xBtn = Instance.new("TextButton")
xBtn.Size = UDim2.new(0,26,0,26)
xBtn.Position = UDim2.new(1,-38,0.5,-13)
xBtn.BackgroundColor3 = Color3.fromRGB(160,30,30)
xBtn.Text = "✕"
xBtn.TextColor3 = C.white
xBtn.TextSize = 12
xBtn.Font = Enum.Font.GothamBold
xBtn.BorderSizePixel = 0
xBtn.ZIndex = 7
xBtn.Parent = header
corner(xBtn, 5)
xBtn.MouseEnter:Connect(function() tw(xBtn,{BackgroundColor3=C.danger},0.1) end)
xBtn.MouseLeave:Connect(function() tw(xBtn,{BackgroundColor3=Color3.fromRGB(160,30,30)},0.1) end)
xBtn.MouseButton1Click:Connect(function()
    tw(main,  {Size=UDim2.new(0,0,0,0)}, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    tw(shadow,{ImageTransparency=1},      0.3)
    task.delay(0.3, function() main.Visible=false end)
end)

-- Tab bar
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1,0,0,34)
tabBar.Position = UDim2.new(0,0,0,52)
tabBar.BackgroundColor3 = Color3.fromRGB(0,8,22)
tabBar.BorderSizePixel = 0
tabBar.ZIndex = 5
tabBar.Parent = main

local tabLL = Instance.new("UIListLayout")
tabLL.FillDirection = Enum.FillDirection.Horizontal
tabLL.Parent = tabBar

local tabIndicator = Instance.new("Frame")
tabIndicator.Size = UDim2.new(0,80,0,2)
tabIndicator.Position = UDim2.new(0,0,1,-2)
tabIndicator.BackgroundColor3 = C.accent
tabIndicator.BorderSizePixel = 0
tabIndicator.ZIndex = 6
tabIndicator.Parent = tabBar
corner(tabIndicator, 2)
grad(tabIndicator, C.accent, C.accent2)

-- Content
local content = Instance.new("Frame")
content.Size = UDim2.new(1,-16,1,-94)
content.Position = UDim2.new(0,8,0,90)
content.BackgroundTransparency = 1
content.ZIndex = 5
content.Parent = main

local tabFrames  = {}
local tabButtons = {}
local tabNames   = {"FARM","AIMBOT","ESP","MISC"}
local activeTab  = nil

local function switchTab(name)
    for n,f in pairs(tabFrames) do f.Visible = (n==name) end
    for n,b in pairs(tabButtons) do
        if n==name then
            tw(b,{TextColor3=C.accent2},0.15)
            tw(tabIndicator,{
                Position=UDim2.new(0, b.AbsolutePosition.X - tabBar.AbsolutePosition.X, 1,-2),
                Size=UDim2.new(0,b.AbsoluteSize.X,0,2)
            },0.2)
        else
            tw(b,{TextColor3=C.sub},0.15)
        end
    end
    activeTab = name
end

for _, name in ipairs(tabNames) do
    local f = Instance.new("ScrollingFrame")
    f.Size = UDim2.new(1,0,1,0)
    f.BackgroundTransparency = 1
    f.ScrollBarThickness = 2
    f.ScrollBarImageColor3 = C.border
    f.CanvasSize = UDim2.new(0,0,0,400)
    f.Visible = false
    f.ZIndex = 5
    f.Parent = content
    tabFrames[name] = f

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, math.floor(370/4), 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = name
    btn.TextColor3 = C.sub
    btn.TextSize = 11
    btn.Font = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.ZIndex = 6
    btn.Parent = tabBar
    tabButtons[name] = btn
    btn.MouseButton1Click:Connect(function() switchTab(name) end)
    btn.MouseEnter:Connect(function() if activeTab~=name then tw(btn,{TextColor3=C.text},0.1) end end)
    btn.MouseLeave:Connect(function() if activeTab~=name then tw(btn,{TextColor3=C.sub},0.1) end end)
end

-- ── Widget Builders ──────────────────────────────────
local function mkSection(parent, label, y)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1,0,0,18)
    lbl.Position = UDim2.new(0,0,0,y)
    lbl.BackgroundTransparency = 1
    lbl.Text = "  " .. string.upper(label)
    lbl.TextColor3 = C.accent
    lbl.TextSize = 10
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6
    lbl.Parent = parent
end

local function mkToggle(parent, label, desc, cfgKey, y)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1,0,0,54)
    row.Position = UDim2.new(0,0,0,y)
    row.BackgroundColor3 = C.panel
    row.BorderSizePixel = 0
    row.ZIndex = 6
    row.Parent = parent
    corner(row,8)
    stroke(row, Color3.fromRGB(0,40,100), 1)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1,-70,0,22)
    lbl.Position = UDim2.new(0,12,0,8)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = C.text
    lbl.TextSize = 13
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 7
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
        sub.ZIndex = 7
        sub.Parent = row
    end

    -- Pill toggle
    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0,46,0,24)
    pill.Position = UDim2.new(1,-56,0.5,-12)
    pill.BackgroundColor3 = cfg[cfgKey] and C.on or C.off
    pill.BorderSizePixel = 0
    pill.ZIndex = 7
    pill.Parent = row
    corner(pill,12)

    -- pill glow (sadece ON iken)
    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = cfg[cfgKey] and C.on or C.off
    pillStroke.Thickness = cfg[cfgKey] and 1.5 or 0
    pillStroke.Parent = pill

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0,18,0,18)
    knob.Position = cfg[cfgKey] and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9)
    knob.BackgroundColor3 = C.white
    knob.BorderSizePixel = 0
    knob.ZIndex = 8
    knob.Parent = pill
    corner(knob,9)

    local clickZone = Instance.new("TextButton")
    clickZone.Size = UDim2.new(1,0,1,0)
    clickZone.BackgroundTransparency = 1
    clickZone.Text = ""
    clickZone.ZIndex = 9
    clickZone.Parent = row

    clickZone.MouseButton1Click:Connect(function()
        cfg[cfgKey] = not cfg[cfgKey]
        if cfg[cfgKey] then
            tw(pill, {BackgroundColor3=C.on}, 0.18)
            tw(pillStroke, {Color=C.on, Thickness=1.5}, 0.18)
            tw(knob, {Position=UDim2.new(1,-21,0.5,-9)}, 0.18, Enum.EasingStyle.Back)
        else
            tw(pill, {BackgroundColor3=C.off}, 0.18)
            tw(pillStroke, {Color=C.off, Thickness=0}, 0.18)
            tw(knob, {Position=UDim2.new(0,3,0.5,-9)}, 0.18, Enum.EasingStyle.Back)
        end
    end)

    row.MouseEnter:Connect(function() tw(row,{BackgroundColor3=C.panelHov},0.1) end)
    row.MouseLeave:Connect(function() tw(row,{BackgroundColor3=C.panel},0.1) end)
end

local function mkSlider(parent, label, cfgKey, minV, maxV, y, fmt)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1,0,0,62)
    row.Position = UDim2.new(0,0,0,y)
    row.BackgroundColor3 = C.panel
    row.BorderSizePixel = 0
    row.ZIndex = 6
    row.Parent = parent
    corner(row,8)
    stroke(row, Color3.fromRGB(0,40,100), 1)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.6,0,0,20)
    lbl.Position = UDim2.new(0,12,0,8)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = C.text
    lbl.TextSize = 13
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 7
    lbl.Parent = row

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.new(0.4,0,0,20)
    valLbl.Position = UDim2.new(0.6,0,0,8)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = string.format(fmt or "%d", cfg[cfgKey])
    valLbl.TextColor3 = C.accent2
    valLbl.TextSize = 13
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.ZIndex = 7
    valLbl.Parent = row

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1,-24,0,6)
    track.Position = UDim2.new(0,12,0,40)
    track.BackgroundColor3 = Color3.fromRGB(0,20,55)
    track.BorderSizePixel = 0
    track.ZIndex = 7
    track.Parent = row
    corner(track,3)
    stroke(track, Color3.fromRGB(0,50,120), 1)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((cfg[cfgKey]-minV)/(maxV-minV),0,1,0)
    fill.BackgroundColor3 = C.accent
    fill.BorderSizePixel = 0
    fill.ZIndex = 8
    fill.Parent = track
    corner(fill,3)
    grad(fill, C.accent, C.accent2, 0)

    -- Knob
    local kn = Instance.new("Frame")
    kn.Size = UDim2.new(0,12,0,12)
    kn.AnchorPoint = Vector2.new(0.5,0.5)
    kn.BackgroundColor3 = C.white
    kn.BorderSizePixel = 0
    kn.ZIndex = 9
    kn.Parent = track
    corner(kn,6)
    kn.Position = UDim2.new((cfg[cfgKey]-minV)/(maxV-minV),0,0.5,0)

    local dragging = false
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1,0,3,0)
    btn.Position = UDim2.new(0,0,-1,0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.ZIndex = 10
    btn.Parent = track
    btn.MouseButton1Down:Connect(function() dragging=true end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end
    end)
    RunService.RenderStepped:Connect(function()
        if not dragging then return end
        local mouse = UserInputService:GetMouseLocation()
        local abs = track.AbsolutePosition; local sz = track.AbsoluteSize
        local t = math.clamp((mouse.X-abs.X)/sz.X,0,1)
        cfg[cfgKey] = math.floor(minV + t*(maxV-minV))
        fill.Size = UDim2.new(t,0,1,0)
        kn.Position = UDim2.new(t,0,0.5,0)
        valLbl.Text = string.format(fmt or "%d", cfg[cfgKey])
    end)

    row.MouseEnter:Connect(function() tw(row,{BackgroundColor3=C.panelHov},0.1) end)
    row.MouseLeave:Connect(function() tw(row,{BackgroundColor3=C.panel},0.1) end)
end

local function mkCycleBtn(parent, label, cfgKey, options, y)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1,0,0,52)
    row.Position = UDim2.new(0,0,0,y)
    row.BackgroundColor3 = C.panel
    row.BorderSizePixel = 0
    row.ZIndex = 6
    row.Parent = parent
    corner(row,8)
    stroke(row, Color3.fromRGB(0,40,100), 1)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.5,0,1,0)
    lbl.Position = UDim2.new(0,12,0,0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = C.text
    lbl.TextSize = 13
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 7
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0,120,0,28)
    btn.Position = UDim2.new(1,-132,0.5,-14)
    btn.BackgroundColor3 = Color3.fromRGB(0,30,80)
    btn.Text = tostring(cfg[cfgKey])
    btn.TextColor3 = C.accent2
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.ZIndex = 7
    btn.Parent = row
    corner(btn,6)
    stroke(btn, C.border, 1)

    local idx = 1
    for i,v in ipairs(options) do if v==cfg[cfgKey] then idx=i end end

    btn.MouseButton1Click:Connect(function()
        idx = idx % #options + 1
        cfg[cfgKey] = options[idx]
        btn.Text = tostring(options[idx])
        tw(btn,{BackgroundColor3=Color3.fromRGB(0,60,140)},0.08)
        task.delay(0.08,function() tw(btn,{BackgroundColor3=Color3.fromRGB(0,30,80)},0.12) end)
    end)
    btn.MouseEnter:Connect(function() tw(btn,{BackgroundColor3=Color3.fromRGB(0,45,110)},0.1) end)
    btn.MouseLeave:Connect(function() tw(btn,{BackgroundColor3=Color3.fromRGB(0,30,80)},0.1) end)
    row.MouseEnter:Connect(function() tw(row,{BackgroundColor3=C.panelHov},0.1) end)
    row.MouseLeave:Connect(function() tw(row,{BackgroundColor3=C.panel},0.1) end)
end

-- ════════════ FARM TAB ════════════
local ft = tabFrames["FARM"]
mkSection(ft, "⚔  GENEL",   2)
mkToggle(ft, "Auto Farm",     "Adanın NPC'lerini kes",      "autofarm",    22)
mkToggle(ft, "Auto Teleport", "Moba ışınla",                "auto_tp",     80)
mkSection(ft, "⚔  SALDIRI", 140)
mkToggle(ft, "Farm M1",       "Yakın dövüş / meyve M1",    "farm_m1",    160)
mkToggle(ft, "Farm Skills",   "Z X C V skilleri at",       "farm_skills", 218)
mkSection(ft, "🦴  BONE",    278)
mkToggle(ft, "Auto Bone",     "Bone düşüren mobu kes, topla","auto_bone",  298)
mkSlider(ft, "Kill Range",    "kill_aura_range", 5, 60, 356)

-- ════════════ AIMBOT TAB ════════════
local at = tabFrames["AIMBOT"]
mkSection(at, "🎯  AIMBOT",    2)
mkToggle(at, "Aimbot",         "Q basılıyken aktif",        "aimbot",        22)
mkToggle(at, "Aim Assist",     "En yakın oyuncuya kilit",   "aim_assist",    80)
mkToggle(at, "Silent Aim",     "Saldırı oyuncuya değsin",   "silent_aim",   138)
mkSection(at, "⚙  AYARLAR", 198)
mkSlider(at, "FOV",            "aimbot_fov",    20, 400, 218)
mkSlider(at, "Smooth",         "aimbot_smooth",  1, 100, 284)
mkCycleBtn(at,"Bone",          "aimbot_bone", {"Head","HumanoidRootPart","Torso","UpperTorso"}, 350)

-- ════════════ ESP TAB ════════════
local et = tabFrames["ESP"]
mkSection(et, "👁  ESP",       2)
mkToggle(et, "ESP Aktif",      "Tüm ESP",                   "esp",            22)
mkToggle(et, "Kutu",           "Oyuncu / mob kutusu",       "esp_box",        80)
mkToggle(et, "İsim",           "Oyuncu ismi",               "esp_name",      138)
mkToggle(et, "Level",          "Oyuncu seviyesi",           "esp_level",     196)
mkToggle(et, "Fruit",          "Devil fruit türü",          "esp_fruit",     254)
mkToggle(et, "Can Barı",       "HP çubuğu",                 "esp_health",    312)
mkToggle(et, "Mesafe",         "Metre cinsinden",           "esp_distance",  370)

-- ════════════ MISC TAB ════════════
local mt = tabFrames["MISC"]

-- Status card
local statusCard = Instance.new("Frame")
statusCard.Size = UDim2.new(1,0,0,80)
statusCard.Position = UDim2.new(0,0,0,4)
statusCard.BackgroundColor3 = C.panel
statusCard.BorderSizePixel = 0
statusCard.ZIndex = 6
statusCard.Parent = mt
corner(statusCard,8)
stroke(statusCard, Color3.fromRGB(0,40,100), 1)

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.new(0,8,0,8)
statusDot.Position = UDim2.new(0,12,0,12)
statusDot.BackgroundColor3 = C.on
statusDot.BorderSizePixel = 0
statusDot.ZIndex = 7
statusDot.Parent = statusCard
corner(statusDot,4)

local statusTitle = Instance.new("TextLabel")
statusTitle.Size = UDim2.new(1,-30,0,18)
statusTitle.Position = UDim2.new(0,26,0,6)
statusTitle.BackgroundTransparency = 1
statusTitle.Text = "Script Aktif"
statusTitle.TextColor3 = C.on
statusTitle.TextSize = 13
statusTitle.Font = Enum.Font.GothamBold
statusTitle.TextXAlignment = Enum.TextXAlignment.Left
statusTitle.ZIndex = 7
statusTitle.Parent = statusCard

local statusInfo = Instance.new("TextLabel")
statusInfo.Size = UDim2.new(1,-20,0,46)
statusInfo.Position = UDim2.new(0,10,0,30)
statusInfo.BackgroundTransparency = 1
statusInfo.Text = ""
statusInfo.TextColor3 = C.sub
statusInfo.TextSize = 11
statusInfo.Font = Enum.Font.Gotham
statusInfo.TextWrapped = true
statusInfo.TextXAlignment = Enum.TextXAlignment.Left
statusInfo.ZIndex = 7
statusInfo.Parent = statusCard

RunService.Heartbeat:Connect(function()
    local farmStr  = cfg.autofarm  and "✓ ON" or "✗ OFF"
    local espStr   = cfg.esp       and "✓ ON" or "✗ OFF"
    local abStr    = cfg.aimbot    and "✓ ON" or "✗ OFF"
    local aaStr    = cfg.aim_assist and "✓ ON" or "✗ OFF"
    local boneStr  = cfg.auto_bone and "✓ ON" or "✗ OFF"
    statusInfo.Text = "Farm: "..farmStr.."   Auto Bone: "..boneStr.."\nESP: "..espStr.."   Aimbot: "..abStr.."   Assist: "..aaStr
    statusDot.BackgroundColor3 = cfg.autofarm and C.on or C.danger
end)

-- Keybind info
local keyCard = Instance.new("Frame")
keyCard.Size = UDim2.new(1,0,0,80)
keyCard.Position = UDim2.new(0,0,0,92)
keyCard.BackgroundColor3 = C.panel
keyCard.BorderSizePixel = 0
keyCard.ZIndex = 6
keyCard.Parent = mt
corner(keyCard,8)
stroke(keyCard, Color3.fromRGB(0,40,100), 1)

local keyTxt = Instance.new("TextLabel")
keyTxt.Size = UDim2.new(1,-20,1,-16)
keyTxt.Position = UDim2.new(0,10,0,8)
keyTxt.BackgroundTransparency = 1
keyTxt.Text = "INSERT  →  Menü aç / kapat\nQ (basılı tut)  →  Aimbot\nFarm açıksa otomatik başlar"
keyTxt.TextColor3 = C.sub
keyTxt.TextSize = 12
keyTxt.Font = Enum.Font.Gotham
keyTxt.TextWrapped = true
keyTxt.TextXAlignment = Enum.TextXAlignment.Left
keyTxt.ZIndex = 7
keyTxt.Parent = keyCard

-- ════════════ INSERT TOGGLE ════════════
local OPEN_SIZE = UDim2.new(0,370,0,470)
local OPEN_POS  = UDim2.new(0.5,-185,0.5,-235)

UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == cfg.menu_key then
        if main.Visible then
            tw(main,   {Size=UDim2.new(0,0,0,0), Position=UDim2.new(0.5,0,0.5,0)}, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.In)
            tw(shadow, {ImageTransparency=1}, 0.28)
            task.delay(0.28, function() main.Visible=false end)
        else
            main.Visible = true
            main.Size = UDim2.new(0,0,0,0)
            main.Position = UDim2.new(0.5,0,0.5,0)
            shadow.ImageTransparency = 1
            tw(main,   {Size=OPEN_SIZE, Position=OPEN_POS}, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            tw(shadow, {ImageTransparency=0.3}, 0.35)
        end
    end
end)

-- ════════════ İLK AÇILIŞ ANİMASYONU ════════════
main.Size = UDim2.new(0,0,0,0)
main.Position = UDim2.new(0.5,0,0.5,0)
shadow.ImageTransparency = 1
task.defer(function()
    tw(main,   {Size=OPEN_SIZE, Position=OPEN_POS}, 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    tw(shadow, {ImageTransparency=0.3}, 0.45)
    task.wait(0.1)
    switchTab("FARM")
end)

print("[DeltaFarm v3.0] Yuklendi — INSERT = menu")
