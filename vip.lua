local P = game:GetService("Players")
local R = game:GetService("RunService")
local W = game:GetService("Workspace")
local U = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local T = game:GetService("TweenService")
local LP = P.LocalPlayer
local D = Drawing

local CFG = {
	ESP = true, BOT = true, SKEL = true, HEAD_CIRCLE = true, SNAP = true, HPBAR = true,
	AIM = false, FIRE_AIM = true, WALL = true, NO_REC = true, HEAD = true,
	SPEED = false, SPD_VAL = 45, LOCK = true,
	FOV = 150, MAXD = 900, SMOOTH = 0.20
}

local aiming, snapUntil, locked = false, 0, nil
local counts = { enemy = 0, bot = 0, total = 0 }
local bots, E, orig = {}, {}, {}

local function getTeam(p)
	if not p then return nil end
	local c = p.Character
	if c then
		for _, a in ipairs({ "TeamId", "Team" }) do
			local v = c:GetAttribute(a)
			if v ~= nil then return v end
		end
	end
	for _, a in ipairs({ "TeamId", "Team" }) do
		local v = p:GetAttribute(a)
		if v ~= nil then return v end
	end
	return p.Team and p.Team.Name or nil
end

local function myTeam() return getTeam(LP) end
local function isEnemy(p)
	if not p or p == LP then return false end
	local a, b = myTeam(), getTeam(p)
	return (a == nil or b == nil) and true or tostring(a) ~= tostring(b)
end
local function hum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function alive(c) local h = hum(c) return h ~= nil and h.Health > 0 end

local function rayC(f, t, ch)
	local q = RaycastParams.new()
	q.FilterType = Enum.RaycastFilterType.Exclude
	local fi = { ch }
	if LP.Character then table.insert(fi, LP.Character) end
	q.FilterDescendantsInstances = fi
	q.RespectCanCollide = true
	local r = W:Raycast(f, t - f, q)
	return (not r) or (r.Instance and r.Instance.Transparency >= 0.9)
end

local function isVis(ch, pt)
	if not pt then return false end
	local cam = W.CurrentCamera
	if not cam then return false end
	if rayC(cam.CFrame.Position, pt.Position, ch) then return true end
	local lh = LP.Character and LP.Character:FindFirstChild("Head")
	return lh and rayC(lh.Position, pt.Position, ch) or false
end

local function getPart(ch, wall)
	local nm = CFG.HEAD and { "Head", "UpperTorso", "Torso", "HumanoidRootPart" } or { "UpperTorso", "Torso", "HumanoidRootPart", "Head" }
	for _, n in ipairs(nm) do
		local p = ch:FindFirstChild(n)
		if p and p:IsA("BasePart") and (not wall or isVis(ch, p)) then return p end
	end
end

for _, n in ipairs({ "DZ_FOV", "DZ_HUD", "KAIZO_GUI" }) do
	local o = LP:WaitForChild("PlayerGui"):FindFirstChild(n)
	if o then o:Destroy() end
end

local fg = Instance.new("ScreenGui")
fg.Name = "DZ_FOV" fg.IgnoreGuiInset = true fg.ResetOnSpawn = false fg.DisplayOrder = 5
fg.Parent = LP:WaitForChild("PlayerGui")
local ring = Instance.new("Frame", fg)
ring.BackgroundTransparency = 1 ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Position = UDim2.fromScale(0.5, 0.5) ring.Size = UDim2.fromOffset(CFG.FOV, CFG.FOV) ring.Visible = false
Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
local stk = Instance.new("UIStroke", ring)
stk.Color = Color3.fromRGB(255, 255, 255) stk.Thickness = 1.5 stk.Transparency = 0.3

local function updFov()
	ring.Size = UDim2.fromOffset(CFG.FOV, CFG.FOV)
	ring.Visible = CFG.AIM
end
updFov()

local function scanBots()
	local t, pc = {}, {}
	for _, p in ipairs(P:GetPlayers()) do if p.Character then pc[p.Character] = true end end
	for _, o in ipairs(W:GetChildren()) do
		if o:IsA("Model") and not pc[o] then
			local h, rt = o:FindFirstChildOfClass("Humanoid"), o:FindFirstChild("HumanoidRootPart")
			if h and rt and h.Health > 0 then table.insert(t, o) end
		end
	end
	bots = t
