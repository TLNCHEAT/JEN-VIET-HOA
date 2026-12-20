local P = game:GetService("Players")
local R = game:GetService("RunService")
local W = game:GetService("Workspace")
local U = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local LP = P.LocalPlayer

local CFG = {
	ESP = true, BOT = true, SKEL = true, HEAD_CIRCLE = true, SNAP = false, HPBAR = true,
	AIM = false, FIRE_AIM = false, AUTO_AIM = false, WALL = false, NO_REC = false, HEAD = true,
	AIM_BOT = false, IGNORE_MOVING = true, SPEED = false, SPD_VAL = 45,
	FOV = 450, MAXD = 1500, SMOOTH = 0.35
}
local aiming, snapUntil, burstPos, locked = false, 0, nil, nil

local function getTeam(p)
	if not p then return nil end
	local c = p.Character
	if c then
		local t = c:GetAttribute("TeamId") or c:GetAttribute("Team")
		if t ~= nil then return t end
	end
	return p:GetAttribute("TeamId") or p:GetAttribute("Team") or (p.Team and p.Team.Name)
end
local function myTeam() return getTeam(LP) end
local function isEnemy(p)
	if not p or p == LP then return false end
	local a, b = myTeam(), getTeam(p)
	return (a == nil or b == nil) or tostring(a) ~= tostring(b)
end
local function hum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function alive(c) local h = hum(c) return h and h.Health > 0 end

local function getPart(ch, wall)
	local nm = CFG.HEAD and {"Head", "UpperTorso", "Torso", "HumanoidRootPart"} or {"UpperTorso", "Torso", "HumanoidRootPart", "Head"}
	for _, n in ipairs(nm) do
		local p = ch:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			if not wall then return p end
			local cam = W.CurrentCamera
			if cam then
				local q = RaycastParams.new()
				q.FilterType = Enum.RaycastFilterType.Exclude
				q.FilterDescendantsInstances = {ch, LP.Character}
				local r = W:Raycast(cam.CFrame.Position, p.Position - cam.CFrame.Position, q)
				if not r or r.Instance.Transparency >= 0.9 then return p end
			end
		end
	end
end

for _, n in ipairs({"DZ_FOV", "KAIZO_GUI"}) do
	local o = LP.PlayerGui:FindFirstChild(n); if o then o:Destroy() end
end
local fg = Instance.new("ScreenGui", LP:WaitForChild("PlayerGui"))
fg.Name = "DZ_FOV"; fg.IgnoreGuiInset = true; fg.ResetOnSpawn = false; fg.DisplayOrder = 5
local ring = Instance.new("Frame", fg)
ring.BackgroundTransparency = 1; ring.AnchorPoint = Vector2.new(.5, .5); ring.Position = UDim2.fromScale(.5, .5)
ring.Size = UDim2.new(0, CFG.FOV, 0, CFG.FOV); ring.Visible = false
Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
local stk = Instance.new("UIStroke", ring); stk.Color = Color3.new(1, 1, 1); stk.Thickness = 1.5; stk.Transparency = .35
local function updFov() ring.Size = UDim2.new(0, CFG.FOV, 0, CFG.FOV); ring.Visible = CFG.AIM end
local bots, E = {}, {}
local counts = {enemy = 0, bot = 0, total = 0, team = nil}
local D = Drawing
local useD, rectType = false, "Square"
if D and D.new then
	local ok, t = pcall(function() return D.new("Square") end)
	if ok and t then pcall(function() t:Remove() end); useD = true
	else
		local ok2, t2 = pcall(function() return D.new("Rectangle") end)
		if ok2 and t2 then pcall(function() t2:Remove() end); useD, rectType = true, "Rectangle" end
	end
end

local function scanBots()
	local t, pc = {}, {}
	for _, p in ipairs(P:GetPlayers()) do if p.Character then pc[p.Character] = true end end
	for _, o in ipairs(W:GetChildren()) do
		if o:IsA("Model") and not pc[o] and o:FindFirstChild("HumanoidRootPart") then
			local h = o:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then table.insert(t, o) end
		end
	end
	bots = t
end
scanBots()
task.spawn(function() while true do task.wait(6) if CFG.ESP and CFG.BOT then pcall(scanBots) end end end)

