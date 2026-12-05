-- ╔═══════════════════════════════════════════════════╗
-- ║  DeltaFarm v4.0 | Blox Fruits | Redz Hub Style  ║
-- ╚═══════════════════════════════════════════════════╝
local Players         = game:GetService("Players")
local RunService      = game:GetService("RunService")
local UserInputService= game:GetService("UserInputService")
local TweenService    = game:GetService("TweenService")
local VIM             = game:GetService("VirtualInputManager")
local lp              = Players.LocalPlayer
local cam             = workspace.CurrentCamera

-- ══════════════════════════════════════════
--  CFG
-- ══════════════════════════════════════════
local cfg = {
    autofarm       = false,
    auto_tp        = false,
    farm_m1        = false,
    farm_skills    = false,
    auto_bone      = false,
    kill_range     = 12,
    skill_cd       = 2.0,

    fruit_tp       = false,   -- yerdeki meyvelere ışınla
    fruit_eat      = false,   -- ışınlayınca otomatik ye
    fruit_range    = 96000,

    aimbot         = false,
    aim_assist     = false,
    silent_aim     = false,
    aimbot_fov     = 360,
    aimbot_smooth  = 12,
    aimbot_bone    = "Head",
    aimbot_key     = Enum.KeyCode.Q,

    esp            = false,
    esp_box        = false,
    esp_name       = false,
    esp_health     = false,
    esp_distance   = false,
    esp_level      = false,
    esp_fruit      = false,

    menu_key       = Enum.KeyCode.Insert,
}

-- ══════════════════════════════════════════
--  ISLAND LEVEL TABLE (Sea 1 + Sea 2 + Sea 3)
-- ══════════════════════════════════════════
local ISLANDS = {
    -- {minLvl, maxLvl, position, name}
    {0,   15,  Vector3.new(977,  124, 1430),  "Starter Island"},
    {15,  30,  Vector3.new(-1748,8,  -423),   "Jungle"},
    {30,  60,  Vector3.new(-3084,8,  3310),   "Pirate Village"},
    {60,  90,  Vector3.new(5016, 8,  -3827),  "Desert"},
    {90,  120, Vector3.new(-376, 8,  6300),   "Snow Mountain"},
    {120, 150, Vector3.new(-3680,8,  876),    "Marine Fortress"},
    {150, 190, Vector3.new(4230, 8,  -3010),  "Skylands"},
    {190, 250, Vector3.new(-2700,8,  -1900),  "Prison"},
    {250, 325, Vector3.new(2130, 32, -5600),  "Colosseum"},
    {325, 375, Vector3.new(-6900,8,  2300),   "Magma Village"},
    {375, 450, Vector3.new(2200, 8,  5500),   "Upper Skylands"},
    {450, 550, Vector3.new(-8700,8,  -1200),  "Ice Castle"},
    {550, 650, Vector3.new(2900, 56, -9700),  "Underwater City"},
    {650, 700, Vector3.new(-11000,8,-3200),   "Fountain City"},
    -- Sea 2
    {700,  850,  Vector3.new(2093, 73, -16600), "Kingdom of Rose"},
    {850,  950,  Vector3.new(-3600,8, -16000),  "Graveyard"},
    {950,  1050, Vector3.new(5700, 8, -18000),  "Green Zone"},
    {1050, 1200, Vector3.new(-6700,8, -18000),  "Flower Hill"},
    {1200, 1350, Vector3.new(2200, 8, -22000),  "Great Tree"},
    {1350, 1500, Vector3.new(-3400,8, -22000),  "Mansion"},
    {1500, 1575, Vector3.new(5000, 8, -25000),  "Dressrosa"},
    -- Sea 3
    {1575, 1725, Vector3.new(-13000,8,-3500),   "Port Town"},
    {1725, 1875, Vector3.new(-16000,8,-4200),   "Hydra Island"},
    {1875, 1975, Vector3.new(-19000,8,-4000),   "Floating Turtle"},
    {1975, 2075, Vector3.new(-22000,8,-4500),   "Haunted Castle"},
    {2075, 2300, Vector3.new(-25000,8,-4000),   "Sea of Treats"},
    {2300, 2450, Vector3.new(-28000,8,-4000),   "Cake Island"},
    {2450, 2550, Vector3.new(-31000,8,-4000),   "Candy Island"},
    {2550, 2700, Vector3.new(-34000,8,-4000),   "Ice Cream Island"},
    {2700, 9999, Vector3.new(-37000,8,-4000),   "Dragon's Den"},
}

local function getPlayerLevel()
    local ls = lp:FindFirstChild("leaderstats")
    if ls then
        local lv = ls:FindFirstChild("Level") or ls:FindFirstChild("Lvl")
        if lv then return tonumber(lv.Value) or 1 end
    end
    return 1
end

local function getBestIsland(lvl)
    local best = ISLANDS[1]
    for _, isl in ipairs(ISLANDS) do
        if lvl >= isl[1] and lvl < isl[2] then return isl end
    end
    return best
end

-- ══════════════════════════════════════════
--  UTIL
-- ══════════════════════════════════════════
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
    local f = getStat(pl,"Fruit") or getStat(pl,"Devil Fruit")
    if f ~= "?" then return f end
    local c = pl.Character
    if c then for _, t in ipairs(c:GetChildren()) do
        if t:IsA("Tool") and t.Name:lower():find("fruit") then return t.Name end
    end end
    return "None"
end

-- ══════════════════════════════════════════
--  MOB CACHE
-- ══════════════════════════════════════════
local mobCache  = {}
local scanT     = 0
local SCAN_INT  = 0.5
local ISL_R     = 180

local function scanMobs()
    local lroot = getRoot(lp)
    if not lroot then mobCache={} return end
    local lpos = lroot.Position
    mobCache = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isMob(obj) then
            local root = obj:FindFirstChild("HumanoidRootPart")
            if root and (root.Position-lpos).Magnitude < ISL_R then
                table.insert(mobCache, obj)
            end
        end
    end
end

local function nearestMob(range)
    local lroot = getRoot(lp); if not lroot then return nil end
    local best, bd = nil, range or 9999
    for _, obj in ipairs(mobCache) do
        local root = obj:FindFirstChild("HumanoidRootPart")
        if root then
            local d = (lroot.Position - root.Position).Magnitude
            if d < bd then bd=d; best=obj end
        end
    end
    return best
end

