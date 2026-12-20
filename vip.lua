local P = game:GetService("Players")
local R = game:GetService("RunService")
local W = game:GetService("Workspace")
local U = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local LP = P.LocalPlayer

local CFG = {
	ESP = false, BOT = false, SKEL = false, HEAD_CIRCLE = false, SNAP = false, HPBAR = false,
	AIM = false, FIRE_AIM = false, AUTO_AIM = false, WALL = false, NO_REC = false, HEAD = true,
	AIM_BOT = false, IGNORE_MOVING = true, SPEED = false, SPD_VAL = 45,
	FOV = 450, MAXD = 1500, SMOOTH = 0.35
}

local aiming, snapUntil, burstPos, locked = false, 0, nil, nil
local D, useD, rectType = Drawing, false, "Square"
if D and D.new then
	local ok, t = pcall(function() return D.new("Square") end)
	if ok and t then pcall(function() t:Remove() end); useD = true
	else
		local ok2, t2 = pcall(function() return D.new("Rectangle") end)
		if ok2 and t2 then pcall(function() t2:Remove() end); useD, rectType = true, "Rectangle" end
	end
end

local function getTeam(p)
	if not p then return nil end
	local c = p.Character
	if c then
		local t = c:GetAttribute("TeamId"); if t ~= nil then return t end
		t = c:GetAttribute("Team"); if t ~= nil then return t end
	end
	local t = p:GetAttribute("TeamId"); if t ~= nil then return t end
	t = p:GetAttribute("Team"); if t ~= nil then return t end
	return p.Team and p.Team.Name or nil
end
local function myTeam() return getTeam(LP) end
local function isEnemy(p)
	if not p or p == LP then return false end
	local a, b = myTeam(), getTeam(p)
	return (a == nil or b == nil) or tostring(a) ~= tostring(b)
end
local function hum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function alive(c) local h = hum(c) return h and h.Health > 0 end

local FT = Enum.RaycastFilterType.Exclude
local function rayC(f, t, ch)
	local q = RaycastParams.new(); q.FilterType = FT
	local fi = {ch}; if LP.Character then table.insert(fi, LP.Character) end
	q.FilterDescendantsInstances = fi; pcall(function() q.RespectCanCollide = true end)
	local r = W:Raycast(f, t - f, q)
	return (not r) or (r.Instance and r.Instance.Transparency >= 0.9)
end
local function isVis(ch, pt)
	if not pt then return false end
	local c = W.CurrentCamera; if not c then return false end
	if rayC(c.CFrame.Position, pt.Position, ch) then return true end
	local lh = LP.Character and LP.Character:FindFirstChild("Head")
	return lh and rayC(lh.Position, pt.Position, ch) or false
end
local function getPart(ch, wall)
	local nm = CFG.HEAD and {"Head", "UpperTorso", "Torso", "HumanoidRootPart"} or {"UpperTorso", "Torso", "HumanoidRootPart", "Head"}
	for _, n in ipairs(nm) do
		local p = ch:FindFirstChild(n)
		if p and p:IsA("BasePart") and (not wall or isVis(ch, p)) then return p end
	end
end

for _, n in ipairs({"DZ_FOV", "KAIZO_GUI"}) do local o = LP.PlayerGui:FindFirstChild(n); if o then o:Destroy() end end
local fg = Instance.new("ScreenGui"); fg.Name = "DZ_FOV"; fg.IgnoreGuiInset = true; fg.ResetOnSpawn = false; fg.DisplayOrder = 5; fg.Parent = LP:WaitForChild("PlayerGui")
local ring = Instance.new("Frame", fg); ring.BackgroundTransparency = 1; ring.AnchorPoint = Vector2.new(.5, .5); ring.Position = UDim2.fromScale(.5, .5); ring.Size = UDim2.new(0, CFG.FOV, 0, CFG.FOV); ring.Visible = false
Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
local stk = Instance.new("UIStroke", ring); stk.Color = Color3.fromRGB(255, 255, 255); stk.Thickness = 1.5; stk.Transparency = .35
local function updFov() ring.Size = UDim2.new(0, CFG.FOV, 0, CFG.FOV); ring.Visible = CFG.AIM end
updFov()

local bots, E, counts = {}, {}, {enemy = 0, bot = 0, total = 0, team = nil}
local function scanBots()
	local t, pc, n = {}, {}, 0
	for _, p in ipairs(P:GetPlayers()) do if p.Character then pc[p.Character] = true end end
	for _, o in ipairs(W:GetChildren()) do
		if o:IsA("Model") and not pc[o] and o:FindFirstChild("HumanoidRootPart") and alive(o) then
			n += 1; t[n] = o; if n >= 50 then break end
		end
	end
	bots = t
end
scanBots()
task.spawn(function() while true do task.wait(6); if CFG.ESP and CFG.BOT then pcall(scanBots) end end end)