end
scanBots()

local function getBones(ch)
	local B, h = {}, ch:FindFirstChild("Head")
	local ut, lt = ch:FindFirstChild("UpperTorso"), ch:FindFirstChild("LowerTorso")
	if ut and lt then
		if h then table.insert(B, { h, ut }) end
		table.insert(B, { ut, lt })
		for _, n in ipairs({ "LeftUpperLeg", "RightUpperLeg" }) do local x = ch:FindFirstChild(n) if x then table.insert(B, { lt, x }) end end
		for _, n in ipairs({ "LeftUpperArm", "RightUpperArm" }) do local x = ch:FindFirstChild(n) if x then table.insert(B, { ut, x }) end end
	else
		local t = ch:FindFirstChild("Torso")
		if h and t then table.insert(B, { h, t }) end
		for _, n in ipairs({ "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do local x = ch:FindFirstChild(n) if x and t then table.insert(B, { t, x }) end end
	end
	return B
end

if D then
	local function mkFF(ch, col, isBot)
		local o = {
			bot = isBot, ch = ch, C = {}, B = {},
			hpBg = D.new("Rectangle"), hpFill = D.new("Rectangle"),
			head = D.new("Circle"), snap = D.new("Line"), name = D.new("Text"), dist = D.new("Text"),
			hd = ch:FindFirstChild("Head"), rt = ch:FindFirstChild("HumanoidRootPart"),
			lt = ch:FindFirstChild("LowerTorso") or ch:FindFirstChild("Torso"), bones = getBones(ch),
		}
		for i = 1, 4 do local l = D.new("Line") l.Color = col l.Thickness = 1.5 l.Transparency = 1 table.insert(o.C, l) end
		for i = 1, 6 do local l = D.new("Line") l.Color = col l.Thickness = 1 l.Transparency = 0.8 table.insert(o.B, l) end
		o.hpBg.Color = Color3.fromRGB(0, 0, 0) o.hpBg.Filled = true o.hpBg.Transparency = 0.7
		o.hpFill.Filled = true o.head.Color = col o.head.Thickness = 1.5 o.head.Filled = false
		o.snap.Color = col o.snap.Thickness = 1
		o.name.Color = col o.name.Size = 13 o.name.Outline = true o.name.Center = true
		o.dist.Color = Color3.fromRGB(255, 255, 255) o.dist.Size = 11 o.dist.Outline = true o.dist.Center = true
		return o
	end
	local function hide(o)
		for _, l in ipairs(o.C) do l.Visible = false end
		for _, l in ipairs(o.B) do l.Visible = false end
		o.hpBg.Visible = false o.hpFill.Visible = false o.head.Visible = false
		o.snap.Visible = false o.name.Visible = false o.dist.Visible = false
	end
	local function del(o)
		for _, l in ipairs(o.C) do l:Remove() end
		for _, l in ipairs(o.B) do l:Remove() end
		o.hpBg:Remove() o.hpFill:Remove() o.head:Remove() o.snap:Remove() o.name:Remove() o.dist:Remove()
	end
	local function upd(ch, o, cam, mp)
		o.hd = o.hd or ch:FindFirstChild("Head")
		o.rt = o.rt or ch:FindFirstChild("HumanoidRootPart")
		o.lt = o.lt or ch:FindFirstChild("LowerTorso") or ch:FindFirstChild("Torso")
		if not o.hd or not o.rt then hide(o) return end
		local d = (o.rt.Position - mp).Magnitude
		if d > CFG.MAXD then hide(o) return end
		local hs, hon = cam:WorldToViewportPoint(o.hd.Position + Vector3.new(0, 0.6, 0))
		local fs, fon = cam:WorldToViewportPoint(((o.lt and o.lt.Position or o.rt.Position) - Vector3.new(0, 2.5, 0)))
		if not hon or not fon or fs.Y <= hs.Y then hide(o) return end
		local H = fs.Y - hs.Y local Wd = H * 0.55
		local x1, x2, y1, y2 = hs.X - Wd / 2, hs.X + Wd / 2, hs.Y, fs.Y
		local cl = math.min(Wd, H) * 0.2
		local C = o.C
		C[1].From = Vector2.new(x1, y1) C[1].To = Vector2.new(x1 + cl, y1) C[1].Visible = true
		C[2].From = Vector2.new(x1, y1) C[2].To = Vector2.new(x1, y1 + cl) C[2].Visible = true
		C[3].From = Vector2.new(x2 - cl, y1) C[3].To = Vector2.new(x2, y1) C[3].Visible = true
		C[4].From = Vector2.new(x2, y1) C[4].To = Vector2.new(x2, y1 + cl) C[4].Visible = true
		local hh = hum(ch) local pc = hh and math.clamp(hh.Health / math.max(hh.MaxHealth, 1), 0, 1) or 0
		local bx = x1 - 6
		o.hpBg.Position = Vector2.new(bx, y1) o.hpBg.Size = Vector2.new(4, H) o.hpBg.Visible = CFG.HPBAR
		o.hpFill.Position = Vector2.new(bx, y1 + H * (1 - pc)) o.hpFill.Size = Vector2.new(4, H * pc)
		o.hpFill.Color = Color3.fromHSV(0.33 * pc, 1, 1) o.hpFill.Visible = CFG.HPBAR
		local hd2, hon2 = cam:WorldToViewportPoint(o.hd.Position)
		o.head.Position = Vector2.new(hd2.X, hd2.Y) o.head.Radius = math.max(5, H * 0.09) o.head.Visible = hon2 and CFG.HEAD_CIRCLE
		for i, l in ipairs(o.B) do
			local b = CFG.SKEL and o.bones[i]
			if b then
				local ap, aon = cam:WorldToViewportPoint(b[1].Position)
				local bp, bon = cam:WorldToViewportPoint(b[2].Position)
				l.From = Vector2.new(ap.X, ap.Y) l.To = Vector2.new(bp.X, bp.Y) l.Visible = aon and bon
			else l.Visible = false end
		end
		local vp = cam.ViewportSize
		o.snap.From = Vector2.new(vp.X / 2, vp.Y) o.snap.To = Vector2.new((x1 + x2) / 2, y2) o.snap.Visible = CFG.SNAP
		o.name.Position = Vector2.new((x1 + x2) / 2, y1 - 18) o.name.Text = ch.Name o.name.Visible = true
		o.dist.Position = Vector2.new((x1 + x2) / 2, y2 + 4) o.dist.Text = "[" .. math.floor(d) .. "m]" o.dist.Visible = true
	end
	R.RenderStepped:Connect(function()
		local cam = W.CurrentCamera if not cam then return end
		local mc = LP.Character local mr = mc and mc:FindFirstChild("HumanoidRootPart")
		local mp = mr and mr.Position or cam.CFrame.Position
		local en, bc, tot = 0, 0, 0
		if not CFG.ESP then for _, o in pairs(E) do hide(o) end counts.enemy, counts.bot, counts.total = 0, 0, 0 return end
		local seen = {}
		for _, p in ipairs(P:GetPlayers()) do
			if p ~= LP and p.Character and alive(p.Character) then
				tot += 1
				if isEnemy(p) then
					en += 1 local ch = p.Character seen[ch] = true
					if not E[ch] then E[ch] = mkFF(ch, Color3.fromRGB(255, 60, 60), false) end
					upd(ch, E[ch], cam, mp)
				end
			end
		end
		if CFG.BOT then
			for _, b in ipairs(bots) do
				if b.Parent and alive(b) then
					bc += 1 seen[b] = true
					if not E[b] then E[b] = mkFF(b, Color3.fromRGB(255, 180, 0), true) end
					upd(b, E[b], cam, mp)
				end
			end
		end
		counts.enemy, counts.bot, counts.total = en, bc, tot
		for ch, o in pairs(E) do
			if not seen[ch] then hide(o) end
			if not ch.Parent or not alive(ch) then del(o) E[ch] = nil end
		end
	end)
end

local function findTarget()
	local cam = W.CurrentCamera if not cam then return nil end
	local sc, rad = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2), CFG.FOV / 2
	local best, bd
	local function cc(ch)
		if not alive(ch) then return end
		local pt = getPart(ch, CFG.WALL) if not pt then return end
		local s, on = cam:WorldToViewportPoint(pt.Position) if not on then return end
		local dd = (Vector2.new(s.X, s.Y) - sc).Magnitude
		if dd <= rad and (not bd or dd < bd) then best, bd = ch, dd end
	end
	for _, p in ipairs(P:GetPlayers()) do if p ~= LP and isEnemy(p) and p.Character then cc(p.Character) end end
	if CFG.BOT then for _, b in ipairs(bots) do if b.Parent then cc(b) end end end
	return best
end
local function lockPart(ch) return getPart(ch, CFG.WALL) or getPart(ch, false) end
local function snapTo(ch)
	local pt, cam = ch and alive(ch) and lockPart(ch), W.CurrentCamera
	if pt and cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pt.Position) end
