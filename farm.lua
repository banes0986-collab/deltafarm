local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera

local cfg = {
    autofarm = true,
    farm_m1 = true,
    farm_skills = true,
    farm_bones = true,
    target_range = 40,
    auto_tp = true,
    tp_offset = Vector3.new(0, 3, 0),
    pvp_farm = false,
    aimbot = false,
    aim_assist = false,
    aimbot_fov = 120,
    aimbot_smooth = 0.18,
    aimbot_bone = "Head",
    aimbot_key = Enum.KeyCode.Q,
    esp = true,
    esp_box = true,
    esp_name = true,
    esp_health = true,
    esp_distance = true,
    menu_key = Enum.KeyCode.Insert,
}

-- UTIL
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

local function isAlive(entity)
    local h = getHum(entity)
    return h and h.Health > 0
end

local function isMob(model)
    if not model:IsA("Model") then return false end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl.Character == model then return false end
    end
    return model:FindFirstChild("HumanoidRootPart") ~= nil
end

local function getNearestMob()
    local lroot = getRoot(lp)
    if not lroot then return nil end
    local best, bestDist = nil, cfg.target_range
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isMob(obj) then
            local root = obj:FindFirstChild("HumanoidRootPart")
            if root then
                local d = (lroot.Position - root.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = obj
                end
            end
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
                if d < bestDist then
                    bestDist = d
                    best = pl
                end
            end
        end
    end
    return best
end

-- FARM
local function tpToTarget(model)
    local root = model:FindFirstChild("HumanoidRootPart")
    local lroot = getRoot(lp)
    if root and lroot then
        lroot.CFrame = CFrame.new(root.Position + cfg.tp_offset)
    end
end

local function fireM1()
    local char = lp.Character
    if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return end
    local re = tool:FindFirstChildOfClass("RemoteEvent")
    if re then
        re:FireServer("M1")
    else
        local activate = tool:FindFirstChild("Activate")
        if activate then activate:FireServer() end
    end
end

local function fireSkill(slot)
    local keys = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V}
    if keys[slot] then
        game:GetService("VirtualInputManager"):SendKeyEvent(true, keys[slot], false, game)
        task.wait(0.05)
        game:GetService("VirtualInputManager"):SendKeyEvent(false, keys[slot], false, game)
    end
end

local function collectBones()
    local lroot = getRoot(lp)
    if not lroot then return end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name:lower():find("bone") then
            local pos
            if obj:IsA("BasePart") then pos = obj.Position
            elseif obj:IsA("Model") and obj.PrimaryPart then pos = obj.PrimaryPart.Position end
            if pos then
                lroot.CFrame = CFrame.new(pos)
                task.wait(0.1)
            end
        end
    end
end

local skillTimer = 0
RunService.Heartbeat:Connect(function(dt)
    if not cfg.autofarm then return end
    local char = lp.Character
    if not char then return end
    local hum = getHum(lp)
    if not hum or hum.Health <= 0 then return end
    local mob = getNearestMob()
    if mob then
        if cfg.auto_tp then tpToTarget(mob) end
        if cfg.farm_m1 then fireM1() end
        skillTimer = skillTimer + dt
        if cfg.farm_skills and skillTimer > 2 then
            skillTimer = 0
            for i = 1, 4 do
                fireSkill(i)
                task.wait(0.3)
            end
        end
    else
        if cfg.farm_bones then collectBones() end
    end
end)

-- AIMBOT
RunService.RenderStepped:Connect(function()
    if not cfg.aimbot and not cfg.aim_assist then return end
    if cfg.aimbot and not UserInputService:IsKeyDown(cfg.aimbot_key) then return end
    local target = getNearestPlayer() or getNearestMob()
    if not target then return end
    local char = target.Character or target
    local bone = char:FindFirstChild(cfg.aimbot_bone) or char:FindFirstChild("HumanoidRootPart")
    if not bone then return end
    local screenPos, onScreen = w2s(bone.Position)
    if not onScreen then return end
    local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local delta = screenPos - center
    if delta.Magnitude > cfg.aimbot_fov then return end
    local smooth = cfg.aim_assist and 0.08 or cfg.aimbot_smooth
    mousemoverel(delta.X * smooth, delta.Y * smooth)
    if cfg.aimbot and cfg.farm_skills then
        for i = 1, 4 do fireSkill(i) task.wait(0.1) end
    end
end)

-- ESP
local espDrawings = {}

local function makeDrawing(type, props)
    local d = Drawing.new(type)
    for k, v in pairs(props) do d[k] = v end
    return d
end

