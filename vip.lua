local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local Config = {
    ESP_Enabled = true, ESP_TeamCheck = true,
    Aim_Enabled = false, Aim_WallCheck = true, No_Recoil = true,
    Aim_ShowFOV = true, Aim_FOV = 120, Aim_Smoothness = 0.15,
    Aim_HitPart = "Head", Aim_TeamCheck = true,
    Aim_ToggleKey = Enum.KeyCode.T, Menu_ToggleKey = Enum.KeyCode.RightShift,
    Menu_DestroyOnHide = false,
}

local ESPObjects, BotESPObjects, CachedBots = {}, {}, {}
local guiState = { isOpen = true }
local sliderDragging, aimLocked = false, false

local function randName(prefix)
    local ok, guid = pcall(function() return HttpService:GenerateGUID(false) end)
    return (prefix or "Ui_") .. (ok and guid and guid:gsub("-", ""):sub(1, 10) or tostring(math.random(100000, 999999)))
end

local function animeGradient(parent)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 130, 200)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(170, 120, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 180, 255)),
    })
    g.Rotation = 35; g.Parent = parent; return g
end

local function destroyGui()
    if guiState.screenGui then pcall(function() guiState.screenGui:Destroy() end) end
    for k in pairs(guiState) do if k ~= "isOpen" then guiState[k] = nil end end
end

local function syncMenuBtn()
    local btn = guiState.menuBtn; if not btn then return end
    btn.Text = guiState.isOpen and "♡ Menu : ON" or "♡ Menu : OFF"
    btn.BackgroundColor3 = guiState.isOpen and Color3.fromRGB(80, 45, 110) or Color3.fromRGB(45, 40, 65)
end

local buildGui
local function setMenu(visible)
    guiState.isOpen = visible
    if visible then
        if not guiState.screenGui or not guiState.screenGui.Parent then buildGui()
        elseif guiState.main then guiState.main.Visible = true end
    elseif Config.Menu_DestroyOnHide then
        destroyGui(); buildGui()
        if guiState.main then guiState.main.Visible = false end
    elseif guiState.main then guiState.main.Visible = false end
    syncMenuBtn()
end