local function nearestPlayer()
    local lroot = getRoot(lp); if not lroot then return nil end
    local best, bd = nil, math.huge
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl~=lp and isAlive(pl) then
            local root = getRoot(pl)
            if root then
                local d = (lroot.Position - root.Position).Magnitude
                if d < bd then bd=d; best=pl end
            end
        end
    end
    return best
end

-- ══════════════════════════════════════════
--  FARM
-- ══════════════════════════════════════════
local function tpTo(pos_or_model, off)
    local lroot = getRoot(lp); if not lroot then return end
    local pos
    if typeof(pos_or_model) == "Vector3" then pos = pos_or_model
    else
        local root = pos_or_model:FindFirstChild("HumanoidRootPart")
        if root then pos = root.Position else return end
    end
    lroot.CFrame = CFrame.new(pos + (off or Vector3.new(0,2.5,0)))
end

local function fireM1()
    local char = lp.Character; if not char then return end
    local tool = char:FindFirstChildOfClass("Tool"); if not tool then return end
    local re = tool:FindFirstChildOfClass("RemoteEvent")
    if re then re:FireServer("M1")
    else local a=tool:FindFirstChild("Activate"); if a then a:FireServer() end end
end

local SKILL_KEYS = {Enum.KeyCode.Z,Enum.KeyCode.X,Enum.KeyCode.C,Enum.KeyCode.V}
local function fireSkill(i)
    local k = SKILL_KEYS[i]; if not k then return end
    VIM:SendKeyEvent(true, k, false, game)
    task.wait(0.04)
    VIM:SendKeyEvent(false, k, false, game)
end

-- kemik toplama yok: mobdan zaten düşüyor, otomatik alınıyor

-- Fruit on ground TP
local function tpToFruit()
    local lroot = getRoot(lp); if not lroot then return end
    for _, obj in ipairs(workspace:GetDescendants()) do
        local name = obj.Name:lower()
        if (obj:IsA("BasePart") or obj:IsA("Model")) and
           (name:find("fruit") or name:find("meyve")) then
            local pos
            if obj:IsA("BasePart") then pos = obj.Position
            elseif obj:IsA("Model") and obj.PrimaryPart then pos = obj.PrimaryPart.Position end
            if pos and (lroot.Position-pos).Magnitude < cfg.fruit_range then
                tpTo(pos)
                task.wait(0.1)
                if cfg.fruit_eat then
                    -- Blox Fruits eat remote
                    local re = obj:FindFirstChildOfClass("RemoteEvent")
                       or obj:FindFirstChildOfClass("RemoteFunction")
                    if re then
                        if re:IsA("RemoteEvent") then re:FireServer()
                        else pcall(function() re:InvokeServer() end) end
                    end
                end
            end
        end
    end
end

local skillAccum = 0
local farmAccum  = 0
local islandTpCd = 0

RunService.Heartbeat:Connect(function(dt)
    scanT = scanT + dt
    if scanT >= SCAN_INT then scanT=0; scanMobs() end

    if cfg.fruit_tp then tpToFruit() end

    if not cfg.autofarm then return end
    local hum = getHum(lp)
    if not hum or hum.Health <= 0 then return end

    farmAccum  = farmAccum  + dt
    islandTpCd = islandTpCd + dt

    -- Her 5s: lvl'e göre doğru adada mı? Değilse ışınla
    if islandTpCd >= 5 then
        islandTpCd = 0
        local lvl  = getPlayerLevel()
        local isl  = getBestIsland(lvl)
        local lroot = getRoot(lp)
        if lroot and (lroot.Position - isl[3]).Magnitude > 250 then
            tpTo(isl[3])
            task.wait(1) -- ışınlandıktan sonra scan güncellenir
            scanMobs()
        end
    end

    if farmAccum < 0.06 then return end
    farmAccum = 0

    -- Mob yoksa adaya tekrar ışınla ve tara
    local mob = nearestMob(ISL_R)
    if not mob then
        local lvl = getPlayerLevel()
        local isl = getBestIsland(lvl)
        tpTo(isl[3])
        return
    end

    -- Moba git, üstüne çık, vur
    if cfg.auto_tp then tpTo(mob) end
    if cfg.farm_m1 then fireM1() end

    skillAccum = skillAccum + 0.06
    if cfg.farm_skills and skillAccum >= cfg.skill_cd then
        skillAccum = 0
        task.spawn(function()
            for i=1,4 do fireSkill(i); task.wait(0.18) end
        end)
    end
end)

-- ══════════════════════════════════════════
--  AIMBOT / SILENT AIM
-- ══════════════════════════════════════════
local function hookSA()
    local mt = pcall(getrawmetatable, game) and getrawmetatable(game)
    if not mt then return end
    pcall(function()
        local old = mt.__namecall
        setreadonly(mt, false)
        mt.__namecall = newcclosure(function(self, ...)
            local m = getnamecallmethod()
            if m == "FireServer" or m == "InvokeServer" then
                -- silent aim: Vector3/CFrame argümanlarını hedefe yönlendir
                if cfg.silent_aim or cfg.aimbot then
                    local t = nearestPlayer() or nearestMob()
                    if t then
                        local c = t.Character or t
                        local b = c:FindFirstChild(cfg.aimbot_bone) or c:FindFirstChild("HumanoidRootPart")
                        if b then
                            local args = {...}
                            local patched = false
                            for i,v in ipairs(args) do
                                if typeof(v)=="Vector3" then args[i]=b.Position; patched=true end
                                if typeof(v)=="CFrame"  then args[i]=CFrame.new(b.Position); patched=true end
                            end
                            if patched then
                                return old(self, table.unpack(args))
                            end
                        end
                    end
                end
            end
            return old(self, ...)
        end)
        setreadonly(mt, true)
    end)
end
hookSA()