local function getBodyParts(ch)
	local list = {}
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 0.9 then
			local ok, anc = true, d.Parent
			while anc and anc ~= ch do
				if anc:IsA("Accessory") or anc:IsA("Accoutrement") or anc:IsA("Tool") then ok = false break end
				anc = anc.Parent
			end
			if ok then table.insert(list, d) end
		end
	end
	return list
end

local function calcScreenBox(ch, o, cam)
	local parts = o.parts
	if not parts or #parts == 0 or not parts[1].Parent then o.parts = getBodyParts(ch); parts = o.parts end
	if not parts or #parts == 0 then return nil end
	local minW, maxW = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in ipairs(parts) do
		if p.Parent then
			local cf, s = p.CFrame, p.Size * 0.5
			for _, sx in ipairs({-1, 1}) do for _, sy in ipairs({-1, 1}) do for _, sz in ipairs({-1, 1}) do
				local wp = cf * Vector3.new(sx * s.X, sy * s.Y, sz * s.Z)
				minW = Vector3.new(math.min(minW.X, wp.X), math.min(minW.Y, wp.Y), math.min(minW.Z, wp.Z))
				maxW = Vector3.new(math.max(maxW.X, wp.X), math.max(maxW.Y, wp.Y), math.max(maxW.Z, wp.Z))
			end end end
		end
	end
	if minW.X == math.huge then return nil end
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	for _, x in ipairs({minW.X, maxW.X}) do for _, y in ipairs({minW.Y, maxW.Y}) do for _, z in ipairs({minW.Z, maxW.Z}) do
		local sp = cam:WorldToScreenPoint(Vector3.new(x, y, z))
		if sp.Z <= 0 then return nil end
		minX, maxX = math.min(minX, sp.X), math.max(maxX, sp.X)
		minY, maxY = math.min(minY, sp.Y), math.max(maxY, sp.Y)
	end end end
	return minX, minY, maxX, maxY
end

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

local function stripNative(ch)
	for _, x in ipairs(ch:GetDescendants()) do
		if x:IsA("Highlight") and x.Name ~= "EH" and x.Name ~= "BEH" then x:Destroy() end
	end
end