end
if hookmetamethod and getnamecallmethod then
	pcall(function()
		local old
		old = hookmetamethod(game, "__namecall", function(self, ...)
			if getnamecallmethod() == "FireServer" and typeof(self) == "Instance" and self.Name == "WeaponFire" then
				snapUntil = tick() + 0.12
				if CFG.AIM and CFG.FIRE_AIM then
					if not CFG.LOCK or not locked or not alive(locked) then locked = findTarget() end
					if locked then snapTo(locked) end
				end
			end
			return old(self, ...)
		end)
	end)
end
local lastT, tStart, tDelay = nil, 0, 0
pcall(function() R:UnbindFromRenderStep("DZ_CAM") end)
R:BindToRenderStep("DZ_CAM", Enum.RenderPriority.Last.Value, function()
	local cam, mc = W.CurrentCamera, LP.Character
	if not cam or not mc or not alive(mc) then return end
	if tick() < snapUntil then
		if CFG.AIM and CFG.FIRE_AIM and locked and alive(locked) then snapTo(locked) else locked = nil end
		return
	end
	locked = nil
	if not CFG.AIM or not aiming then return end
	local t = findTarget() if not t then lastT = nil return end
	if t ~= lastT then lastT, tStart, tDelay = t, tick(), 0.06 + math.random() * 0.06 end
	if tick() - tStart < tDelay then return end
	local pt = lockPart(t) if not pt then return end
	local j = Vector3.new((math.random() - 0.5) * 0.12, (math.random() - 0.5) * 0.12, (math.random() - 0.5) * 0.12)
	cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, pt.Position + j), math.clamp(CFG.SMOOTH * (0.85 + math.random() * 0.3), 0.05, 1))