RunService.RenderStepped:Connect(function()
    if cfg.aim_assist then
        local t = nearestPlayer()
        if t then
            local c = t.Character
            local b = c and (c:FindFirstChild(cfg.aimbot_bone) or c:FindFirstChild("HumanoidRootPart"))
            if b then
                local sp, on = w2s(b.Position)
                if on then
                    local ctr = Vector2.new(cam.ViewportSize.X/2, cam.ViewportSize.Y/2)
                    local d   = sp - ctr
                    if d.Magnitude < cfg.aimbot_fov then
                        local s = math.clamp(cfg.aimbot_smooth/100,0.01,1)
                        mousemoverel(d.X*s, d.Y*s)
                    end
                end
            end
        end
    end
    if cfg.aimbot and UserInputService:IsKeyDown(cfg.aimbot_key) then
        local t = nearestPlayer() or nearestMob()
        if t then
            local c = t.Character or t
            local b = c:FindFirstChild(cfg.aimbot_bone) or c:FindFirstChild("HumanoidRootPart")
            if b then
                -- mouse snap
                local sp, on = w2s(b.Position)
                if on then
                    local ctr = Vector2.new(cam.ViewportSize.X/2, cam.ViewportSize.Y/2)
                    local d   = sp - ctr
                    if d.Magnitude < cfg.aimbot_fov then
                        local s = math.clamp(cfg.aimbot_smooth/100,0.01,1)
                        mousemoverel(d.X*s, d.Y*s)
                    end
                end
            end
        end
    end
end)

-- Aimbot skill kill aura: aimbot açıksa, key basılı olmasa bile her 1.2s skill at
-- hookSA Vector3/CFrame argümanlarını hedefe yönlendiriyor, skill hedefe gider
local aimbotSkillT = 0
RunService.Heartbeat:Connect(function(dt)
    if not cfg.aimbot then aimbotSkillT = 0; return end
    aimbotSkillT = aimbotSkillT + dt
    if aimbotSkillT < 1.2 then return end
    aimbotSkillT = 0
    local t = nearestPlayer() or nearestMob()
    if not t then return end
    task.spawn(function()
        for i = 1, 4 do
            fireSkill(i)
            task.wait(0.12)
        end
    end)
end)

-- ══════════════════════════════════════════
--  ESP
-- ══════════════════════════════════════════
local espCache = {}
local espT = 0
local function mkD(t,p) local d=Drawing.new(t); for k,v in pairs(p) do d[k]=v end; return d end

RunService.Heartbeat:Connect(function(dt)
    espT = espT + dt
    if espT < 0.05 then return end
    espT = 0
    if not cfg.esp then
        for _,t in pairs(espCache) do for _,d in pairs(t) do if d.Remove then d:Remove() end end end
        espCache={}; return
    end
    local all={}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl~=lp and pl.Character then
            local h=getHum(pl)
            table.insert(all,{model=pl.Character,name=pl.Name,isPlayer=true,
                health=h and h.Health,maxhp=h and h.MaxHealth,
                level=getStat(pl,"Level"),fruit=getPlFruit(pl)})
        end
    end
    for _, obj in ipairs(mobCache) do
        local h=obj:FindFirstChildOfClass("Humanoid")
        if h and h.Health>0 then
            table.insert(all,{model=obj,name=obj.Name,isPlayer=false,
                health=h.Health,maxhp=h.MaxHealth,level=nil,fruit=nil})
        end
    end
    local alive={}
    for _,e in ipairs(all) do alive[tostring(e.model)]=true end
    for key in pairs(espCache) do
        if not alive[key] then
            for _,d in pairs(espCache[key]) do if d.Remove then d:Remove() end end
            espCache[key]=nil
        end
    end
    local lroot=getRoot(lp)
    for _,e in ipairs(all) do
        local root=e.model:FindFirstChild("HumanoidRootPart"); if not root then continue end
        local key=tostring(e.model)
        if not espCache[key] then
            espCache[key]={
                box   =mkD("Square",{Visible=false,Filled=false,Thickness=1.5}),
                fill  =mkD("Square",{Visible=false,Filled=true, Thickness=0,Transparency=0.88}),
                name  =mkD("Text",  {Visible=false,Size=13,Color=Color3.fromRGB(255,255,255),Outline=true,Center=true,Font=2}),
                info  =mkD("Text",  {Visible=false,Size=11,Outline=true,Center=true,Font=2}),
                hpbg  =mkD("Square",{Visible=false,Filled=true,Thickness=0,Color=Color3.fromRGB(15,15,25),Transparency=0.3}),
                hpbar =mkD("Square",{Visible=false,Filled=true,Thickness=0}),
                dist  =mkD("Text",  {Visible=false,Size=10,Color=Color3.fromRGB(160,200,255),Outline=true,Center=true,Font=2}),
            }
        end
        local d=espCache[key]
        local tp,tv=w2s(root.Position+Vector3.new(0,3.2,0))
        local bp,bv=w2s(root.Position-Vector3.new(0,3,0))
        if tv and bv then
            local h=math.abs(tp.Y-bp.Y); local w=h*0.45; local x=tp.X-w/2
            local col=e.isPlayer and Color3.fromRGB(0,160,255) or Color3.fromRGB(255,140,0)
            local hpR=math.clamp((e.health or 0)/(e.maxhp or 1),0,1)
            local hpC=Color3.fromRGB(math.floor(255*(1-hpR)),math.floor(220*hpR),40)
            if cfg.esp_box then
                d.box.Position=Vector2.new(x,tp.Y); d.box.Size=Vector2.new(w,h); d.box.Color=col; d.box.Visible=true
                d.fill.Position=Vector2.new(x+1,tp.Y+1); d.fill.Size=Vector2.new(w-2,h-2); d.fill.Color=col; d.fill.Visible=true
            else d.box.Visible=false; d.fill.Visible=false end
            if cfg.esp_name then
                local ns=e.name
                if e.isPlayer and cfg.esp_level then ns="[Lv"..e.level.."] "..e.name end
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
                local dst=math.floor((lroot.Position-root.Position).Magnitude)
                d.dist.Text=dst.."m"; d.dist.Position=Vector2.new(tp.X,bp.Y+4); d.dist.Visible=true
            else d.dist.Visible=false end
        else for _,dr in pairs(d) do dr.Visible=false end end
    end
end)

-- ══════════════════════════════════════════
--  GUI — REDZ HUB STYLE
-- ══════════════════════════════════════════
local sg = Instance.new("ScreenGui")
sg.Name = "KitsuneHub"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local _ok = pcall(function() sg.Parent = game:GetService("CoreGui") end)
if not _ok or not sg.Parent then sg.Parent = lp:WaitForChild("PlayerGui") end

local TW = function(o,p,t,s,d)
    TweenService:Create(o,TweenInfo.new(t or .2,s or Enum.EasingStyle.Quad,d or Enum.EasingDirection.Out),p):Play()