RunService.RenderStepped:Connect(function()
    if not cfg.esp then
        for _, t in pairs(espDrawings) do
            for _, d in pairs(t) do if d.Remove then d:Remove() end end
        end
        espDrawings = {}
        return
    end

    local all = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= lp and pl.Character then
            local hum = getHum(pl)
            table.insert(all, {model=pl.Character, name=pl.Name, isPlayer=true, health=hum and hum.Health, maxhealth=hum and hum.MaxHealth})
        end
    end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isMob(obj) then
            local hum = obj:FindFirstChildOfClass("Humanoid")
            table.insert(all, {model=obj, name=obj.Name, isPlayer=false, health=hum and hum.Health, maxhealth=hum and hum.MaxHealth})
        end
    end

    local keys = {}
    for _, e in ipairs(all) do keys[tostring(e.model)] = true end
    for key, _ in pairs(espDrawings) do
        if not keys[key] then
            for _, d in pairs(espDrawings[key]) do if d.Remove then d:Remove() end end
            espDrawings[key] = nil
        end
    end

    local lroot = getRoot(lp)
    for _, e in ipairs(all) do
        local root = e.model:FindFirstChild("HumanoidRootPart")
        if not root then continue end
        local key = tostring(e.model)
        if not espDrawings[key] then
            espDrawings[key] = {
                box    = makeDrawing("Square", {Visible=false, Color=Color3.fromRGB(255,50,50), Thickness=1, Filled=false}),
                name   = makeDrawing("Text",   {Visible=false, Color=Color3.fromRGB(255,255,255), Size=13, Center=true, Outline=true}),
                health = makeDrawing("Text",   {Visible=false, Color=Color3.fromRGB(50,255,50),   Size=12, Center=true, Outline=true}),
                dist   = makeDrawing("Text",   {Visible=false, Color=Color3.fromRGB(200,200,255), Size=12, Center=true, Outline=true}),
            }
        end
        local d = espDrawings[key]
        local topPos, topVis = w2s(root.Position + Vector3.new(0,3,0))
        local botPos, botVis = w2s(root.Position - Vector3.new(0,3,0))
        if topVis and botVis then
            local h = math.abs(topPos.Y - botPos.Y)
            local w = h * 0.5
            if cfg.esp_box then
                d.box.Size     = Vector2.new(w, h)
                d.box.Position = Vector2.new(topPos.X - w/2, topPos.Y)
                d.box.Color    = e.isPlayer and Color3.fromRGB(255,50,50) or Color3.fromRGB(255,165,0)
                d.box.Visible  = true
            else d.box.Visible = false end
            if cfg.esp_name then
                d.name.Text     = e.name
                d.name.Position = Vector2.new(topPos.X, topPos.Y - 15)
                d.name.Visible  = true
            else d.name.Visible = false end
            if cfg.esp_health and e.health then
                d.health.Text     = string.format("HP: %d/%d", math.floor(e.health), math.floor(e.maxhealth or 100))
                d.health.Position = Vector2.new(topPos.X, botPos.Y + 2)
                d.health.Visible  = true
            else d.health.Visible = false end
            if cfg.esp_distance and lroot then
                local dst = math.floor((lroot.Position - root.Position).Magnitude)
                d.dist.Text     = dst.."m"
                d.dist.Position = Vector2.new(topPos.X, botPos.Y + 15)
                d.dist.Visible  = true
            else d.dist.Visible = false end
        else
            for _, dr in pairs(d) do dr.Visible = false end
        end
    end
end)

-- GUI
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DeltaFarm"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local ok = pcall(function() screenGui.Parent = game:GetService("CoreGui") end)
if not ok or not screenGui.Parent then
    screenGui.Parent = lp:WaitForChild("PlayerGui")
end

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 340, 0, 440)
mainFrame.Position = UDim2.new(0.5, -170, 0.5, -220)
mainFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Visible = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 8)

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 36)
titleBar.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
titleBar.BorderSizePixel = 0
titleBar.Parent = mainFrame
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 8)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -10, 1, 0)
titleLabel.Position = UDim2.new(0, 10, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Delta AutoFarm | Blox Fruits"
titleLabel.TextColor3 = Color3.fromRGB(255, 200, 50)
titleLabel.TextSize = 14
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, 0, 0, 30)
tabBar.Position = UDim2.new(0, 0, 0, 36)
tabBar.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
tabBar.BorderSizePixel = 0
tabBar.Parent = mainFrame
local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Parent = tabBar

local contentArea = Instance.new("Frame")
contentArea.Size = UDim2.new(1, 0, 1, -66)
contentArea.Position = UDim2.new(0, 0, 0, 66)
contentArea.BackgroundTransparency = 1
contentArea.Parent = mainFrame