end)
local oldWS = nil
R.Heartbeat:Connect(function()
	local h = hum(LP.Character) if not h then return end
	if CFG.SPEED then oldWS = oldWS or h.WalkSpeed h.WalkSpeed = CFG.SPD_VAL
	elseif oldWS then h.WalkSpeed = oldWS oldWS = nil end
end)
local function zeroR(t, seen, force)
	if type(t) ~= "table" or seen[t] then return end
	seen[t] = true orig[t] = orig[t] or {}
	for k, v in pairs(t) do
		local kl = tostring(k):lower()
		local z = force or kl:find("recoil") or kl:find("kick") or kl:find("spread") or kl:find("climb") or kl:find("shake") or kl:find("sway") or kl:find("pattern")
		if type(v) == "number" and z then orig[t][k] = orig[t][k] or v t[k] = 0
		elseif typeof(v) == "Vector2" and z then orig[t][k] = orig[t][k] or v t[k] = Vector2.zero
		elseif typeof(v) == "Vector3" and z then orig[t][k] = orig[t][k] or v t[k] = Vector3.zero
		elseif type(v) == "table" then zeroR(v, seen, z) end
	end
end
local function restoreR() for t, st in pairs(orig) do for k, v in pairs(st) do pcall(function() t[k] = v end) end end end
local function applyNoRec()
	if not CFG.NO_REC then return end
	for _, n in ipairs({ "RecoilPatterns", "WeaponStats", "WeaponConfig", "CameraConfig", "CameraClientService", "WeaponClientService" }) do
		local d = RS:FindFirstChild(n, true)
		if d and d:IsA("ModuleScript") then pcall(function() local m = require(d) if type(m) == "table" then zeroR(m, {}, false) end end) end
	end
