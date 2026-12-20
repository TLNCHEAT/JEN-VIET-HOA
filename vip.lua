local P = game:GetService("Players")
local R = game:GetService("RunService")
local W = game:GetService("Workspace")
local LP = P.LocalPlayer

local CFG = {
	ESP = true, BOT = true, SKEL = false, HEAD_CIRCLE = false, SNAP = false, HPBAR = true,
	AIM = false, HEAD = true, WALL = false, FOV = 450, MAXD = 800
}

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
	local t, pc, n = {}, {}, 0
	for _, p in ipairs(P:GetPlayers()) do if p.Character then pc[p.Character] = true end end
	for _, o in ipairs(W:GetChildren()) do
		if o:IsA("Model") and not pc[o] and o:FindFirstChild("HumanoidRootPart") then
			local h = o:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then
				n += 1; t[n] = o
				if n >= 40 then break end -- chặn lag khi map spawn quá nhiều bot
			end
		end
	end
	bots = t
end
scanBots()
task.spawn(function() while true do task.wait(10) if CFG.ESP and CFG.BOT then pcall(scanBots) end end end)

local function getBones(ch)
	local B, h = {}, ch:FindFirstChild("Head")
	local ut, lt = ch:FindFirstChild("UpperTorso"), ch:FindFirstChild("LowerTorso")
	if ut and lt then
		if h then table.insert(B, {h, ut}) end; table.insert(B, {ut, lt})
		for _, n in ipairs({"LeftUpperLeg", "RightUpperLeg"}) do local x = ch:FindFirstChild(n); if x then table.insert(B, {lt, x}) end end
	else
		local t = ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
		if h and t then table.insert(B, {h, t}) end
	end
	return B
end

local function mkFF(ch, col, isBot)
	local o = {bot = isBot, ch = ch, C = {}, B = {}, hpBg = D.new(rectType), hpFill = D.new(rectType), head = D.new("Circle"), name = D.new("Text"), dist = D.new("Text")}
	o.rt, o.bones = ch:FindFirstChild("HumanoidRootPart"), getBones(ch)
	for i = 1, 8 do local l = D.new("Line"); l.Color = col; l.Thickness = 1.6; table.insert(o.C, l) end
	for i = 1, 4 do local l = D.new("Line"); l.Color = col; l.Thickness = 1.2; table.insert(o.B, l) end
	o.hpBg.Color = Color3.new(0, 0, 0); o.hpBg.Filled = true; o.hpBg.Transparency = .65; o.hpFill.Filled = true
	o.head.Color = col; o.head.Thickness = 1.5; o.head.Filled = false
	o.name.Color = col; o.name.Size = 12; o.name.Outline = true; o.name.Center = true
	o.dist.Color = Color3.fromRGB(255, 235, 130); o.dist.Size = 10; o.dist.Outline = true; o.dist.Center = true
	return o
end

local function hideFF(o)
	for _, l in ipairs(o.C) do l.Visible = false end; for _, l in ipairs(o.B) do l.Visible = false end
	o.hpBg.Visible = false; o.hpFill.Visible = false; o.head.Visible = false; o.name.Visible = false; o.dist.Visible = false
end
local function delFF(o)
	pcall(function()
		for _, l in ipairs(o.C) do l:Remove() end; for _, l in ipairs(o.B) do l:Remove() end
		o.hpBg:Remove(); o.hpFill:Remove(); o.head:Remove(); o.name:Remove(); o.dist:Remove()
	end)
end

local function updFF(ch, o, cam, mp)
	o.rt = o.rt and o.rt.Parent and o.rt or ch:FindFirstChild("HumanoidRootPart")
	local hh = hum(ch); if not o.rt or not hh then hideFF(o) return end
	local d = (o.rt.Position - mp).Magnitude; if d > CFG.MAXD then hideFF(o) return end
	local top, topOn = cam:WorldToScreenPoint(o.rt.Position + Vector3.new(0, 2.8, 0))
	local botP, botOn = cam:WorldToScreenPoint(o.rt.Position - Vector3.new(0, 3.2, 0))
	if not (topOn and botOn) or top.Z <= 0 then hideFF(o) return end
	local H = math.clamp(botP.Y - top.Y, 18, 420); local Wd = H * 0.55
	local cx, minY, maxY = top.X, top.Y, top.Y + H; local minX, maxX = cx - Wd / 2, cx + Wd / 2
	local cl = math.clamp(math.min(Wd, H) * .22, 4, 16); local C = o.C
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
	o.hpBg.Position, o.hpBg.Size, o.hpBg.Visible = Vector2.new(minX - 6, minY), Vector2.new(3, H), CFG.HPBAR
	o.hpFill.Position, o.hpFill.Size = Vector2.new(minX - 6, minY + H * (1 - pc)), Vector2.new(3, H * pc)
	o.hpFill.Color, o.hpFill.Visible = Color3.fromHSV(.33 * pc, 1, 1), CFG.HPBAR

	local hd = CFG.HEAD_CIRCLE and ch:FindFirstChild("Head")
	if hd then
		local hp, hon = cam:WorldToScreenPoint(hd.Position)
		o.head.Position, o.head.Radius, o.head.Visible = Vector2.new(hp.X, hp.Y), math.clamp(H * .11, 6, 22), hon
	else o.head.Visible = false end

	for i = 1, #o.B do
		local b = o.bones[i]
		if CFG.SKEL and b and b[1].Parent and b[2].Parent then
			local ap, aon = cam:WorldToScreenPoint(b[1].Position); local bp, bon = cam:WorldToScreenPoint(b[2].Position)
			o.B[i].From, o.B[i].To, o.B[i].Visible = Vector2.new(ap.X, ap.Y), Vector2.new(bp.X, bp.Y), (aon and bon)
		else o.B[i].Visible = false end
	end

	o.name.Position, o.name.Text, o.name.Visible = Vector2.new(cx, minY - 16), (o.bot and "[BOT] " or "") .. ch.Name, true
	o.dist.Position, o.dist.Text, o.dist.Visible = Vector2.new(cx, maxY + 3), math.floor(d / 3.14) .. "m · " .. math.floor(hh.Health) .. "HP", true
end

if useD then
	local acc = 0
	P.PlayerRemoving:Connect(function(plr) if plr.Character and E[plr.Character] then delFF(E[plr.Character]); E[plr.Character] = nil end end)
	R.RenderStepped:Connect(function(dt)
		acc += dt
		if acc < 0.033 then return end -- giới hạn ~30fps cho ESP để giảm khựng
		acc = 0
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