if useD then
	local function mkFF(ch, col, isBot)
		local o = {bot = isBot, ch = ch, C = {}, B = {}, hpBg = D.new(rectType), hpFill = D.new(rectType), head = D.new("Circle"), snap = D.new("Line"), name = D.new("Text"), dist = D.new("Text")}
		o.hd, o.rt, o.parts, o.bones = ch:FindFirstChild("Head"), ch:FindFirstChild("HumanoidRootPart"), getBodyParts(ch), getBones(ch)
		for i = 1, 8 do local l = D.new("Line"); l.Color = col; l.Thickness = 2; l.Transparency = .05; table.insert(o.C, l) end
		for i = 1, 6 do local l = D.new("Line"); l.Color = col; l.Thickness = 1.5; l.Transparency = .15; table.insert(o.B, l) end
		o.hpBg.Color = Color3.fromRGB(0, 0, 0); o.hpBg.Filled = true; o.hpBg.Transparency = .7; o.hpFill.Filled = true
		o.head.Color = col; o.head.Thickness = 2; o.head.Filled = false
		o.snap.Color = col; o.snap.Thickness = 1
		o.name.Color = col; o.name.Size = 13; o.name.Outline = true; o.name.Center = true
		o.dist.Color = Color3.fromRGB(255, 255, 255); o.dist.Size = 11; o.dist.Outline = true; o.dist.Center = true
		return o
	end
	local function hide(o) for _, l in ipairs(o.C) do l.Visible = false end; for _, l in ipairs(o.B) do l.Visible = false end; o.hpBg.Visible = false; o.hpFill.Visible = false; o.head.Visible = false; o.snap.Visible = false; o.name.Visible = false; o.dist.Visible = false end
	local function del(o) pcall(function() for _, l in ipairs(o.C) do l:Remove() end; for _, l in ipairs(o.B) do l:Remove() end; o.hpBg:Remove(); o.hpFill:Remove(); o.head:Remove(); o.snap:Remove(); o.name:Remove(); o.dist:Remove() end) end
	local function upd(ch, o, cam, mp)
		if not o.rt or not o.rt.Parent then o.rt = ch:FindFirstChild("HumanoidRootPart") end; if not o.rt then hide(o) return end
		local d = (o.rt.Position - mp).Magnitude; if d > CFG.MAXD then hide(o) return end
		local minX, minY, maxX, maxY = calcScreenBox(ch, o, cam); if not minX then hide(o) return end
		local H, Wd = maxY - minY, maxX - minX; if H < 10 or Wd < 4 then hide(o) return end
		local cl, C = math.clamp(math.min(Wd, H) * .22, 3, 18), o.C
		C[1].From, C[1].To = Vector2.new(minX, minY), Vector2.new(minX + cl, minY)
		C[2].From, C[2].To = Vector2.new(minX, minY), Vector2.new(minX, minY + cl)
		C[3].From, C[3].To = Vector2.new(maxX - cl, minY), Vector2.new(maxX, minY)
		C[4].From, C[4].To = Vector2.new(maxX, minY), Vector2.new(maxX, minY + cl)
		C[5].From, C[5].To = Vector2.new(minX, maxY), Vector2.new(minX + cl, maxY)
		C[6].From, C[6].To = Vector2.new(minX, maxY - cl), Vector2.new(minX, maxY)
		C[7].From, C[7].To = Vector2.new(maxX - cl, maxY), Vector2.new(maxX, maxY)
		C[8].From, C[8].To = Vector2.new(maxX, maxY - cl), Vector2.new(maxX, maxY)
		for i = 1, 8 do C[i].Visible = true end
		local hh = hum(ch); local pc = (hh and hh.MaxHealth > 0) and math.clamp(hh.Health / hh.MaxHealth, 0, 1) or 0
		o.hpBg.Position, o.hpBg.Size, o.hpBg.Visible = Vector2.new(minX - 6, minY), Vector2.new(4, H), CFG.HPBAR
		o.hpFill.Position, o.hpFill.Size = Vector2.new(minX - 6, minY + H * (1 - pc)), Vector2.new(4, H * pc)
		o.hpFill.Color, o.hpFill.Visible = Color3.fromHSV(.33 * pc, 1, 1), CFG.HPBAR
		local hd2, hon2 = cam:WorldToScreenPoint(o.hd and o.hd.Position or o.rt.Position)
		if hon2 and CFG.HEAD_CIRCLE then o.head.Position, o.head.Radius, o.head.Visible = Vector2.new(hd2.X, hd2.Y), math.clamp(H * .11, 6, 26), true else o.head.Visible = false end
		for i = 1, #o.B do
			local b = (CFG.SKEL and o.bones) and o.bones[i]
			if b and b[1].Parent and b[2].Parent then
				local ap, aon = cam:WorldToScreenPoint(b[1].Position); local bp, bon = cam:WorldToScreenPoint(b[2].Position)
				o.B[i].From, o.B[i].To, o.B[i].Visible = Vector2.new(ap.X, ap.Y), Vector2.new(bp.X, bp.Y), (aon and bon)
			else o.B[i].Visible = false end
		end
		local vp = cam.ViewportSize
		o.snap.From, o.snap.To, o.snap.Visible = Vector2.new(vp.X / 2, vp.Y), Vector2.new((minX + maxX) / 2, maxY), CFG.SNAP
		o.name.Position, o.name.Text, o.name.Visible = Vector2.new((minX + maxX) / 2, minY - 18), (o.bot and "[BOT] " or "") .. ch.Name .. " [" .. (hh and math.floor(hh.Health) or 0) .. "HP]", true
		o.dist.Position, o.dist.Text, o.dist.Visible = Vector2.new((minX + maxX) / 2, maxY + 4), "[" .. math.floor(d / 3.14) .. "m]", true
	end
	P.PlayerRemoving:Connect(function(plr) if plr.Character and E[plr.Character] then del(E[plr.Character]); E[plr.Character] = nil end end)
	R:BindToRenderStep("DZ_ESP", Enum.RenderPriority.Last.Value + 3, function()
		local cam = W.CurrentCamera; if not cam then return end
		local mc = LP.Character; local mr = mc and mc:FindFirstChild("HumanoidRootPart"); local mp = mr and mr.Position or cam.CFrame.Position
		counts.team = myTeam()
		if not CFG.ESP then for _, o in pairs(E) do hide(o) end; counts.enemy, counts.bot, counts.total = 0, 0, 0 return end
		local en, bc, tot, seen = 0, 0, 0, {}
		for _, p in ipairs(P:GetPlayers()) do
			if p ~= LP and p.Character and alive(p.Character) then
				tot += 1
				if isEnemy(p) then en += 1; local ch = p.Character; seen[ch] = true; if not E[ch] then E[ch] = mkFF(ch, Color3.fromRGB(255, 60, 60), false) end; upd(ch, E[ch], cam, mp)
				else stripNative(p.Character); if E[p.Character] then hide(E[p.Character]) end end
			end
		end
		if CFG.BOT then for _, b in ipairs(bots) do if b.Parent and alive(b) then bc += 1; seen[b] = true; if not E[b] then E[b] = mkFF(b, Color3.fromRGB(255, 180, 0), true) end; upd(b, E[b], cam, mp) end end end
		counts.enemy, counts.bot, counts.total = en, bc, tot
		for ch, o in pairs(E) do if not seen[ch] then hide(o) end; if not ch.Parent or not alive(ch) then del(o); E[ch] = nil end end
	end)