end
local gui = Instance.new("ScreenGui")
gui.Name = "KAIZO_GUI" gui.ResetOnSpawn = false gui.IgnoreGuiInset = true gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling gui.Parent = LP:WaitForChild("PlayerGui")

local main = Instance.new("Frame", gui)
main.Name = "Main" main.AnchorPoint = Vector2.new(0.5, 0.5) main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromOffset(480, 330) main.BackgroundColor3 = Color3.fromRGB(20, 21, 25)
main.BorderSizePixel = 0 main.Active = true
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", main).Color = Color3.fromRGB(55, 58, 66)

local uiScale = Instance.new("UIScale", main)
local vp = W.CurrentCamera and W.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
uiScale.Scale = math.clamp(math.min((vp.X - 24) / 480, (vp.Y - 24) / 330), 0.65, 1.15)

local function bindClick(btn, fn)
	local last = 0
	btn.Activated:Connect(function() if tick() - last < 0.15 then return end last = tick() fn() end)
end
local function bindDrag(handle, obj, onClick)
	local dn, mv, ds, sp = false, false
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dn, mv, ds, sp = true, false, i.Position, obj.Position
		end
	end)
	U.InputChanged:Connect(function(i)
		if dn and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - ds
			if math.abs(d.X) > 6 or math.abs(d.Y) > 6 then mv = true end
			if mv then obj.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y) end
		end
	end)
	U.InputEnded:Connect(function(i)
		if dn and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dn = false if not mv and onClick then onClick() end
		end
	end)
end

local top = Instance.new("Frame", main)
top.Size = UDim2.new(1, 0, 0, 38) top.BackgroundColor3 = Color3.fromRGB(16, 17, 21) top.BorderSizePixel = 0
Instance.new("UICorner", top).CornerRadius = UDim.new(0, 12) bindDrag(top, main)

local logo = Instance.new("Frame", top)
logo.Position = UDim2.fromOffset(12, 7) logo.Size = UDim2.fromOffset(24, 24) logo.BackgroundColor3 = Color3.fromRGB(160, 205, 175)
Instance.new("UICorner", logo).CornerRadius = UDim.new(0, 7)
local lgt = Instance.new("TextLabel", logo)
lgt.Size = UDim2.fromScale(1, 1) lgt.BackgroundTransparency = 1 lgt.Text = "K"
lgt.TextColor3 = Color3.fromRGB(20, 22, 25) lgt.Font = Enum.Font.GothamBlack lgt.TextSize = 14

local title = Instance.new("TextLabel", top)
title.Position = UDim2.fromOffset(44, 5) title.Size = UDim2.fromOffset(200, 16) title.BackgroundTransparency = 1
title.Text = "Kaizo Hub" title.TextXAlignment = Enum.TextXAlignment.Left title.TextColor3 = Color3.fromRGB(240, 240, 240)
title.Font = Enum.Font.GothamBold title.TextSize = 13

local sub = Instance.new("TextLabel", top)
sub.Position = UDim2.fromOffset(44, 20) sub.Size = UDim2.fromOffset(240, 12) sub.BackgroundTransparency = 1
sub.Text = "DROPZONE · ESP + AIM + SPEED" sub.TextXAlignment = Enum.TextXAlignment.Left sub.TextColor3 = Color3.fromRGB(120, 125, 135)
sub.Font = Enum.Font.Gotham sub.TextSize = 9

local minB = Instance.new("TextButton", top)
minB.AnchorPoint = Vector2.new(1, 0) minB.Position = UDim2.new(1, -36, 0, 7) minB.Size = UDim2.fromOffset(24, 24)
minB.BackgroundColor3 = Color3.fromRGB(36, 38, 44) minB.Text = "-" minB.TextColor3 = Color3.fromRGB(220, 220, 220)
minB.Font = Enum.Font.GothamBold minB.TextSize = 16 Instance.new("UICorner", minB).CornerRadius = UDim.new(0, 6)