end
local function corner(p,r) local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 3);c.Parent=p end
local function stroke(p,c,t) local s=Instance.new("UIStroke");s.Color=c or Color3.fromRGB(0,80,200);s.Thickness=t or 1;s.Parent=p end
local function grad(p,c0,c1,rot) local g=Instance.new("UIGradient");g.Color=ColorSequence.new(c0,c1);g.Rotation=rot or 90;g.Parent=p end
local function newLabel(parent,props)
    local l=Instance.new("TextLabel")
    for k,v in pairs(props) do l[k]=v end
    l.Parent=parent; return l
end
local function newBtn(parent,props)
    local b=Instance.new("TextButton")
    for k,v in pairs(props) do b[k]=v end
    b.Parent=parent; return b
end

-- Shadow
local shad = Instance.new("ImageLabel")
shad.BackgroundTransparency=1
shad.Size=UDim2.new(0,460,0,560)
shad.AnchorPoint=Vector2.new(.5,.5)
shad.Position=UDim2.new(.5,0,.5,0)
shad.Image="rbxassetid://6014261993"
shad.ImageColor3=Color3.fromRGB(0,60,180)
shad.ImageTransparency=0.4
shad.ScaleType=Enum.ScaleType.Slice
shad.SliceCenter=Rect.new(49,49,450,450)
shad.Parent=sg

-- Main
local W,H = 220,250
local main = Instance.new("Frame")
main.Name="DeltaMain"
main.Size=UDim2.new(0,W,0,H)
main.AnchorPoint=Vector2.new(.5,.5)
main.Position=UDim2.new(.5,0,.5,0)
main.BackgroundColor3=Color3.fromRGB(8,8,16)
main.BorderSizePixel=0
main.Active=true
main.ClipsDescendants=false
main.Parent=sg
corner(main,5)
stroke(main,Color3.fromRGB(0,80,200),1.5)

-- Sync shadow
RunService.RenderStepped:Connect(function()
    shad.Position=UDim2.new(0,main.AbsolutePosition.X+W/2,0,main.AbsolutePosition.Y+H/2)
end)

-- Drag
local dragging,dragStart,startPos=false,nil,nil
local titleBar2 = Instance.new("Frame") -- will be header

-- BG gradient
local bgf=Instance.new("Frame")
bgf.Size=UDim2.new(1,0,1,0); bgf.BackgroundColor3=Color3.fromRGB(0,15,45)
bgf.BorderSizePixel=0; bgf.ZIndex=0; bgf.Parent=main; corner(bgf,10)
grad(bgf,Color3.fromRGB(0,15,45),Color3.fromRGB(5,5,16))

-- Animated side glow bar
local sideBar=Instance.new("Frame")
sideBar.Size=UDim2.new(0,2,0,60); sideBar.Position=UDim2.new(0,-1,0,30)
sideBar.BackgroundColor3=Color3.fromRGB(0,140,255); sideBar.BorderSizePixel=0; sideBar.ZIndex=10; sideBar.Parent=main
corner(sideBar,2)
local function animSide()
    TW(sideBar,{Position=UDim2.new(0,-1,0,30),Size=UDim2.new(0,2,0,60)},0)
    TW(sideBar,{Position=UDim2.new(0,-1,0,380),Size=UDim2.new(0,2,0,25)},2,Enum.EasingStyle.Quad)
    task.delay(2,animSide)
end animSide()

-- Right glow bar
local sideBar2=Instance.new("Frame")
sideBar2.Size=UDim2.new(0,2,0,40); sideBar2.Position=UDim2.new(1,-1,0,200)
sideBar2.BackgroundColor3=Color3.fromRGB(0,80,200); sideBar2.BorderSizePixel=0; sideBar2.ZIndex=10; sideBar2.Parent=main
corner(sideBar2,2)
local function animSide2()
    TW(sideBar2,{Position=UDim2.new(1,-1,0,200),Size=UDim2.new(0,2,0,40)},0)
    TW(sideBar2,{Position=UDim2.new(1,-1,0,60),Size=UDim2.new(0,2,0,20)},1.6,Enum.EasingStyle.Quad)
    task.delay(1.7,animSide2)
end animSide2()

-- ── HEADER ─────────────────────────────────
local header=Instance.new("Frame")
header.Size=UDim2.new(1,0,0,54); header.BackgroundColor3=Color3.fromRGB(0,8,24)
header.BorderSizePixel=0; header.ZIndex=5; header.Parent=main; corner(header,10)
grad(header,Color3.fromRGB(0,12,36),Color3.fromRGB(0,6,18))
stroke(header,Color3.fromRGB(0,80,200),1)

-- Header glow bottom line
local hline=Instance.new("Frame")
hline.Size=UDim2.new(1,0,0,1); hline.Position=UDim2.new(0,0,1,-1)
hline.BackgroundColor3=Color3.fromRGB(0,100,255); hline.BorderSizePixel=0; hline.Parent=header
grad(hline,Color3.fromRGB(0,0,20),Color3.fromRGB(0,180,255),0)

-- Logo box
local logoBox=Instance.new("Frame")
logoBox.Size=UDim2.new(0,34,0,34); logoBox.Position=UDim2.new(0,12,0.5,-17)
logoBox.BackgroundColor3=Color3.fromRGB(0,100,255); logoBox.BorderSizePixel=0; logoBox.ZIndex=6; logoBox.Parent=header
corner(logoBox,8); grad(logoBox,Color3.fromRGB(0,140,255),Color3.fromRGB(0,60,200))

newLabel(logoBox,{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,
    Text="Δ",TextColor3=Color3.fromRGB(255,255,255),TextSize=18,Font=Enum.Font.GothamBold,ZIndex=7})

-- Logo pulse
local function pulseLogo()
    TW(logoBox,{BackgroundColor3=Color3.fromRGB(0,180,255)},0.8)
    task.delay(0.8,function() TW(logoBox,{BackgroundColor3=Color3.fromRGB(0,100,255)},0.8); task.delay(0.8,pulseLogo) end)
end pulseLogo()

-- Title
newLabel(header,{Size=UDim2.new(0,180,0,22),Position=UDim2.new(0,54,0,8),
    BackgroundTransparency=1,Text="Delta Farm",TextColor3=Color3.fromRGB(255,255,255),
    TextSize=17,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=6})
newLabel(header,{Size=UDim2.new(0,200,0,13),Position=UDim2.new(0,54,0,32),
    BackgroundTransparency=1,Text="Blox Fruits  ·  v4.0",TextColor3=Color3.fromRGB(80,120,200),
    TextSize=10,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=6})