else
	local function mk(ch, col, isBot)
		local h = Instance.new("Highlight", ch); h.Name = isBot and "BEH" or "EH"; h.FillColor, h.OutlineColor, h.FillTransparency, h.Adornee = col, col, .55, ch
		local b = Instance.new("BillboardGui", ch); b.Name = isBot and "BEB" or "EB"; b.Size = UDim2.new(0, 160, 0, 36); b.StudsOffset = Vector3.new(0, 3.4, 0); b.AlwaysOnTop = true; b.Adornee = ch
		local n = Instance.new("TextLabel", b); n.Size = UDim2.new(1, 0, 0, 18); n.BackgroundTransparency = 1; n.Text, n.TextColor3, n.Font, n.TextSize, n.TextStrokeTransparency = ch.Name, col, Enum.Font.GothamBold, 12, .3
		local hp = Instance.new("TextLabel", b); hp.Position = UDim2.new(0, 0, 0, 18); hp.Size = UDim2.new(1, 0, 0, 14); hp.BackgroundTransparency = 1; hp.TextColor3, hp.Font, hp.TextSize, hp.TextStrokeTransparency = Color3.new(1, 1, 1), Enum.Font.Gotham, 10, .3
		return {h = h, b = b, n = n, hp = hp, bot = isBot}
	end
	local function clr() for _, d in pairs(E) do if d.h then d.h:Destroy() end; if d.b then d.b:Destroy() end end; E = {} end
	R.Heartbeat:Connect(function()
		counts.team = myTeam()
		if not CFG.ESP then if next(E) then clr() end; counts.enemy, counts.bot, counts.total = 0, 0, 0 return end
		local mc = LP.Character; local mr = mc and mc:FindFirstChild("HumanoidRootPart"); local mp = mr and mr.Position or (W.CurrentCamera and W.CurrentCamera.CFrame.Position or Vector3.zero)
		local en, bc, tot = 0, 0, 0
		for _, p in ipairs(P:GetPlayers()) do
			if p ~= LP and p.Character and alive(p.Character) then
				tot += 1
				if isEnemy(p) then
					en += 1; local ch = p.Character; if not E[ch] then E[ch] = mk(ch, Color3.fromRGB(255, 60, 60), false) end
					local d = E[ch]; d.b.Enabled, d.n.Text = true, p.Name; local h, rt = hum(ch), ch:FindFirstChild("HumanoidRootPart")
					d.hp.Text = math.floor(h.Health) .. "HP | " .. math.floor((rt and (rt.Position - mp).Magnitude or 0) / 3.14) .. "m"
				else stripNative(p.Character); if E[p.Character] then E[p.Character].h:Destroy(); E[p.Character].b:Destroy(); E[p.Character] = nil end end
			end
		end
		if CFG.BOT then for _, b in ipairs(bots) do if b.Parent and alive(b) then bc += 1; if not E[b] then E[b] = mk(b, Color3.fromRGB(255, 180, 0), true) end; local d = E[b]; d.n.Text = "[BOT] " .. b.Name; local h, rt = hum(b), b:FindFirstChild("HumanoidRootPart"); d.hp.Text = math.floor(h.Health) .. "HP | " .. math.floor((rt and (rt.Position - mp).Magnitude or 0) / 3.14) .. "m" end end end
		counts.enemy, counts.bot, counts.total = en, bc, tot
	end)
end
local function botAllowed(b)
	if not CFG.AIM_BOT then return false end
	if CFG.IGNORE_MOVING then
		if b.Name:lower():find("runner") then return false end
		local rt = b:FindFirstChild("HumanoidRootPart")
		if rt and rt.AssemblyLinearVelocity and rt.AssemblyLinearVelocity.Magnitude > 2.5 then return false end
	end
	return true
end
local function findTarget(ignoreFov)
	local cam = W.CurrentCamera; if not cam then return nil end
	local sc, rad = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2), ignoreFov and 99999 or (CFG.FOV / 2)
	local best, bd = nil, nil
	local function cc(ch)
		if not alive(ch) then return end; local pt = getPart(ch, CFG.WALL); if not pt then return end
		local s, on = cam:WorldToScreenPoint(pt.Position); if not on then return end
		local dd = (Vector2.new(s.X, s.Y) - sc).Magnitude; if dd <= rad and (not bd or dd < bd) then best, bd = ch, dd end
	end
	for _, p in ipairs(P:GetPlayers()) do if p ~= LP and isEnemy(p) and p.Character then cc(p.Character) end end
	if CFG.AIM_BOT then for _, b in ipairs(bots) do if b.Parent and botAllowed(b) then cc(b) end end end
	return best
end
local function lockPart(ch) return getPart(ch, CFG.WALL) or getPart(ch, false) end
local function setCam(pos, alpha)
	local cam = W.CurrentCamera; if not pos or not cam then return end
	local want = CFrame.lookAt(cam.CFrame.Position, pos)
	cam.CFrame = (alpha >= 1) and want or cam.CFrame:Lerp(want, math.clamp(alpha, .05, 1))