buildGui = function()
    destroyGui()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = randName("Sys_"); ScreenGui.ResetOnSpawn = false
    ScreenGui.IgnoreGuiInset = true; ScreenGui.DisplayOrder = 999
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui"); guiState.screenGui = ScreenGui

    local MenuBtn = Instance.new("TextButton")
    MenuBtn.Name = randName("Btn_"); MenuBtn.Size = UDim2.new(0, 112, 0, 34)
    MenuBtn.Position = UDim2.new(0, 14, 0, 132); MenuBtn.Text = "♡ Menu : ON"
    MenuBtn.TextColor3 = Color3.fromRGB(255, 200, 230); MenuBtn.Font = Enum.Font.GothamBold
    MenuBtn.TextSize = 13; MenuBtn.BorderSizePixel = 0; MenuBtn.Active = true; MenuBtn.ZIndex = 50
    MenuBtn.Parent = ScreenGui; Instance.new("UICorner", MenuBtn).CornerRadius = UDim.new(0, 10)
    local bs = Instance.new("UIStroke", MenuBtn); bs.Thickness = 1.5; animeGradient(bs); guiState.menuBtn = MenuBtn

    local dragging, dragStart, startPos, moved = false
    MenuBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved, dragStart, startPos = true, false, i.Position, MenuBtn.Position
        end
    end)
    MenuBtn.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - dragStart
            if d.Magnitude > 6 then moved = true; MenuBtn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y) end
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false; if not moved then setMenu(not guiState.isOpen) end
        end
    end)

    local Main = Instance.new("Frame")
    Main.Name = randName("Frm_"); Main.Size = UDim2.new(0, 320, 0, 452)
    Main.Position = UDim2.new(0.5, -160, 0.5, -226); Main.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
    Main.BorderSizePixel = 0; Main.Active = true; Main.Draggable = true; Main.Visible = guiState.isOpen
    Main.Parent = ScreenGui; Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)
    local ms = Instance.new("UIStroke", Main); ms.Thickness = 2; animeGradient(ms); guiState.main = Main

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, 0, 0, 40); Title.BackgroundTransparency = 1; Title.Text = "♡ Kaizo Hub ♡"
    Title.TextColor3 = Color3.fromRGB(255, 150, 210); Title.Font = Enum.Font.GothamBold; Title.TextSize = 20; Title.Parent = Main

    local Banner = Instance.new("Frame")
    Banner.Size = UDim2.new(1, -20, 0, 60); Banner.Position = UDim2.new(0, 10, 0, 62)
    Banner.BackgroundColor3 = Color3.fromRGB(35, 30, 50); Banner.BorderSizePixel = 0; Banner.Parent = Main
    Instance.new("UICorner", Banner).CornerRadius = UDim.new(0, 8)
    local BG = animeGradient(Banner); BG.Transparency = NumberSequence.new(0.75)
    local BT = Instance.new("TextLabel")
    BT.Size = UDim2.new(1, 0, 1, 0); BT.BackgroundTransparency = 1; BT.Text = "✧･ﾟ: *Kaizo anime aesthetic✧*:･ﾟ✧"
    BT.TextColor3 = Color3.new(1, 1, 1); BT.Font = Enum.Font.GothamBold; BT.TextSize = 16; BT.Parent = Banner
    guiState.banner = Banner
    task.spawn(function()
        while Banner.Parent and guiState.banner == Banner do
            if Main.Visible then BG.Rotation = (BG.Rotation + 1) % 360; BT.TextTransparency = math.abs(math.sin(os.clock())) * 0.5 end
            task.wait(0.05)
        end
    end)

    local function makeToggleBtn(y, label, key)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -20, 0, 32); btn.Position = UDim2.new(0, 10, 0, y)
        btn.TextColor3 = Color3.fromRGB(255, 200, 230); btn.Font = Enum.Font.GothamBold; btn.TextSize = 13
        btn.BorderSizePixel = 0; btn.Parent = Main; Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
        local st = Instance.new("UIStroke", btn); st.Thickness = 1; animeGradient(st)
        local function paint()
            btn.Text = label .. " : " .. (Config[key] and "ON" or "OFF")
            btn.BackgroundColor3 = Config[key] and Color3.fromRGB(80, 45, 110) or Color3.fromRGB(45, 40, 65)
        end
        btn.MouseButton1Click:Connect(function() Config[key] = not Config[key]; paint() end)
        paint(); return paint
    end

    makeToggleBtn(130, "ESP", "ESP_Enabled")
    makeToggleBtn(168, "Team ESP", "ESP_TeamCheck")
    guiState.paintAim = makeToggleBtn(206, "Aimbot", "Aim_Enabled")
    makeToggleBtn(244, "Wall Check", "Aim_WallCheck")
    makeToggleBtn(282, "No Recoil", "No_Recoil")

    local HitBtn = Instance.new("TextButton")
    HitBtn.Size = UDim2.new(1, -20, 0, 32); HitBtn.Position = UDim2.new(0, 10, 0, 320)
    HitBtn.TextColor3 = Color3.fromRGB(255, 200, 230); HitBtn.Font = Enum.Font.GothamBold; HitBtn.TextSize = 13
    HitBtn.BorderSizePixel = 0; HitBtn.Parent = Main; Instance.new("UICorner", HitBtn).CornerRadius = UDim.new(0, 8)
    local hs = Instance.new("UIStroke", HitBtn); hs.Thickness = 1; animeGradient(hs)
    local function paintHit()
        local isHead = Config.Aim_HitPart == "Head"
        HitBtn.Text = "Aim Part : " .. (isHead and "HEAD (Đầu)" or "BODY (Thân)")
        HitBtn.BackgroundColor3 = isHead and Color3.fromRGB(95, 45, 115) or Color3.fromRGB(50, 65, 105)
    end
    HitBtn.MouseButton1Click:Connect(function() Config.Aim_HitPart = Config.Aim_HitPart == "Head" and "HumanoidRootPart" or "Head"; paintHit() end)
    paintHit()

    local SliderBG = Instance.new("Frame")
    SliderBG.Size = UDim2.new(1, -20, 0, 30); SliderBG.Position = UDim2.new(0, 10, 0, 362)
    SliderBG.BackgroundColor3 = Color3.fromRGB(45, 40, 65); SliderBG.BorderSizePixel = 0; SliderBG.Active = true; SliderBG.Parent = Main
    Instance.new("UICorner", SliderBG).CornerRadius = UDim.new(0, 8)
    local SliderFill = Instance.new("Frame")
    SliderFill.Size = UDim2.new(Config.Aim_FOV / 300, 0, 1, 0); SliderFill.BackgroundColor3 = Color3.fromRGB(255, 130, 200)
    SliderFill.BorderSizePixel = 0; SliderFill.Parent = SliderBG; Instance.new("UICorner", SliderFill).CornerRadius = UDim.new(0, 8)
    local SliderText = Instance.new("TextLabel")
    SliderText.Size = UDim2.new(1, 0, 1, 0); SliderText.BackgroundTransparency = 1; SliderText.Text = "FOV: " .. Config.Aim_FOV
    SliderText.TextColor3 = Color3.new(1, 1, 1); SliderText.Font = Enum.Font.GothamBold; SliderText.TextSize = 13; SliderText.ZIndex = 3; SliderText.Parent = SliderBG
    guiState.sliderBG, guiState.sliderFill, guiState.sliderText = SliderBG, SliderFill, SliderText
    SliderBG.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sliderDragging = true end
    end)

    local fovCircle = Instance.new("Frame")
    fovCircle.Name = randName("R_"); fovCircle.AnchorPoint = Vector2.new(0.5, 0.5); fovCircle.BackgroundTransparency = 1
    fovCircle.Visible = Config.Aim_ShowFOV; fovCircle.ZIndex = 5; fovCircle.Parent = ScreenGui
    Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)
    Instance.new("UIAspectRatioConstraint", fovCircle).AspectRatio = 1
    guiState.fovCircle, guiState.fovStroke = fovCircle, Instance.new("UIStroke", fovCircle)
    guiState.fovStroke.Thickness = 2; syncMenuBtn()