-- Close btn
local xBtn=newBtn(header,{Size=UDim2.new(0,26,0,26),Position=UDim2.new(1,-38,0.5,-13),
    BackgroundColor3=Color3.fromRGB(140,20,20),Text="✕",TextColor3=Color3.fromRGB(255,255,255),
    TextSize=12,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=7})
corner(xBtn,5)
xBtn.MouseEnter:Connect(function() TW(xBtn,{BackgroundColor3=Color3.fromRGB(220,40,40)},0.1) end)
xBtn.MouseLeave:Connect(function() TW(xBtn,{BackgroundColor3=Color3.fromRGB(140,20,20)},0.1) end)
xBtn.MouseButton1Click:Connect(function()
    TW(main,{Size=UDim2.new(0,0,0,0)},0.3,Enum.EasingStyle.Back,Enum.EasingDirection.In)
    TW(shad,{ImageTransparency=1},0.3)
    task.delay(0.3,function() main.Visible=false end)
end)

-- Drag via header — basılı tut, sürükle
local dragging2, dragStart2, startPos2 = false, nil, nil
header.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging2  = true
        dragStart2 = inp.Position
        startPos2  = main.Position
    end
end)
header.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging2 = false
    end
end)
UserInputService.InputChanged:Connect(function(inp)
    if dragging2 and inp.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = inp.Position - dragStart2
        main.Position = UDim2.new(
            0, startPos2.X.Offset + delta.X,
            0, startPos2.Y.Offset + delta.Y
        )
    end
end)

-- ── TAB BAR ────────────────────────────────
local tabBar=Instance.new("Frame")
tabBar.Size=UDim2.new(1,0,0,36); tabBar.Position=UDim2.new(0,0,0,54)
tabBar.BackgroundColor3=Color3.fromRGB(0,6,18); tabBar.BorderSizePixel=0; tabBar.ZIndex=5; tabBar.Parent=main
local tll=Instance.new("UIListLayout"); tll.FillDirection=Enum.FillDirection.Horizontal; tll.Parent=tabBar

local tabInd=Instance.new("Frame")
tabInd.Size=UDim2.new(0,78,0,2); tabInd.Position=UDim2.new(0,0,1,-2)
tabInd.BackgroundColor3=Color3.fromRGB(0,140,255); tabInd.BorderSizePixel=0; tabInd.ZIndex=6; tabInd.Parent=tabBar
corner(tabInd,2); grad(tabInd,Color3.fromRGB(0,140,255),Color3.fromRGB(0,220,255),0)

-- Tab divider
local tdiv=Instance.new("Frame")
tdiv.Size=UDim2.new(1,0,0,1); tdiv.Position=UDim2.new(0,0,0,90)
tdiv.BackgroundColor3=Color3.fromRGB(0,50,130); tdiv.BorderSizePixel=0; tdiv.ZIndex=4; tdiv.Parent=main

-- Content area
local content=Instance.new("Frame")
content.Size=UDim2.new(1,-16,1,-96); content.Position=UDim2.new(0,8,0,94)
content.BackgroundTransparency=1; content.ZIndex=5; content.Parent=main

local tabFrames,tabButtons={},{}
local tabDefs={
    {name="FARM",   icon="⚔"},
    {name="AIMBOT", icon="🎯"},
    {name="ESP",    icon="👁"},
    {name="FRUIT",  icon="🍎"},
    {name="MISC",   icon="⚙"},
}
local activeTab=nil

local function switchTab(name)
    for n,f in pairs(tabFrames) do f.Visible=(n==name) end
    for n,b in pairs(tabButtons) do
        if n==name then
            TW(b,{TextColor3=Color3.fromRGB(0,200,255)},0.15)
            TW(tabInd,{
                Position=UDim2.new(0,b.AbsolutePosition.X-tabBar.AbsolutePosition.X,1,-2),
                Size=UDim2.new(0,b.AbsoluteSize.X,0,2)
            },0.2)
        else TW(b,{TextColor3=Color3.fromRGB(70,100,160)},0.15) end
    end
    activeTab=name
end