end
local function triggerFire()
	snapUntil = tick() + .35; if not CFG.AIM or not CFG.FIRE_AIM then return end
	pcall(function()
		local t = findTarget(true) or findTarget(false); if not t then burstPos, locked = nil, nil return end
		local pt = lockPart(t); if not pt then burstPos, locked = nil, nil return end
		locked, burstPos = t, pt.Position; setCam(burstPos, 1)
	end)
end
if getrawmetatable and setreadonly and newcclosure then
	pcall(function()
		local mt = getrawmetatable(game); local old = mt.__namecall; setreadonly(mt, false)
		mt.__namecall = newcclosure(function(self, ...)
			if getnamecallmethod() == "FireServer" and typeof(self) == "Instance" and self.Name == "WeaponFire" then pcall(triggerFire) end
			return old(self, ...)
		end); setreadonly(mt, true)
	end)
end
U.InputBegan:Connect(function(i, pr) if not pr and i.UserInputType == Enum.UserInputType.MouseButton1 then triggerFire() end end)

pcall(function() R:UnbindFromRenderStep("DZ_CAM") end)
R:BindToRenderStep("DZ_CAM", Enum.RenderPriority.Last.Value + 2, function()
	local cam, mc = W.CurrentCamera, LP.Character; if not cam or not mc or not alive(mc) then return end
	if CFG.AIM and CFG.FIRE_AIM and tick() < snapUntil and burstPos then setCam(burstPos, 1) return end
	if tick() >= snapUntil then burstPos, locked = nil, nil end
	if not CFG.AIM or not (aiming or CFG.AUTO_AIM) then return end
	local t = findTarget(false); local pt = t and lockPart(t); if pt then setCam(pt.Position, CFG.AUTO_AIM and 1 or CFG.SMOOTH) end
end)

local oldWS
R.Heartbeat:Connect(function()
	local h = hum(LP.Character); if not h then return end
	if CFG.SPEED then oldWS = oldWS or h.WalkSpeed; h.WalkSpeed = CFG.SPD_VAL elseif oldWS then h.WalkSpeed = oldWS; oldWS = nil end
end)

local orig = {}
local function zeroR(t, seen, force)
	if type(t) ~= "table" or seen[t] then return end; seen[t] = true; orig[t] = orig[t] or {}
	for k, v in pairs(t) do
		local kl = tostring(k):lower()
		local z = force or kl:find("recoil") or kl:find("kick") or kl:find("spread") or kl:find("climb") or kl:find("shake") or kl:find("sway") or kl:find("pattern")
		if type(v) == "number" and z then orig[t][k] = orig[t][k] or v; t[k] = 0
		elseif typeof(v) == "Vector2" and z then orig[t][k] = orig[t][k] or v; t[k] = Vector2.zero
		elseif typeof(v) == "Vector3" and z then orig[t][k] = orig[t][k] or v; t[k] = Vector3.zero
		elseif type(v) == "table" then zeroR(v, seen, z) end
	end
end
local function restoreR() for t, st in pairs(orig) do for k, v in pairs(st) do pcall(function() t[k] = v end) end end end
local function applyNoRec()
	if not CFG.NO_REC then return end
	for _, n in ipairs({"RecoilPatterns", "WeaponStats", "WeaponConfig", "CameraConfig", "CameraClientService", "WeaponClientService"}) do
		local d = RS:FindFirstChild(n, true)
		if d and d:IsA("ModuleScript") then pcall(function() local m = require(d); if type(m) == "table" then zeroR(m, {}, false) end end) end
	end
end
task.spawn(function() while true do task.wait(3); if CFG.NO_REC then pcall(applyNoRec) end end end)

local function tap(btn, fn) local last = 0; btn.Activated:Connect(function() if tick() - last >= .2 then last = tick(); pcall(fn) end end) end
local activeDrag
local function dragOnly(handle, obj) handle.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then activeDrag = {obj = obj, ds = i.Position, sp = obj.Position, mv = false} end end) end
U.InputChanged:Connect(function(i) if activeDrag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then local d = i.Position - activeDrag.ds; if math.abs(d.X) > 6 or math.abs(d.Y) > 6 then activeDrag.mv = true end; if activeDrag.mv then activeDrag.obj.Position = UDim2.new(activeDrag.sp.X.Scale, activeDrag.sp.X.Offset + d.X, activeDrag.sp.Y.Scale, activeDrag.sp.Y.Offset + d.Y) end end end)
U.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then activeDrag = nil end end)