local tabFrames = {}
local tabButtons = {}
local tabNames = {"FARM", "AIMBOT", "ESP", "MISC"}

local function makeToggle(parent, label, cfgKey, yPos)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -20, 0, 28)
    row.Position = UDim2.new(0, 10, 0, yPos)
    row.BackgroundTransparency = 1
    row.Parent = parent
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.7, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.TextSize = 13
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 46, 0, 22)
    btn.Position = UDim2.new(1, -46, 0.5, -11)
    btn.BackgroundColor3 = cfg[cfgKey] and Color3.fromRGB(50,200,100) or Color3.fromRGB(80,80,90)
    btn.Text = cfg[cfgKey] and "ON" or "OFF"
    btn.TextColor3 = Color3.fromRGB(255,255,255)
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    btn.MouseButton1Click:Connect(function()
        cfg[cfgKey] = not cfg[cfgKey]
        btn.BackgroundColor3 = cfg[cfgKey] and Color3.fromRGB(50,200,100) or Color3.fromRGB(80,80,90)
        btn.Text = cfg[cfgKey] and "ON" or "OFF"
    end)
end

local function switchTab(name)
    for _, f in pairs(tabFrames) do f.Visible = false end
    for n, b in pairs(tabButtons) do
        b.BackgroundColor3 = Color3.fromRGB(22,22,30)
        b.TextColor3 = Color3.fromRGB(180,180,180)
    end
    tabFrames[name].Visible = true
    tabButtons[name].BackgroundColor3 = Color3.fromRGB(40,40,55)
    tabButtons[name].TextColor3 = Color3.fromRGB(255,200,50)
end

for _, name in ipairs(tabNames) do
    local f = Instance.new("ScrollingFrame")
    f.Size = UDim2.new(1,0,1,0)
    f.BackgroundTransparency = 1
    f.ScrollBarThickness = 3
    f.CanvasSize = UDim2.new(0,0,0,320)
    f.Visible = false
    f.Parent = contentArea
    tabFrames[name] = f

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0,85,1,0)
    btn.BackgroundColor3 = Color3.fromRGB(22,22,30)
    btn.BorderSizePixel = 0
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(180,180,180)
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamBold
    btn.Parent = tabBar
    tabButtons[name] = btn
    btn.MouseButton1Click:Connect(function() switchTab(name) end)
end

-- FARM tab
makeToggle(tabFrames["FARM"], "Auto Farm",     "autofarm",    5)
makeToggle(tabFrames["FARM"], "Farm M1",       "farm_m1",    38)
makeToggle(tabFrames["FARM"], "Farm Skills",   "farm_skills", 71)
makeToggle(tabFrames["FARM"], "Collect Bones", "farm_bones", 104)
makeToggle(tabFrames["FARM"], "Auto Teleport", "auto_tp",    137)
makeToggle(tabFrames["FARM"], "PVP Zone Farm", "pvp_farm",   170)

-- AIMBOT tab
makeToggle(tabFrames["AIMBOT"], "Aimbot (Hold Q)", "aimbot",     5)
makeToggle(tabFrames["AIMBOT"], "Aim Assist",      "aim_assist", 38)

local fovLabel = Instance.new("TextLabel")
fovLabel.Size = UDim2.new(1,-20,0,24)
fovLabel.Position = UDim2.new(0,10,0,76)
fovLabel.BackgroundTransparency = 1
fovLabel.Text = "FOV: "..cfg.aimbot_fov.."px"
fovLabel.TextColor3 = Color3.fromRGB(200,200,200)
fovLabel.TextSize = 12
fovLabel.Font = Enum.Font.Gotham
fovLabel.TextXAlignment = Enum.TextXAlignment.Left
fovLabel.Parent = tabFrames["AIMBOT"]

local fovTrack = Instance.new("Frame")
fovTrack.Size = UDim2.new(1,-20,0,10)
fovTrack.Position = UDim2.new(0,10,0,104)
fovTrack.BackgroundColor3 = Color3.fromRGB(50,50,65)
fovTrack.BorderSizePixel = 0
fovTrack.Parent = tabFrames["AIMBOT"]
Instance.new("UICorner", fovTrack).CornerRadius = UDim.new(1,0)

local fovFill = Instance.new("Frame")
fovFill.Size = UDim2.new(cfg.aimbot_fov/300,0,1,0)
fovFill.BackgroundColor3 = Color3.fromRGB(255,180,50)
fovFill.BorderSizePixel = 0
fovFill.Parent = fovTrack
Instance.new("UICorner", fovFill).CornerRadius = UDim.new(1,0)