local function getBones(ch)
	local B, h = {}, ch:FindFirstChild("Head")
	local ut, lt = ch:FindFirstChild("UpperTorso"), ch:FindFirstChild("LowerTorso")
	if ut and lt then
		if h then table.insert(B, {h, ut}) end; table.insert(B, {ut, lt})
		for _, n in ipairs({"LeftUpperLeg", "RightUpperLeg"}) do local x = ch:FindFirstChild(n); if x then table.insert(B, {lt, x}) end end
		for _, n in ipairs({"LeftUpperArm", "RightUpperArm"}) do local x = ch:FindFirstChild(n); if x then table.insert(B, {ut, x}) end end
	else
		local t = ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
		if h and t then table.insert(B, {h, t}) end
		for _, n in ipairs({"Left Arm", "Right Arm", "Left Leg", "Right Leg"}) do local x = ch:FindFirstChild(n); if x and t then table.insert(B, {t, x}) end end
	end
	return B
end

local function mkFF(ch, col, isBot)
	local o = {bot = isBot, ch = ch, C = {}, B = {}, hpBg = D.new(rectType), hpFill = D.new(rectType), head = D.new("Circle"), snap = D.new("Line"), name = D.new("Text"), dist = D.new("Text")}
	o.hd, o.rt, o.bones = ch:FindFirstChild("Head"), ch:FindFirstChild("HumanoidRootPart"), getBones(ch)
	for i = 1, 8 do local l = D.new("Line"); l.Color = col; l.Thickness = 2; l.Transparency = .05; table.insert(o.C, l) end
	for i = 1, 6 do local l = D.new("Line"); l.Color = col; l.Thickness = 1.5; l.Transparency = .15; table.insert(o.B, l) end
	o.hpBg.Color = Color3.new(0, 0, 0); o.hpBg.Filled = true; o.hpBg.Transparency = .7; o.hpFill.Filled = true
	o.head.Color = col; o.head.Thickness = 1.8; o.head.Filled = false
	o.snap.Color = col; o.snap.Thickness = 1.2
	o.name.Color = col; o.name.Size = 13; o.name.Outline = true; o.name.Center = true
	o.dist.Color = Color3.fromRGB(255, 235, 130); o.dist.Size = 11; o.dist.Outline = true; o.dist.Center = true
	return o
end

local function hideFF(o)
	for _, l in ipairs(o.C) do l.Visible = false end; for _, l in ipairs(o.B) do l.Visible = false end
	o.hpBg.Visible = false; o.hpFill.Visible = false; o.head.Visible = false; o.snap.Visible = false; o.name.Visible = false; o.dist.Visible = false
end
local function delFF(o)
	pcall(function()
		for _, l in ipairs(o.C) do l:Remove() end; for _, l in ipairs(o.B) do l:Remove() end
		o.hpBg:Remove(); o.hpFill:Remove(); o.head:Remove(); o.snap:Remove(); o.name:Remove(); o.dist:Remove()
	end)
end