local gui = Instance.new("ScreenGui"); gui.Name = "KAIZO_GUI"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 20; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; gui.Parent = LP:WaitForChild("PlayerGui")
local main = Instance.new("Frame", gui); main.Name = "Main"; main.AnchorPoint = Vector2.new(.5, .5); main.Position = UDim2.fromScale(.5, .5); main.Size = UDim2.new(0, 480, 0, 368); main.BackgroundColor3 = Color3.fromRGB(20, 21, 25); main.BorderSizePixel = 0; Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
local mSt = Instance.new("UIStroke", main); mSt.Color = Color3.fromRGB(55, 58, 66); mSt.Thickness = 1
local top = Instance.new("Frame", main); top.Size = UDim2.new(1, 0, 0, 38); top.BackgroundColor3 = Color3.fromRGB(16, 17, 21); top.BorderSizePixel = 0; top.Active = true; Instance.new("UICorner", top).CornerRadius = UDim.new(0, 12)
local title = Instance.new("TextLabel", top); title.Position = UDim2.new(0, 14, 0, 5); title.Size = UDim2.new(0, 240, 0, 16); title.BackgroundTransparency = 1; title.Text = "Kaizo Hub · FF ESP"; title.TextXAlignment = Enum.TextXAlignment.Left; title.TextColor3 = Color3.fromRGB(240, 240, 240); title.Font = Enum.Font.GothamBold; title.TextSize = 13
local minB = Instance.new("TextButton", top); minB.AnchorPoint = Vector2.new(1, 0); minB.Position = UDim2.new(1, -36, 0, 7); minB.Size = UDim2.new(0, 24, 0, 24); minB.BackgroundColor3 = Color3.fromRGB(36, 38, 44); minB.Text = "-"; minB.TextColor3 = Color3.fromRGB(220, 220, 220); minB.Font = Enum.Font.GothamBold; minB.TextSize = 16; Instance.new("UICorner", minB).CornerRadius = UDim.new(0, 6)
local closeB = Instance.new("TextButton", top); closeB.AnchorPoint = Vector2.new(1, 0); closeB.Position = UDim2.new(1, -8, 0, 7); closeB.Size = UDim2.new(0, 24, 0, 24); closeB.BackgroundColor3 = Color3.fromRGB(70, 36, 36); closeB.Text = "X"; closeB.TextColor3 = Color3.fromRGB(240, 210, 210); closeB.Font = Enum.Font.GothamBold; closeB.TextSize = 12; Instance.new("UICorner", closeB).CornerRadius = UDim.new(0, 6)
dragOnly(top, main); tap(minB, function() main.Visible = false end); tap(closeB, function() main.Visible = false end)

local hud = Instance.new("Frame", main); hud.Position = UDim2.new(0, 12, 0, 46); hud.Size = UDim2.new(1, -24, 0, 24); hud.BackgroundColor3 = Color3.fromRGB(26, 28, 34); Instance.new("UICorner", hud).CornerRadius = UDim.new(0, 7)
local hudText = Instance.new("TextLabel", hud); hudText.Size = UDim2.new(1, 0, 1, 0); hudText.BackgroundTransparency = 1; hudText.Font = Enum.Font.GothamBold; hudText.TextSize = 11; hudText.TextColor3 = Color3.fromRGB(225, 228, 235); hudText.Text = "Người: 0 | Địch: 0 | Bot: 0"

local grid = Instance.new("Frame", main); grid.Position = UDim2.new(0, 12, 0, 76); grid.Size = UDim2.new(1, -24, 0, 160); grid.BackgroundTransparency = 1
local function switchCard(x, y, txt, get, set)
	local card = Instance.new("TextButton", grid); card.Position = UDim2.new(0, x, 0, y); card.Size = UDim2.new(0, 214, 0, 24); card.BackgroundColor3 = Color3.fromRGB(30, 32, 38); card.Text = ""; card.AutoButtonColor = false; Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
	local lb = Instance.new("TextLabel", card); lb.Position = UDim2.new(0, 8, 0, 0); lb.Size = UDim2.new(1, -46, 1, 0); lb.BackgroundTransparency = 1; lb.Text = txt; lb.TextXAlignment = Enum.TextXAlignment.Left; lb.TextColor3 = Color3.fromRGB(220, 222, 228); lb.Font = Enum.Font.GothamMedium; lb.TextSize = 10
	local sw = Instance.new("Frame", card); sw.AnchorPoint = Vector2.new(1, .5); sw.Position = UDim2.new(1, -6, .5, 0); sw.Size = UDim2.new(0, 34, 0, 16); sw.BackgroundColor3 = Color3.fromRGB(48, 52, 60); Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
	local kn = Instance.new("Frame", sw); kn.Size = UDim2.new(0, 12, 0, 12); kn.Position = UDim2.new(0, 2, .5, -6); kn.BackgroundColor3 = Color3.fromRGB(210, 215, 220); Instance.new("UICorner", kn).CornerRadius = UDim.new(1, 0)
	local function refresh() local v = get(); sw.BackgroundColor3 = v and Color3.fromRGB(95, 165, 125) or Color3.fromRGB(48, 52, 60); kn.Position = v and UDim2.new(1, -14, .5, -6) or UDim2.new(0, 2, .5, -6) end
	tap(card, function() set(not get()); refresh() end); refresh()