local draggingFov = false
local fovBtn = Instance.new("TextButton")
fovBtn.Size = UDim2.new(1,0,1,0)
fovBtn.BackgroundTransparency = 1
fovBtn.Text = ""
fovBtn.Parent = fovTrack
fovBtn.MouseButton1Down:Connect(function() draggingFov = true end)
UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then draggingFov = false end
end)
RunService.RenderStepped:Connect(function()
    if not draggingFov then return end
    local mouse = UserInputService:GetMouseLocation()
    local abs = fovTrack.AbsolutePosition
    local sz  = fovTrack.AbsoluteSize
    local t = math.clamp((mouse.X - abs.X) / sz.X, 0, 1)
    cfg.aimbot_fov = math.floor(t * 300)
    fovFill.Size = UDim2.new(t,0,1,0)
    fovLabel.Text = "FOV: "..cfg.aimbot_fov.."px"
end)

local boneRow = Instance.new("Frame")
boneRow.Size = UDim2.new(1,-20,0,28)
boneRow.Position = UDim2.new(0,10,0,122)
boneRow.BackgroundTransparency = 1
boneRow.Parent = tabFrames["AIMBOT"]
local boneLbl = Instance.new("TextLabel")
boneLbl.Size = UDim2.new(0.6,0,1,0)
boneLbl.BackgroundTransparency = 1
boneLbl.Text = "Target Bone"
boneLbl.TextColor3 = Color3.fromRGB(220,220,220)
boneLbl.TextSize = 13
boneLbl.Font = Enum.Font.Gotham
boneLbl.TextXAlignment = Enum.TextXAlignment.Left
boneLbl.Parent = boneRow
local boneBtn = Instance.new("TextButton")
boneBtn.Size = UDim2.new(0,100,0,22)
boneBtn.Position = UDim2.new(1,-100,0.5,-11)
boneBtn.BackgroundColor3 = Color3.fromRGB(50,50,70)
boneBtn.Text = cfg.aimbot_bone
boneBtn.TextColor3 = Color3.fromRGB(255,255,255)
boneBtn.TextSize = 12
boneBtn.Font = Enum.Font.GothamBold
boneBtn.BorderSizePixel = 0
boneBtn.Parent = boneRow
Instance.new("UICorner", boneBtn).CornerRadius = UDim.new(0,4)
local bones = {"Head","HumanoidRootPart","Torso","UpperTorso"}
local boneIdx = 1
boneBtn.MouseButton1Click:Connect(function()
    boneIdx = boneIdx % #bones + 1
    cfg.aimbot_bone = bones[boneIdx]
    boneBtn.Text = cfg.aimbot_bone
end)

-- ESP tab
makeToggle(tabFrames["ESP"], "ESP",          "esp",          5)
makeToggle(tabFrames["ESP"], "ESP Box",      "esp_box",      38)
makeToggle(tabFrames["ESP"], "ESP Name",     "esp_name",     71)
makeToggle(tabFrames["ESP"], "ESP Health",   "esp_health",   104)
makeToggle(tabFrames["ESP"], "ESP Distance", "esp_distance", 137)

-- MISC tab
local infoLbl = Instance.new("TextLabel")
infoLbl.Size = UDim2.new(1,-20,0,80)
infoLbl.Position = UDim2.new(0,10,0,5)
infoLbl.BackgroundTransparency = 1
infoLbl.Text = "INSERT = Menu aç/kapat\nQ (basılı tut) = Aimbot\nFarm otomatik başlar\n\nDeltaFarm v1.0"
infoLbl.TextColor3 = Color3.fromRGB(180,180,180)
infoLbl.TextSize = 13
infoLbl.Font = Enum.Font.Gotham
infoLbl.TextWrapped = true
infoLbl.TextXAlignment = Enum.TextXAlignment.Left
infoLbl.Parent = tabFrames["MISC"]

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(1,-20,0,32)
closeBtn.Position = UDim2.new(0,10,0,95)
closeBtn.BackgroundColor3 = Color3.fromRGB(180,50,50)
closeBtn.Text = "GUI Kapat"
closeBtn.TextColor3 = Color3.fromRGB(255,255,255)
closeBtn.TextSize = 13
closeBtn.Font = Enum.Font.GothamBold
closeBtn.BorderSizePixel = 0
closeBtn.Parent = tabFrames["MISC"]
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0,4)
closeBtn.MouseButton1Click:Connect(function() mainFrame.Visible = false end)

-- INSERT toggle
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == cfg.menu_key then
        mainFrame.Visible = not mainFrame.Visible
    end
end)

switchTab("FARM")
print("[DeltaFarm] Yuklendi. INSERT = menu.")