local tabW=math.floor(W/#tabDefs)
for _,td in ipairs(tabDefs) do
    local f=Instance.new("ScrollingFrame")
    f.Size=UDim2.new(1,0,1,0); f.BackgroundTransparency=1
    f.ScrollBarThickness=2; f.ScrollBarImageColor3=Color3.fromRGB(0,80,180)
    f.CanvasSize=UDim2.new(0,0,0,500); f.Visible=false; f.ZIndex=5; f.Parent=content
    tabFrames[td.name]=f

    local btn=newBtn(tabBar,{Size=UDim2.new(0,tabW,1,0),BackgroundTransparency=1,
        Text=td.icon.." "..td.name,TextColor3=Color3.fromRGB(70,100,160),
        TextSize=10,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=6})
    tabButtons[td.name]=btn
    btn.MouseButton1Click:Connect(function() switchTab(td.name) end)
    btn.MouseEnter:Connect(function() if activeTab~=td.name then TW(btn,{TextColor3=Color3.fromRGB(160,200,255)},0.1) end end)
    btn.MouseLeave:Connect(function() if activeTab~=td.name then TW(btn,{TextColor3=Color3.fromRGB(70,100,160)},0.1) end end)
end

-- ── WIDGET BUILDERS ────────────────────────
local COL={
    panel   =Color3.fromRGB(10,12,24),
    panelH  =Color3.fromRGB(14,18,36),
    border  =Color3.fromRGB(0,50,130),
    on      =Color3.fromRGB(0,200,100),
    off     =Color3.fromRGB(35,38,60),
    accent  =Color3.fromRGB(0,140,255),
    accent2 =Color3.fromRGB(0,220,255),
    text    =Color3.fromRGB(220,230,255),
    sub     =Color3.fromRGB(80,110,170),
    white   =Color3.fromRGB(255,255,255),
}

local function mkSection(parent,label,y)
    local lbl=Instance.new("TextLabel")
    lbl.Size=UDim2.new(1,0,0,16); lbl.Position=UDim2.new(0,0,0,y)
    lbl.BackgroundTransparency=1; lbl.Text="  "..string.upper(label)
    lbl.TextColor3=COL.accent; lbl.TextSize=10; lbl.Font=Enum.Font.GothamBold
    lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.ZIndex=6; lbl.Parent=parent
end

local function mkToggle(parent,label,desc,cfgKey,y)
    local row=Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,52); row.Position=UDim2.new(0,0,0,y)
    row.BackgroundColor3=COL.panel; row.BorderSizePixel=0; row.ZIndex=6; row.Parent=parent
    corner(row,8); stroke(row,COL.border,1)

    newLabel(row,{Size=UDim2.new(1,-70,0,22),Position=UDim2.new(0,12,0,7),
        BackgroundTransparency=1,Text=label,TextColor3=COL.text,
        TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})
    if desc then newLabel(row,{Size=UDim2.new(1,-70,0,16),Position=UDim2.new(0,12,0,30),
        BackgroundTransparency=1,Text=desc,TextColor3=COL.sub,
        TextSize=11,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7}) end

    local pill=Instance.new("Frame")
    pill.Size=UDim2.new(0,46,0,24); pill.Position=UDim2.new(1,-56,0.5,-12)
    pill.BackgroundColor3=cfg[cfgKey] and COL.on or COL.off
    pill.BorderSizePixel=0; pill.ZIndex=7; pill.Parent=row; corner(pill,12)

    local pst=Instance.new("UIStroke"); pst.Color=cfg[cfgKey] and COL.on or COL.off
    pst.Thickness=cfg[cfgKey] and 1.5 or 0; pst.Parent=pill

    local knob=Instance.new("Frame")
    knob.Size=UDim2.new(0,18,0,18)
    knob.Position=cfg[cfgKey] and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9)
    knob.BackgroundColor3=COL.white; knob.BorderSizePixel=0; knob.ZIndex=8; knob.Parent=pill; corner(knob,9)

    local cz=newBtn(row,{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Text="",ZIndex=9})
    cz.MouseButton1Click:Connect(function()
        cfg[cfgKey]=not cfg[cfgKey]
        if cfg[cfgKey] then
            TW(pill,{BackgroundColor3=COL.on},0.18); TW(pst,{Color=COL.on,Thickness=1.5},0.18)
            TW(knob,{Position=UDim2.new(1,-21,0.5,-9)},0.18,Enum.EasingStyle.Back)
        else
            TW(pill,{BackgroundColor3=COL.off},0.18); TW(pst,{Color=COL.off,Thickness=0},0.18)
            TW(knob,{Position=UDim2.new(0,3,0.5,-9)},0.18,Enum.EasingStyle.Back)
        end
    end)
    row.MouseEnter:Connect(function() TW(row,{BackgroundColor3=COL.panelH},0.1) end)
    row.MouseLeave:Connect(function() TW(row,{BackgroundColor3=COL.panel},0.1) end)
end

local function mkSlider(parent,label,cfgKey,minV,maxV,y)
    local row=Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,60); row.Position=UDim2.new(0,0,0,y)
    row.BackgroundColor3=COL.panel; row.BorderSizePixel=0; row.ZIndex=6; row.Parent=parent
    corner(row,8); stroke(row,COL.border,1)

    newLabel(row,{Size=UDim2.new(0.6,0,0,20),Position=UDim2.new(0,12,0,8),
        BackgroundTransparency=1,Text=label,TextColor3=COL.text,
        TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})

    local valL=newLabel(row,{Size=UDim2.new(0.4,0,0,20),Position=UDim2.new(0.6,0,0,8),
        BackgroundTransparency=1,Text=tostring(cfg[cfgKey]),TextColor3=COL.accent2,
        TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=7})

    local track=Instance.new("Frame")
    track.Size=UDim2.new(1,-24,0,6); track.Position=UDim2.new(0,12,0,40)
    track.BackgroundColor3=Color3.fromRGB(0,15,45); track.BorderSizePixel=0; track.ZIndex=7; track.Parent=row
    corner(track,3); stroke(track,COL.border,1)

    local fill=Instance.new("Frame")
    fill.Size=UDim2.new((cfg[cfgKey]-minV)/(maxV-minV),0,1,0)
    fill.BackgroundColor3=COL.accent; fill.BorderSizePixel=0; fill.ZIndex=8; fill.Parent=track
    corner(fill,3); grad(fill,COL.accent,COL.accent2,0)

    local kn=Instance.new("Frame")
    kn.Size=UDim2.new(0,12,0,12); kn.AnchorPoint=Vector2.new(.5,.5)
    kn.Position=UDim2.new((cfg[cfgKey]-minV)/(maxV-minV),0,.5,0)
    kn.BackgroundColor3=COL.white; kn.BorderSizePixel=0; kn.ZIndex=9; kn.Parent=track; corner(kn,6)

    local drag=false
    local sb=newBtn(track,{Size=UDim2.new(1,0,3,0),Position=UDim2.new(0,0,-1,0),
        BackgroundTransparency=1,Text="",ZIndex=10})
    sb.MouseButton1Down:Connect(function() drag=true end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end
    end)
    RunService.RenderStepped:Connect(function()
        if not drag then return end
        local m=UserInputService:GetMouseLocation()
        local abs=track.AbsolutePosition; local sz=track.AbsoluteSize
        local t=math.clamp((m.X-abs.X)/sz.X,0,1)
        cfg[cfgKey]=math.floor(minV+t*(maxV-minV))
        fill.Size=UDim2.new(t,0,1,0); kn.Position=UDim2.new(t,0,.5,0)
        valL.Text=tostring(cfg[cfgKey])
    end)
    row.MouseEnter:Connect(function() TW(row,{BackgroundColor3=COL.panelH},0.1) end)
    row.MouseLeave:Connect(function() TW(row,{BackgroundColor3=COL.panel},0.1) end)
end

local function mkCycle(parent,label,cfgKey,opts,y)
    local row=Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,52); row.Position=UDim2.new(0,0,0,y)
    row.BackgroundColor3=COL.panel; row.BorderSizePixel=0; row.ZIndex=6; row.Parent=parent
    corner(row,8); stroke(row,COL.border,1)

    newLabel(row,{Size=UDim2.new(.5,0,1,0),Position=UDim2.new(0,12,0,0),
        BackgroundTransparency=1,Text=label,TextColor3=COL.text,
        TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})

    local btn=newBtn(row,{Size=UDim2.new(0,120,0,28),Position=UDim2.new(1,-132,.5,-14),
        BackgroundColor3=Color3.fromRGB(0,25,70),Text=tostring(cfg[cfgKey]),
        TextColor3=COL.accent2,TextSize=12,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=7})
    corner(btn,6); stroke(btn,COL.border,1)

    local idx=1
    for i,v in ipairs(opts) do if v==cfg[cfgKey] then idx=i end end
    btn.MouseButton1Click:Connect(function()
        idx=idx%#opts+1; cfg[cfgKey]=opts[idx]; btn.Text=tostring(opts[idx])
        TW(btn,{BackgroundColor3=Color3.fromRGB(0,60,150)},0.08)
        task.delay(0.08,function() TW(btn,{BackgroundColor3=Color3.fromRGB(0,25,70)},0.12) end)
    end)
    btn.MouseEnter:Connect(function() TW(btn,{BackgroundColor3=Color3.fromRGB(0,45,120)},0.1) end)
    btn.MouseLeave:Connect(function() TW(btn,{BackgroundColor3=Color3.fromRGB(0,25,70)},0.1) end)
    row.MouseEnter:Connect(function() TW(row,{BackgroundColor3=COL.panelH},0.1) end)
    row.MouseLeave:Connect(function() TW(row,{BackgroundColor3=COL.panel},0.1) end)