end
switchCard(0, 0, "ESP Địch", function() return CFG.ESP end, function(v) CFG.ESP = v; updFov() end)
switchCard(0, 26, "ESP Bot", function() return CFG.BOT end, function(v) CFG.BOT = v end)
switchCard(0, 52, "Khung xương", function() return CFG.SKEL end, function(v) CFG.SKEL = v end)
switchCard(0, 78, "Vòng đầu", function() return CFG.HEAD_CIRCLE end, function(v) CFG.HEAD_CIRCLE = v end)
switchCard(0, 104, "Đường chỉ", function() return CFG.SNAP end, function(v) CFG.SNAP = v end)
switchCard(0, 130, "Aim Bot", function() return CFG.AIM_BOT end, function(v) CFG.AIM_BOT = v end)
switchCard(220, 0, "Thanh máu", function() return CFG.HPBAR end, function(v) CFG.HPBAR = v end)
switchCard(220, 26, "Aimbot", function() return CFG.AIM end, function(v) CFG.AIM = v; updFov() end)
switchCard(220, 52, "Bắn là ghim", function() return CFG.FIRE_AIM end, function(v) CFG.FIRE_AIM = v end)
switchCard(220, 78, "Tự động ngắm", function() return CFG.AUTO_AIM end, function(v) CFG.AUTO_AIM = v end)
switchCard(220, 104, "Chống giật", function() return CFG.NO_REC end, function(v) CFG.NO_REC = v; if v then pcall(applyNoRec) else restoreR() end end)
switchCard(220, 130, "Bỏ bot chạy", function() return CFG.IGNORE_MOVING end, function(v) CFG.IGNORE_MOVING = v end)

local extra = Instance.new("Frame", main); extra.Position = UDim2.new(0, 12, 0, 242); extra.Size = UDim2.new(1, -24, 0, 24); extra.BackgroundTransparency = 1
local aimHead = Instance.new("TextButton", extra); aimHead.Size = UDim2.new(0, 90, 0, 22); aimHead.BackgroundColor3 = Color3.fromRGB(42, 48, 58); aimHead.Text = "Mục tiêu: Đầu"; aimHead.TextColor3 = Color3.fromRGB(220, 225, 235); aimHead.Font = Enum.Font.GothamMedium; aimHead.TextSize = 10; Instance.new("UICorner", aimHead).CornerRadius = UDim.new(0, 6); tap(aimHead, function() CFG.HEAD = not CFG.HEAD; aimHead.Text = "Mục tiêu: " .. (CFG.HEAD and "Đầu" or "Thân") end)
local holdAim = Instance.new("TextButton", extra); holdAim.Size = UDim2.new(0, 90, 0, 22); holdAim.Position = UDim2.new(0, 96, 0, 0); holdAim.BackgroundColor3 = Color3.fromRGB(44, 62, 88); holdAim.Text = "GIỮ ĐỂ NGẮM"; holdAim.TextColor3 = Color3.fromRGB(225, 235, 245); holdAim.Font = Enum.Font.GothamBold; holdAim.TextSize = 9; Instance.new("UICorner", holdAim).CornerRadius = UDim.new(0, 6); holdAim.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then aiming = true end end); holdAim.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then aiming = false end end)
local snapBtn = Instance.new("TextButton", extra); snapBtn.Size = UDim2.new(0, 90, 0, 22); snapBtn.Position = UDim2.new(0, 192, 0, 0); snapBtn.BackgroundColor3 = Color3.fromRGB(64, 54, 42); snapBtn.Text = "GHIM 1 PHÁT"; snapBtn.TextColor3 = Color3.fromRGB(240, 225, 200); snapBtn.Font = Enum.Font.GothamBold; snapBtn.TextSize = 9; Instance.new("UICorner", snapBtn).CornerRadius = UDim.new(0, 6); tap(snapBtn, function() triggerFire() end)
local spdBtn = Instance.new("TextButton", extra); spdBtn.AnchorPoint = Vector2.new(1, 0); spdBtn.Size = UDim2.new(0, 100, 0, 22); spdBtn.Position = UDim2.new(1, 0, 0, 0); spdBtn.BackgroundColor3 = Color3.fromRGB(38, 42, 48); spdBtn.Text = "Tốc độ: Tắt"; spdBtn.TextColor3 = Color3.fromRGB(220, 225, 235); spdBtn.Font = Enum.Font.GothamMedium; spdBtn.TextSize = 9; Instance.new("UICorner", spdBtn).CornerRadius = UDim.new(0, 6); tap(spdBtn, function() CFG.SPEED = not CFG.SPEED; spdBtn.Text = "Tốc độ: " .. (CFG.SPEED and "Bật" or "Tắt"); spdBtn.BackgroundColor3 = CFG.SPEED and Color3.fromRGB(60, 110, 80) or Color3.fromRGB(38, 42, 48) end)