end

buildGui()
UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sliderDragging = false end
end)
local function isSameTeamPlayer(p)
    if not p then return false end
    if LocalPlayer.Team and p.Team then return LocalPlayer.Team == p.Team end
    if LocalPlayer.TeamColor and p.TeamColor and not LocalPlayer.Neutral then return LocalPlayer.TeamColor == p.TeamColor end
    return false
end

local function isSameTeamBot(m)
    if not m then return false end
    local attr = m:GetAttribute("Team") or m:GetAttribute("TeamName")
    if attr and LocalPlayer.Team and tostring(attr) == LocalPlayer.Team.Name then return true end
    local cv = m:FindFirstChild("TeamColor")
    return cv and cv:IsA("BrickColorValue") and LocalPlayer.TeamColor and cv.Value == LocalPlayer.TeamColor or false
end

local function clearEsp(d) if d.bb then d.bb:Destroy() end; d.bb, d.info = nil, nil end

local function makeBb(title, color)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 200, 0, 40); bb.StudsOffset = Vector3.new(0, 3, 0)
    bb.AlwaysOnTop = true; bb.Enabled = false; bb.Parent = guiState.screenGui
    local nl = Instance.new("TextLabel"); nl.Size = UDim2.new(1, 0, 0, 20); nl.BackgroundTransparency = 1
    nl.Text = title; nl.TextColor3 = color; nl.Font = Enum.Font.GothamBold; nl.TextSize = 13; nl.Parent = bb
    local il = Instance.new("TextLabel"); il.Size = UDim2.new(1, 0, 0, 20); il.Position = UDim2.new(0, 0, 0, 20)
    il.BackgroundTransparency = 1; il.TextColor3 = Color3.new(1, 1, 1); il.Font = Enum.Font.Gotham; il.TextSize = 11; il.Parent = bb
    return bb, il
end

local function buildEsp(data, player, char)
    clearEsp(data)
    local root = char and char:WaitForChild("HumanoidRootPart", 10)
    if not root or player.Character ~= char or not guiState.screenGui then return end
    local bb, info = makeBb(player.Name, Color3.fromRGB(255, 130, 200))
    bb.Adornee = root; data.bb, data.info = bb, info
end

local function addEsp(p)
    if p == LocalPlayer then return end
    local d = {}; ESPObjects[p] = d
    p.CharacterAdded:Connect(function(c) buildEsp(d, p, c) end)
    p.CharacterRemoving:Connect(function() clearEsp(d) end)
    if p.Character then task.spawn(buildEsp, d, p, p.Character) end
end
Players.PlayerAdded:Connect(addEsp)
for _, p in ipairs(Players:GetPlayers()) do addEsp(p) end
Players.PlayerRemoving:Connect(function(p) if ESPObjects[p] then clearEsp(ESPObjects[p]); ESPObjects[p] = nil end end)

local function isPlayerChar(m)
    for _, p in ipairs(Players:GetPlayers()) do if p.Character == m then return true end end
    return false
end