end

local function mkButton(parent,label,desc,callback,y)
    local row=Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,52); row.Position=UDim2.new(0,0,0,y)
    row.BackgroundColor3=COL.panel; row.BorderSizePixel=0; row.ZIndex=6; row.Parent=parent
    corner(row,8); stroke(row,COL.border,1)

    newLabel(row,{Size=UDim2.new(1,-110,0,22),Position=UDim2.new(0,12,0,7),
        BackgroundTransparency=1,Text=label,TextColor3=COL.text,
        TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})
    if desc then newLabel(row,{Size=UDim2.new(1,-110,0,16),Position=UDim2.new(0,12,0,30),
        BackgroundTransparency=1,Text=desc,TextColor3=COL.sub,
        TextSize=11,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7}) end

    local btn=newBtn(row,{Size=UDim2.new(0,90,0,28),Position=UDim2.new(1,-102,.5,-14),
        BackgroundColor3=COL.accent,Text="Kullan",
        TextColor3=COL.white,TextSize=12,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=7})
    corner(btn,6); grad(btn,COL.accent,COL.accent2,0)
    btn.MouseButton1Click:Connect(function()
        TW(btn,{BackgroundColor3=Color3.fromRGB(0,80,160)},0.1)
        task.delay(0.1,function() TW(btn,{BackgroundColor3=COL.accent},0.15) end)
        callback()
    end)
    btn.MouseEnter:Connect(function() TW(btn,{BackgroundColor3=Color3.fromRGB(0,180,255)},0.1) end)
    btn.MouseLeave:Connect(function() TW(btn,{BackgroundColor3=COL.accent},0.1) end)
    row.MouseEnter:Connect(function() TW(row,{BackgroundColor3=COL.panelH},0.1) end)
    row.MouseLeave:Connect(function() TW(row,{BackgroundColor3=COL.panel},0.1) end)
end

-- ════════════ FARM TAB ════════════
local ft=tabFrames["FARM"]
mkSection(ft,"⚔  Farm Ayarları",2)
mkToggle(ft,"Auto Farm",     "Adana göre NPC'leri kes",    "autofarm",    20)
mkToggle(ft,"Auto Teleport", "Moba ışınla",                "auto_tp",     76)
mkToggle(ft,"Farm M1",       "M1 ile vur",                 "farm_m1",    132)
mkToggle(ft,"Farm Skills",   "Skill at (Z X C V)",         "farm_skills",188)
mkSection(ft,"🦴  Bone",     248)
mkToggle(ft,"Auto Bone",     "Bone düşüren adada NPC kes", "auto_bone",  266)
mkSection(ft,"⚙  Ayarlar",  322)
mkSlider(ft,"Kill Range",    "kill_range",5,60,            340)
mkSlider(ft,"Skill CD (sn)","skill_cd",  1,10,            404)

-- ════════════ AIMBOT TAB ════════════
local at=tabFrames["AIMBOT"]
mkSection(at,"🎯  Hedef",2)
mkToggle(at,"Aimbot",        "Q basılıyken aktif",         "aimbot",      20)
mkToggle(at,"Aim Assist",    "Oyuncuya sürekli kilit",     "aim_assist",  76)
mkToggle(at,"Silent Aim",    "Saldırı hedefe değsin",      "silent_aim", 132)
mkSection(at,"⚙  Ayarlar",  192)
mkSlider(at,"FOV",           "aimbot_fov",  20,500,        210)
mkSlider(at,"Smooth",        "aimbot_smooth",1,100,        274)
mkCycle(at, "Bone",          "aimbot_bone",{"Head","HumanoidRootPart","Torso","UpperTorso"},338)

-- ════════════ ESP TAB ════════════
local et=tabFrames["ESP"]
mkSection(et,"👁  ESP",2)
mkToggle(et,"ESP",           "Hepsini aç/kapat",           "esp",          20)
mkToggle(et,"Kutu",          "Dikdörtgen",                 "esp_box",      76)
mkToggle(et,"İsim",          "Oyuncu adı",                 "esp_name",    132)
mkToggle(et,"Level",         "Oyuncu seviyesi",            "esp_level",   188)
mkToggle(et,"Fruit",         "Devil fruit",                "esp_fruit",   244)
mkToggle(et,"Can Barı",      "HP çubuğu",                  "esp_health",  300)
mkToggle(et,"Mesafe",        "Metre",                      "esp_distance",356)

-- ════════════ FRUIT TAB ════════════
local frt=tabFrames["FRUIT"]
mkSection(frt,"🍎  Meyve Toplayıcı",2)
mkToggle(frt,"Meyve TP",     "Yerdeki meyvelere ışınlan",  "fruit_tp",    20)
mkToggle(frt,"Otomatik Ye",  "Meyvenin üstüne git ve ye",  "fruit_eat",   76)
mkSlider(frt,"Meyve Range",  "fruit_range",50,2000,         132)
mkSection(frt,"🗺  Ada TP",  196)

-- Ada TP butonları
local adaNames={
    {"Starter",    Vector3.new(977,  124,1430)},
    {"Jungle",     Vector3.new(-1748,8,  -423)},
    {"Desert",     Vector3.new(5016, 8,-3827)},
    {"Snow",       Vector3.new(-376, 8, 6300)},
    {"Skylands",   Vector3.new(4230, 8,-3010)},
    {"Colosseum",  Vector3.new(2130, 32,-5600)},
    {"K.of Rose",  Vector3.new(2093, 73,-16600)},
    {"Dressrosa",  Vector3.new(5000, 8,-25000)},
    {"Hydra Isl.", Vector3.new(-16000,8,-4200)},
    {"Haunted",    Vector3.new(-22000,8,-4500)},
}
for i,ada in ipairs(adaNames) do
    mkButton(frt, ada[1], "Ada'ya ışınlan", function()
        local lroot=getRoot(lp)
        if lroot then lroot.CFrame=CFrame.new(ada[2]+Vector3.new(0,5,0)) end
    end, 196 + (i-1)*60)