local closeB = Instance.new("TextButton", top)
closeB.AnchorPoint = Vector2.new(1, 0) closeB.Position = UDim2.new(1, -8, 0, 7) closeB.Size = UDim2.fromOffset(24, 24)
closeB.BackgroundColor3 = Color3.fromRGB(70, 36, 36) closeB.Text = "X" closeB.TextColor3 = Color3.fromRGB(240, 210, 210)
closeB.Font = Enum.Font.GothamBold closeB.TextSize = 12 Instance.new("UICorner", closeB).CornerRadius = UDim.new(0, 6)

local hud = Instance.new("Frame", main)
hud.Position = UDim2.fromOffset(12, 46) hud.Size = UDim2.new(1, -24, 0, 24) hud.BackgroundColor3 = Color3.fromRGB(26, 28, 34)
Instance.new("UICorner", hud).CornerRadius = UDim.new(0, 7)
local hudText = Instance.new("TextLabel", hud)
hudText.Size = UDim2.fromScale(1, 1) hudText.BackgroundTransparency = 1 hudText.Font = Enum.Font.GothamMedium
hudText.TextSize = 11 hudText.TextColor3 = Color3.fromRGB(225, 228, 235) hudText.Text = "Người: 0 | Địch: 0 | Bot: 0"

local grid = Instance.new("Frame", main)
grid.Position = UDim2.fromOffset(12, 76) grid.Size = UDim2.new(1, -24, 0, 132) grid.BackgroundTransparency = 1

local function makeSwitch(parent, x, y, txt, get, set)
	local card = Instance.new("TextButton", parent)
	card.Position = UDim2.fromOffset(x, y) card.Size = UDim2.fromOffset(218, 24)
	card.BackgroundColor3 = Color3.fromRGB(30, 32, 38) card.Text = "" card.AutoButtonColor = false
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
	local lb = Instance.new("TextLabel", card)
	lb.Position = UDim2.fromOffset(8, 0) lb.Size = UDim2.new(1, -46, 1, 0) lb.BackgroundTransparency = 1
	lb.Text = txt lb.TextXAlignment = Enum.TextXAlignment.Left lb.TextColor3 = Color3.fromRGB(220, 222, 228)
	lb.Font = Enum.Font.GothamMedium lb.TextSize = 10
	local sw = Instance.new("Frame", card)
	sw.AnchorPoint = Vector2.new(1, 0.5) sw.Position = UDim2.new(1, -6, 0.5, 0) sw.Size = UDim2.fromOffset(34, 16)
	sw.BackgroundColor3 = Color3.fromRGB(48, 52, 60) Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
	local kn = Instance.new("Frame", sw)
	kn.Size = UDim2.fromOffset(12, 12) kn.Position = UDim2.fromOffset(2, 2) kn.BackgroundColor3 = Color3.fromRGB(210, 215, 220)
	Instance.new("UICorner", kn).CornerRadius = UDim.new(1, 0)
	local function rf()
		local v = get()
		T:Create(sw, TweenInfo.new(0.15), { BackgroundColor3 = v and Color3.fromRGB(95, 165, 125) or Color3.fromRGB(48, 52, 60) }):Play()
		T:Create(kn, TweenInfo.new(0.15), { Position = v and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2) }):Play()
	end
	bindClick(card, function() set(not get()) rf() end)
	rf()
end

makeSwitch(grid, 0, 0, "ESP Địch", function() return CFG.ESP end, function(v) CFG.ESP = v end)
makeSwitch(grid, 0, 26, "ESP Bot", function() return CFG.BOT end, function(v) CFG.BOT = v end)
makeSwitch(grid, 0, 52, "Khung xương", function() return CFG.SKEL end, function(v) CFG.SKEL = v end)
makeSwitch(grid, 0, 78, "Vòng đầu", function() return CFG.HEAD_CIRCLE end, function(v) CFG.HEAD_CIRCLE = v end)
makeSwitch(grid, 0, 104, "Đường chỉ", function() return CFG.SNAP end, function(v) CFG.SNAP = v end)
makeSwitch(grid, 228, 0, "Thanh máu", function() return CFG.HPBAR end, function(v) CFG.HPBAR = v end)
makeSwitch(grid, 228, 26, "Aimbot", function() return CFG.AIM end, function(v) CFG.AIM = v updFov() end)
makeSwitch(grid, 228, 52, "Bắn là ghim", function() return CFG.FIRE_AIM end, function(v) CFG.FIRE_AIM = v end)
makeSwitch(grid, 228, 78, "Chống tường", function() return CFG.WALL end, function(v) CFG.WALL = v end)
makeSwitch(grid, 228, 104, "Chống giật", function() return CFG.NO_REC end, function(v) CFG.NO_REC = v if v then applyNoRec() else restoreR() end end)