local function resolveHitPart(m)
    if Config.Aim_HitPart == "HumanoidRootPart" then
        return m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso") or m:FindFirstChild("Head")
    end
    return m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")
end

task.spawn(function()
    while true do
        if Config.ESP_Enabled or Config.Aim_Enabled then
            local found = {}
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("Humanoid") and obj.Health > 0 then
                    local m = obj.Parent
                    if m and m:IsA("Model") and m ~= LocalPlayer.Character and not isPlayerChar(m) then
                        local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
                        if root and root:IsA("BasePart") then
                            table.insert(found, { model = m, hum = obj, root = root, aimPart = resolveHitPart(m) or root })
                            if Config.ESP_Enabled and not BotESPObjects[m] and guiState.screenGui then
                                local bb, info = makeBb("[BOT] " .. m.Name, Color3.fromRGB(150, 220, 255))
                                bb.Adornee = root; BotESPObjects[m] = { bb = bb, info = info, hum = obj, root = root }
                            end
                        end
                    end
                end
            end
            CachedBots = found
            for m, d in pairs(BotESPObjects) do
                if not m.Parent or not m:FindFirstChildOfClass("Humanoid") then clearEsp(d); BotESPObjects[m] = nil end
            end
        else
            CachedBots = {}
            for m, d in pairs(BotESPObjects) do clearEsp(d); BotESPObjects[m] = nil end
        end
        task.wait(0.5)
    end
end)

local FOV_PINK, FOV_BLUE, FOV_DIM = Color3.fromRGB(255, 130, 200), Color3.fromRGB(120, 180, 255), Color3.fromRGB(90, 80, 110)
local function updateFov(center)
    local f, s = guiState.fovCircle, guiState.fovStroke; if not f or not s then return end
    local wave = (math.sin(os.clock() * 2.2) + 1) / 2
    local col = FOV_PINK:Lerp(FOV_BLUE, wave)
    if aimLocked then col = col:Lerp(Color3.new(1, 1, 1), 0.5) elseif not Config.Aim_Enabled then col = col:Lerp(FOV_DIM, 0.6) end
    local d = Config.Aim_FOV * 2
    f.Visible = Config.Aim_ShowFOV; f.Size = UDim2.fromOffset(d, d); f.Position = UDim2.fromOffset(math.floor(center.X), math.floor(center.Y))
    s.Thickness = (aimLocked and 2.5 or 1.5) + wave * 0.5; s.Color = col
end

local DECAY, MAX_PITCH, aimYaw, aimPitch = 0.2, math.rad(85), 0, 0
local lastBaseYaw, lastBasePitch, hasPrevCam, firingHeld = 0, 0, false, false

UserInputService.InputBegan:Connect(function(i, gp)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then firingHeld = true end
    if gp then return end
    if i.KeyCode == Config.Menu_ToggleKey then setMenu(not guiState.isOpen)
    elseif i.KeyCode == Config.Aim_ToggleKey then Config.Aim_Enabled = not Config.Aim_Enabled; if guiState.paintAim then guiState.paintAim() end end
end)
UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then firingHeld = false end
end)