end
frt.CanvasSize=UDim2.new(0,0,0,196+#adaNames*60+10)

-- ════════════ MISC TAB ════════════
local mt=tabFrames["MISC"]
mkSection(mt,"📊  Durum",2)

local statCard=Instance.new("Frame")
statCard.Size=UDim2.new(1,0,0,88); statCard.Position=UDim2.new(0,0,0,20)
statCard.BackgroundColor3=COL.panel; statCard.BorderSizePixel=0; statCard.ZIndex=6; statCard.Parent=mt
corner(statCard,8); stroke(statCard,COL.border,1)

local statDot=Instance.new("Frame")
statDot.Size=UDim2.new(0,8,0,8); statDot.Position=UDim2.new(0,12,0,10)
statDot.BackgroundColor3=COL.on; statDot.BorderSizePixel=0; statDot.ZIndex=7; statDot.Parent=statCard; corner(statDot,4)
newLabel(statCard,{Size=UDim2.new(1,-30,0,18),Position=UDim2.new(0,26,0,4),
    BackgroundTransparency=1,Text="Script Aktif",TextColor3=COL.on,
    TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})
local statInfo=newLabel(statCard,{Size=UDim2.new(1,-20,0,56),Position=UDim2.new(0,10,0,30),
    BackgroundTransparency=1,Text="",TextColor3=COL.sub,TextSize=11,Font=Enum.Font.Gotham,
    TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})

-- Level + Island göstergesi
local islCard=Instance.new("Frame")
islCard.Size=UDim2.new(1,0,0,52); islCard.Position=UDim2.new(0,0,0,116)
islCard.BackgroundColor3=COL.panel; islCard.BorderSizePixel=0; islCard.ZIndex=6; islCard.Parent=mt
corner(islCard,8); stroke(islCard,COL.border,1)
local islLbl=newLabel(islCard,{Size=UDim2.new(1,-20,1,0),Position=UDim2.new(0,10,0,0),
    BackgroundTransparency=1,Text="Ada: ?  |  Level: ?",TextColor3=COL.text,
    TextSize=12,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})

mkSection(mt,"⌨  Kısayollar",174)
local keyCard=Instance.new("Frame")
keyCard.Size=UDim2.new(1,0,0,70); keyCard.Position=UDim2.new(0,0,0,192)
keyCard.BackgroundColor3=COL.panel; keyCard.BorderSizePixel=0; keyCard.ZIndex=6; keyCard.Parent=mt
corner(keyCard,8); stroke(keyCard,COL.border,1)
newLabel(keyCard,{Size=UDim2.new(1,-20,1,-16),Position=UDim2.new(0,10,0,8),
    BackgroundTransparency=1,
    Text="INSERT  →  Menü aç/kapat\nQ (basılı tut)  →  Aimbot\nFarm açıksa otomatik başlar",
    TextColor3=COL.sub,TextSize=11,Font=Enum.Font.Gotham,TextWrapped=true,
    TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})

-- Live status update
RunService.Heartbeat:Connect(function()
    local lvl=getPlayerLevel()
    local isl=getBestIsland(lvl)
    statDot.BackgroundColor3=cfg.autofarm and COL.on or Color3.fromRGB(200,50,50)
    statInfo.Text=
        "Farm: "..(cfg.autofarm and "✓ ON" or "✗ OFF")..
        "   Bone: "..(cfg.auto_bone and "✓" or "✗").."\n"..
        "ESP: "..(cfg.esp and "✓ ON" or "✗ OFF")..
        "   Aimbot: "..(cfg.aimbot and "✓" or "✗")..
        "   Assist: "..(cfg.aim_assist and "✓" or "✗")
    islLbl.Text="Ada: "..isl[4].."  |  Level: "..lvl
end)

-- ════════════ OPEN ANIMATION ════════════
-- Ekranın tam ortasında aç
local vp   = cam.ViewportSize
local OX   = math.floor(vp.X/2 - W/2)
local OY   = math.floor(vp.Y/2 - H/2)
local OSIZE = UDim2.new(0,W,0,H)
local OPOS  = UDim2.new(0,OX,0,OY)

-- Viewport değişirse güncelle
cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
    local vp2 = cam.ViewportSize
    OPOS = UDim2.new(0, math.floor(vp2.X/2-W/2), 0, math.floor(vp2.Y/2-H/2))
end)

main.Size     = UDim2.new(0,0,0,0)
main.Position = UDim2.new(0, math.floor(vp.X/2), 0, math.floor(vp.Y/2))
shad.ImageTransparency = 1

task.defer(function()
    TW(main, {Size=OSIZE, Position=OPOS}, 0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    TW(shad, {ImageTransparency=0.4}, 0.4)
    task.wait(0.15)
    switchTab("FARM")
end)

-- INSERT: aç / kapat
UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == cfg.menu_key then
        if main.Visible then
            TW(main, {Size=UDim2.new(0,0,0,0),
                Position=UDim2.new(0, math.floor(cam.ViewportSize.X/2), 0, math.floor(cam.ViewportSize.Y/2))},
                0.28, Enum.EasingStyle.Back, Enum.EasingDirection.In)
            TW(shad, {ImageTransparency=1}, 0.28)
            task.delay(0.3, function() main.Visible = false end)
        else
            local vp3 = cam.ViewportSize
            local px  = math.floor(vp3.X/2 - W/2)
            local py  = math.floor(vp3.Y/2 - H/2)
            main.Size     = UDim2.new(0,0,0,0)
            main.Position = UDim2.new(0, math.floor(vp3.X/2), 0, math.floor(vp3.Y/2))
            main.Visible  = true
            shad.ImageTransparency = 1
            TW(main, {Size=OSIZE, Position=UDim2.new(0,px,0,py)}, 0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            TW(shad, {ImageTransparency=0.4}, 0.32)
        end
    end
end)

print("[DeltaFarm v4.0] Yüklendi — INSERT = menü")