local extra = Instance.new("Frame", main)
extra.Position = UDim2.fromOffset(12, 212) extra.Size = UDim2.new(1, -24, 0, 24) extra.BackgroundTransparency = 1
local aimHead = Instance.new("TextButton", extra)
aimHead.Size = UDim2.fromOffset(110, 22) aimHead.BackgroundColor3 = Color3.fromRGB(42, 48, 58)
aimHead.Text = "Mục tiêu: Đầu" aimHead.TextColor3 = Color3.fromRGB(220, 225, 235)
aimHead.Font = Enum.Font.GothamMedium aimHead.TextSize = 10 Instance.new("UICorner", aimHead).CornerRadius = UDim.new(0, 6)
bindClick(aimHead, function() CFG.HEAD = not CFG.HEAD aimHead.Text = "Mục tiêu: " .. (CFG.HEAD and "Đầu" or "Thân") end)

local holdAim = Instance.new("TextButton", extra)
holdAim.Position = UDim2.fromOffset(116, 0) holdAim.Size = UDim2.fromOffset(115, 22) holdAim.BackgroundColor3 = Color3.fromRGB(44, 62, 88)
holdAim.Text = "GIỮ ĐỂ NGẮM" holdAim.TextColor3 = Color3.fromRGB(225, 235, 245) holdAim.Font = Enum.Font.GothamBold holdAim.TextSize = 10
Instance.new("UICorner", holdAim).CornerRadius = UDim.new(0, 6)
holdAim.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then aiming = true end end)
holdAim.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then aiming = false end end)

local spdBtn = Instance.new("TextButton", extra)
spdBtn.AnchorPoint = Vector2.new(1, 0) spdBtn.Position = UDim2.new(1, 0, 0, 0) spdBtn.Size = UDim2.fromOffset(102, 22)
spdBtn.BackgroundColor3 = Color3.fromRGB(38, 42, 48) spdBtn.Text = "Tốc độ: Tắt" spdBtn.TextColor3 = Color3.fromRGB(220, 225, 235)
spdBtn.Font = Enum.Font.GothamMedium spdBtn.TextSize = 10 Instance.new("UICorner", spdBtn).CornerRadius = UDim.new(0, 6)
bindClick(spdBtn, function()
	CFG.SPEED = not CFG.SPEED
	spdBtn.Text = "Tốc độ: " .. (CFG.SPEED and "Bật" or "Tắt")
	spdBtn.BackgroundColor3 = CFG.SPEED and Color3.fromRGB(60, 110, 80) or Color3.fromRGB(38, 42, 48)
end)