local function wrapAngle(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function yawPitchOf(v) return math.atan2(-v.X, -v.Z), math.asin(math.clamp(v.Y, -1, 1)) end
local function lookFrom(yaw, pitch) local cp = math.cos(pitch); return Vector3.new(-cp * math.sin(yaw), math.sin(pitch), -cp * math.cos(yaw)) end

local function isVisible(cam, targetModel, targetPart)
    if not Config.Aim_WallCheck then return true end
    local origin, delta = cam.CFrame.Position, targetPart.Position - cam.CFrame.Position
    if delta.Magnitude <= 0.1 then return true end
    local p = RaycastParams.new(); p.FilterType = Enum.RaycastFilterType.Exclude; p.IgnoreWater = true
    local ign = {}; if LocalPlayer.Character then table.insert(ign, LocalPlayer.Character) end; if cam then table.insert(ign, cam) end
    p.FilterDescendantsInstances = ign
    local r = workspace:Raycast(origin, delta, p)
    return not r or r.Instance:IsDescendantOf(targetModel)
end

local function getTarget(cam)
    local center, best, bestDist = cam.ViewportSize / 2, nil, Config.Aim_FOV
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and not (Config.Aim_TeamCheck and isSameTeamPlayer(p)) then
            local c = p.Character; local h = c and c:FindFirstChildOfClass("Humanoid"); local part = c and resolveHitPart(c)
            if h and h.Health > 0 and part then
                local pos, on = cam:WorldToViewportPoint(part.Position)
                if on then local dist = (Vector2.new(pos.X, pos.Y) - center).Magnitude; if dist < bestDist and isVisible(cam, c, part) then best, bestDist = part, dist end end
            end
        end
    end
    if not best then
        for _, b in ipairs(CachedBots) do
            if b.model.Parent and b.hum.Health > 0 and not (Config.Aim_TeamCheck and isSameTeamBot(b.model)) then
                local part = resolveHitPart(b.model) or b.aimPart
                local pos, on = cam:WorldToViewportPoint(part.Position)
                if on then local dist = (Vector2.new(pos.X, pos.Y) - center).Magnitude; if dist < bestDist and isVisible(cam, b.model, part) then best, bestDist = part, dist end end
            end
        end
    end
    return best
end

pcall(function() RunService:UnbindFromRenderStep("KaizoAim") end)
RunService:BindToRenderStep("KaizoAim", Enum.RenderPriority.Camera.Value + 1, function()
    local cam = workspace.CurrentCamera; if not cam then return end
    local base = cam.CFrame; local origin = base.Position; local bYaw, bPitch = yawPitchOf(base.LookVector)
    local target = Config.Aim_Enabled and getTarget(cam) or nil; aimLocked = target ~= nil
    if Config.No_Recoil and firingHeld and hasPrevCam then
        local dYaw, dPitch = wrapAngle(bYaw - lastBaseYaw), bPitch - lastBasePitch
        if dPitch > 0.002 and math.abs(dYaw) < 0.08 then aimPitch = aimPitch - dPitch * 0.85; aimYaw = wrapAngle(aimYaw - dYaw * 0.5) end
    end
    lastBaseYaw, lastBasePitch, hasPrevCam = bYaw, bPitch, true
    if target then
        local dv = target.Position - origin
        if dv.Magnitude > 0.1 then
            local tYaw, tPitch = yawPitchOf(dv.Unit); local s = Config.Aim_Smoothness
            aimYaw = wrapAngle(aimYaw + wrapAngle(tYaw - (bYaw + aimYaw)) * s); aimPitch = aimPitch + (tPitch - (bPitch + aimPitch)) * s
        end
    else aimYaw, aimPitch = aimYaw * (1 - DECAY), aimPitch * (1 - DECAY) end
    aimPitch = math.clamp(bPitch + aimPitch, -MAX_PITCH, MAX_PITCH) - bPitch
    if math.abs(aimYaw) < 1e-4 and math.abs(aimPitch) < 1e-4 then aimYaw, aimPitch = 0, 0; return end
    cam.CFrame = CFrame.lookAt(origin, origin + lookFrom(bYaw + aimYaw, bPitch + aimPitch))
end)

RunService.RenderStepped:Connect(function()
    local cam = workspace.CurrentCamera; if not cam then return end
    if sliderDragging and guiState.sliderBG then
        local rel = math.clamp((UserInputService:GetMouseLocation().X - guiState.sliderBG.AbsolutePosition.X) / guiState.sliderBG.AbsoluteSize.X, 0, 1)
        Config.Aim_FOV = math.floor(rel * 300)
        guiState.sliderFill.Size = UDim2.new(rel, 0, 1, 0); guiState.sliderText.Text = "FOV: " .. Config.Aim_FOV
    end
    for p, d in pairs(ESPObjects) do
        local c = p.Character; local h = c and c:FindFirstChildOfClass("Humanoid"); local r = c and c:FindFirstChild("HumanoidRootPart")
        local show = d.bb and h and r and h.Health > 0 and Config.ESP_Enabled and not (Config.ESP_TeamCheck and isSameTeamPlayer(p))
        if d.bb then d.bb.Enabled = show and true or false end
        if show then d.info.Text = string.format("HP: %d | %dm", math.floor(h.Health), math.floor((r.Position - cam.CFrame.Position).Magnitude)) end
    end
    for m, d in pairs(BotESPObjects) do
        local show = d.bb and m.Parent and d.hum.Health > 0 and Config.ESP_Enabled and not (Config.ESP_TeamCheck and isSameTeamBot(m))
        if d.bb then d.bb.Enabled = show and true or false end
        if show then d.info.Text = string.format("HP: %d | %dm", math.floor(d.hum.Health), math.floor((d.root.Position - cam.CFrame.Position).Magnitude)) end
    end
    updateFov(cam.ViewportSize / 2)
end)