local function slider(x, y, w, txt, min, max, init, fmt, set)
	local holder = Instance.new("Frame", main); holder.Position = UDim2.new(0, x, 0, y); holder.Size = UDim2.new(0, w, 0, 34); holder.BackgroundTransparency = 1
	local lbl = Instance.new("TextLabel", holder); lbl.Size = UDim2.new(1, -46, 0, 14); lbl.BackgroundTransparency = 1; lbl.Text = txt; lbl.TextColor3 = Color3.fromRGB(170, 175, 185); lbl.Font = Enum.Font.Gotham; lbl.TextSize = 9; lbl.TextXAlignment = Enum.TextXAlignment.Left
	local val = Instance.new("TextLabel", holder); val.Position = UDim2.new(1, -42, 0, 0); val.Size = UDim2.new(0, 42, 0, 14); val.BackgroundColor3 = Color3.fromRGB(28, 30, 36); val.TextColor3 = Color3.fromRGB(230, 230, 230); val.Font = Enum.Font.GothamBold; val.TextSize = 9; val.Text = fmt(init); Instance.new("UICorner", val).CornerRadius = UDim.new(0, 4)
	local bar = Instance.new("TextButton", holder); bar.Position = UDim2.new(0, 0, 0, 24); bar.Size = UDim2.new(1, 0, 0, 10); bar.BackgroundColor3 = Color3.fromRGB(48, 52, 60); bar.Text = ""; bar.AutoButtonColor = false
	local fill = Instance.new("Frame", bar); fill.Size = UDim2.new((init - min) / (max - min), 0, 0, 3); fill.Position = UDim2.new(0, 0, 0, 3); fill.BackgroundColor3 = Color3.fromRGB(130, 195, 155)
	local kn = Instance.new("Frame", bar); kn.AnchorPoint = Vector2.new(.5, .5); kn.Position = UDim2.new((init - min) / (max - min), 0, .5, 0); kn.Size = UDim2.new(0, 10, 0, 10); kn.BackgroundColor3 = Color3.fromRGB(130, 195, 155); Instance.new("UICorner", kn).CornerRadius = UDim.new(1, 0)
	local dragging = false
	local function apply(px) local p = math.clamp((px - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1); local v = min + (max - min) * p; fill.Size = UDim2.new(p, 0, 0, 3); kn.Position = UDim2.new(p, 0, .5, 0); val.Text = fmt(v); set(v) end
	bar.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = true; apply(i.Position.X) end end)
	U.InputChanged:Connect(function(i) if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then apply(i.Position.X) end end)
	U.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end end)
end
slider(12, 274, 210, "Tầm FOV", 50, 900, CFG.FOV, function(v) return tostring(math.floor(v)) end, function(v) CFG.FOV = math.floor(v); updFov() end)
slider(248, 274, 210, "Tầm ESP", 100, 1500, CFG.MAXD, function(v) return tostring(math.floor(v)) end, function(v) CFG.MAXD = math.floor(v) end)
slider(12, 314, 210, "Độ mượt Aim", 0.05, 1.0, CFG.SMOOTH, function(v) return string.format("%.2f", v) end, function(v) CFG.SMOOTH = v end)
slider(248, 314, 210, "Tốc độ chạy", 16, 150, CFG.SPD_VAL, function(v) return tostring(math.floor(v)) end, function(v) CFG.SPD_VAL = math.floor(v) end)

local kBtn = Instance.new("TextButton", gui); kBtn.Name = "K_Toggle"; kBtn.Size = UDim2.new(0, 44, 0, 44); kBtn.Position = UDim2.new(1, -64, .42, 0); kBtn.BackgroundColor3 = Color3.fromRGB(24, 26, 31); kBtn.Text = "K"; kBtn.TextColor3 = Color3.fromRGB(170, 220, 185); kBtn.Font = Enum.Font.GothamBold; kBtn.TextSize = 18; kBtn.ZIndex = 30; Instance.new("UICorner", kBtn).CornerRadius = UDim.new(1, 0); local kSt = Instance.new("UIStroke", kBtn); kSt.Color = Color3.fromRGB(120, 170, 140); kSt.Thickness = 1.5; tap(kBtn, function() main.Visible = not main.Visible end); dragOnly(kBtn, kBtn)
task.spawn(function() while true do task.wait(.4); hudText.Text = "Người: " .. counts.total .. " | Địch: " .. counts.enemy .. " | Bot: " .. counts.bot .. " | Team: " .. (counts.team ~= nil and tostring(counts.team) or "Chưa vào trận") end end)
U.InputBegan:Connect(function(i, pr) if pr then return end; if i.KeyCode == Enum.KeyCode.RightShift then main.Visible = not main.Visible end; if i.KeyCode == Enum.KeyCode.E then aiming = true end end)
U.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then end; if i.KeyCode == Enum.KeyCode.E then aiming = false end end)
print("[Kaizo Hub v5.2 Full] Ready | Team=" .. tostring(myTeam()))