local function makeSlider(parent, x, y, w, txt, min, max, init, fmt, set)
	local holder = Instance.new("Frame", parent)
	holder.Position = UDim2.fromOffset(x, y) holder.Size = UDim2.fromOffset(w, 34) holder.BackgroundTransparency = 1
	local lbl = Instance.new("TextLabel", holder)
	lbl.Size = UDim2.new(1, -46, 0, 14) lbl.BackgroundTransparency = 1 lbl.Text = txt
	lbl.TextColor3 = Color3.fromRGB(170, 175, 185) lbl.Font = Enum.Font.Gotham lbl.TextSize = 9 lbl.TextXAlignment = Enum.TextXAlignment.Left
	local val = Instance.new("TextLabel", holder)
	val.Position = UDim2.new(1, -42, 0, 0) val.Size = UDim2.fromOffset(42, 14) val.BackgroundColor3 = Color3.fromRGB(28, 30, 36)
	val.TextColor3 = Color3.fromRGB(230, 230, 230) val.Font = Enum.Font.GothamMedium val.TextSize = 9 val.Text = fmt(init)
	Instance.new("UICorner", val).CornerRadius = UDim.new(0, 4)
	local tr = Instance.new("TextButton", holder)
	tr.Position = UDim2.fromOffset(0, 22) tr.Size = UDim2.new(1, 0, 0, 10) tr.BackgroundColor3 = Color3.fromRGB(48, 52, 60) tr.Text = "" tr.AutoButtonColor = false
	local r0 = (init - min) / (max - min)
	local fill = Instance.new("Frame", tr) fill.Size = UDim2.new(r0, 0, 0, 3) fill.Position = UDim2.fromOffset(0, 3) fill.BackgroundColor3 = Color3.fromRGB(130, 195, 155)
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local kn = Instance.new("Frame", tr) kn.AnchorPoint = Vector2.new(0.5, 0.5) kn.Position = UDim2.new(r0, 0, 0.5, 0) kn.Size = UDim2.fromOffset(10, 10) kn.BackgroundColor3 = Color3.fromRGB(130, 195, 155)
	Instance.new("UICorner", kn).CornerRadius = UDim.new(1, 0)
	local dragS = false
	local function apply(px)
		local p = math.clamp((px - tr.AbsolutePosition.X) / math.max(tr.AbsoluteSize.X, 1), 0, 1)
		local v = min + (max - min) * p
		fill.Size = UDim2.new(p, 0, 0, 3) kn.Position = UDim2.new(p, 0, 0.5, 0) val.Text = fmt(v) set(v)
	end
	tr.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragS = true apply(i.Position.X) end end)
	U.InputChanged:Connect(function(i) if dragS and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then apply(i.Position.X) end end)
	U.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragS = false end end)
end

makeSlider(main, 12, 244, 210, "Tầm FOV", 20, 500, CFG.FOV, function(v) return tostring(math.floor(v)) end, function(v) CFG.FOV = math.floor(v) updFov() end)
makeSlider(main, 258, 244, 210, "Tầm ESP", 100, 1500, CFG.MAXD, function(v) return tostring(math.floor(v)) end, function(v) CFG.MAXD = math.floor(v) end)
makeSlider(main, 12, 282, 210, "Độ mượt Aim", 0.05, 0.50, CFG.SMOOTH, function(v) return string.format("%.2f", v) end, function(v) CFG.SMOOTH = v end)
makeSlider(main, 258, 282, 210, "Tốc độ chạy", 16, 150, CFG.SPD_VAL, function(v) return tostring(math.floor(v)) end, function(v) CFG.SPD_VAL = math.floor(v) end)

local kBtn = Instance.new("TextButton", gui)
kBtn.Name = "K_Toggle" kBtn.Size = UDim2.fromOffset(44, 44) kBtn.Position = UDim2.new(1, -64, 0.42, 0)
kBtn.BackgroundColor3 = Color3.fromRGB(24, 26, 31) kBtn.Text = "K" kBtn.TextColor3 = Color3.fromRGB(170, 220, 185)
kBtn.Font = Enum.Font.GothamBlack kBtn.TextSize = 18 kBtn.ZIndex = 30
Instance.new("UICorner", kBtn).CornerRadius = UDim.new(1, 0) Instance.new("UIStroke", kBtn).Color = Color3.fromRGB(120, 170, 140)
bindDrag(kBtn, kBtn, function() main.Visible = not main.Visible end)
bindClick(minB, function() main.Visible = false end)
bindClick(closeB, function() main.Visible = false end)

task.spawn(function() while gui.Parent do task.wait(0.4) hudText.Text = "Người: " .. counts.total .. " | Địch: " .. counts.enemy .. " | Bot: " .. counts.bot .. " | Team: " .. tostring(myTeam()) end end)
task.spawn(function() while gui.Parent do task.wait(5) if CFG.ESP and CFG.BOT then scanBots() end if CFG.NO_REC then applyNoRec() end end end)
U.InputBegan:Connect(function(i, pr) if pr then return end if i.KeyCode == Enum.KeyCode.E then aiming = true end if i.KeyCode == Enum.KeyCode.RightShift then main.Visible = not main.Visible end end)
U.InputEnded:Connect(function(i) if i.KeyCode == Enum.KeyCode.E then aiming = false end end)
task.delay(2, applyNoRec)
print("[Kaizo Hub] Loaded OK | TeamId=" .. tostring(myTeam()))