local function updFF(ch, o, cam, mp)
	o.rt = o.rt and o.rt.Parent and o.rt or ch:FindFirstChild("HumanoidRootPart")
	local hh = hum(ch); if not o.rt or not hh then hideFF(o) return end
	local d = (o.rt.Position - mp).Magnitude; if d > CFG.MAXD then hideFF(o) return end
	local top, topOn = cam:WorldToScreenPoint(o.rt.Position + Vector3.new(0, 2.8, 0))
	local botP, botOn = cam:WorldToScreenPoint(o.rt.Position - Vector3.new(0, 3.2, 0))
	if not (topOn and botOn) or top.Z <= 0 then hideFF(o) return end
	local H = math.clamp(botP.Y - top.Y, 18, 500); local Wd = H * 0.56
	local cx, minY, maxY = top.X, top.Y, top.Y + H; local minX, maxX = cx - Wd / 2, cx + Wd / 2
	local cl = math.clamp(math.min(Wd, H) * .24, 4, 18); local C = o.C
	C[1].From, C[1].To = Vector2.new(minX, minY), Vector2.new(minX + cl, minY)
	C[2].From, C[2].To = Vector2.new(minX, minY), Vector2.new(minX, minY + cl)
	C[3].From, C[3].To = Vector2.new(maxX - cl, minY), Vector2.new(maxX, minY)
	C[4].From, C[4].To = Vector2.new(maxX, minY), Vector2.new(maxX, minY + cl)
	C[5].From, C[5].To = Vector2.new(minX, maxY), Vector2.new(minX + cl, maxY)
	C[6].From, C[6].To = Vector2.new(minX, maxY - cl), Vector2.new(minX, maxY)
	C[7].From, C[7].To = Vector2.new(maxX - cl, maxY), Vector2.new(maxX, maxY)
	C[8].From, C[8].To = Vector2.new(maxX, maxY - cl), Vector2.new(maxX, maxY)
	for i = 1, 8 do C[i].Visible = true end
	local pc = hh.MaxHealth > 0 and math.clamp(hh.Health / hh.MaxHealth, 0, 1) or 0
	o.hpBg.Position, o.hpBg.Size, o.hpBg.Visible = Vector2.new(minX - 6, minY), Vector2.new(4, H), CFG.HPBAR
	o.hpFill.Position, o.hpFill.Size = Vector2.new(minX - 6, minY + H * (1 - pc)), Vector2.new(4, H * pc)
	o.hpFill.Color, o.hpFill.Visible = Color3.fromHSV(.33 * pc, 1, 1), CFG.HPBAR
	local hd = ch:FindFirstChild("Head")
	if CFG.HEAD_CIRCLE and hd then
		local hp, hon = cam:WorldToScreenPoint(hd.Position)
		o.head.Position, o.head.Radius, o.head.Visible = Vector2.new(hp.X, hp.Y), math.clamp(H * .11, 6, 24), hon
	else o.head.Visible = false end
	for i = 1, #o.B do
		local b = o.bones[i]
		if CFG.SKEL and b and b[1].Parent and b[2].Parent then
			local ap, aon = cam:WorldToScreenPoint(b[1].Position); local bp, bon = cam:WorldToScreenPoint(b[2].Position)
			o.B[i].From, o.B[i].To, o.B[i].Visible = Vector2.new(ap.X, ap.Y), Vector2.new(bp.X, bp.Y), (aon and bon)
		else o.B[i].Visible = false end
	end
	local vp = cam.ViewportSize
	o.snap.From, o.snap.To, o.snap.Visible = Vector2.new(vp.X / 2, vp.Y), Vector2.new(cx, maxY), CFG.SNAP
	o.name.Position, o.name.Text, o.name.Visible = Vector2.new(cx, minY - 18), (o.bot and "[BOT] " or "") .. ch.Name .. " · " .. math.floor(hh.Health) .. "HP", true
	o.dist.Position, o.dist.Text, o.dist.Visible = Vector2.new(cx, maxY + 4), math.floor(d / 3.14) .. "m", true
end

if useD then
	P.PlayerRemoving:Connect(function(plr) if plr.Character and E[plr.Character] then delFF(E[plr.Character]); E[plr.Character] = nil end end)
	R:BindToRenderStep("DZ_ESP", Enum.RenderPriority.Last.Value + 3, function()
		local cam = W.CurrentCamera; if not cam then return end
		local mc = LP.Character; local mr = mc and mc:FindFirstChild("HumanoidRootPart")
		local mp = mr and mr.Position or cam.CFrame.Position; counts.team = myTeam()
		if not CFG.ESP then for _, o in pairs(E) do hideFF(o) end; counts.enemy, counts.bot, counts.total = 0, 0, 0 return end
		local en, bc, tot, seen = 0, 0, 0, {}
		for _, p in ipairs(P:GetPlayers()) do
			if p ~= LP and p.Character and alive(p.Character) then
				tot += 1
				if isEnemy(p) then
					en += 1; local ch = p.Character; seen[ch] = true
					if not E[ch] then E[ch] = mkFF(ch, Color3.fromRGB(255, 65, 65), false) end
					updFF(ch, E[ch], cam, mp)
				elseif E[p.Character] then hideFF(E[p.Character]) end
			end
		end
		if CFG.BOT then
			for _, b in ipairs(bots) do
				if b.Parent and alive(b) then
					bc += 1; seen[b] = true
					if not E[b] then E[b] = mkFF(b, Color3.fromRGB(255, 190, 0), true) end
					updFF(b, E[b], cam, mp)
				end
			end
		end
		counts.enemy, counts.bot, counts.total = en, bc, tot
		for ch, o in pairs(E) do if not seen[ch] then hideFF(o) end; if not ch.Parent or not alive(ch) then delFF(o); E[ch] = nil end end
	end)
end
