local P = game:GetService("Players")
local R = game:GetService("RunService")
local U = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local W = workspace
local LP = P.LocalPlayer
local D = Drawing

local CFG = {
	ESP = true, BOT = true, OFF = true, SKEL = false, HC = false, SNAP = false, HP = true,
	AIM = false, NR = false, MAXD = 1500, FOV = 450, SM = 0.35, BI = 1
}
local BODY = {{"Head"}, {"UpperTorso", "Torso"}, {"LowerTorso", "HumanoidRootPart"}}
local NAMES = {"Đầu", "Ngực", "Chân"}
local PCOL = Color3.fromRGB(255, 60, 60)
local BCOL = Color3.fromRGB(255, 180, 0)

local targetLock = nil
local aimOff = CFrame.new()   -- độ lệch aim tích lũy, cộng lên hướng camera mặc định
local touchingCam = false

-- ===== team / sống chết =====
local function getTeam(p)
	if not p then return nil end
	local c = p.Character
	if c then local t = c:GetAttribute("TeamId") if t ~= nil then return t end end
	local t = p:GetAttribute("TeamId")
	if t ~= nil then return t end
	if p.Team then return p.Team.Name end
	return nil
end
local function myTeam() return getTeam(LP) end
local function isEnemy(p)
	if not p or p == LP then return false end
	local a, b = myTeam(), getTeam(p)
	if a == nil or b == nil then return false end
	return tostring(a) ~= tostring(b)
end
local function hum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function alive(c) local h = hum(c) return h and h.Health > 0 end
local function isPlayerChar(m) return P:GetPlayerFromCharacter(m) ~= nil end
local function isFiniteVec3(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

-- ===== raycast / visibility =====
local function rayC(f, t, ch)
	local q = RaycastParams.new()
	q.FilterType = Enum.RaycastFilterType.Exclude
	local fi = {ch}
	if LP.Character then table.insert(fi, LP.Character) end
	q.FilterDescendantsInstances = fi
	local r = W:Raycast(f, t - f, q)
	return (not r) or ((r.Instance ~= nil) and r.Instance.Transparency >= 0.9)
end
local function isVis(ch, pt)
	if not pt then return false end
	local cam = W.CurrentCamera
	if not cam then return false end
	if rayC(cam.CFrame.Position, pt.Position, ch) then return true end
	local lh = LP.Character and LP.Character:FindFirstChild("Head")
	return (lh and rayC(lh.Position, pt.Position, ch)) or false
end

-- ===== overlay FOV =====
local pg = LP:WaitForChild("PlayerGui")
for _, n in ipairs({"DZ_FOV", "KAIZO_GUI", "KAIZO_BTN_GUI"}) do
	local o = pg:FindFirstChild(n) if o then o:Destroy() end
end
local fg = Instance.new("ScreenGui")
fg.Name = "DZ_FOV" fg.IgnoreGuiInset = true fg.ResetOnSpawn = false fg.DisplayOrder = 5 fg.Parent = pg
local ring = Instance.new("Frame", fg)
ring.BackgroundTransparency = 1 ring.AnchorPoint = Vector2.new(.5, .5)
ring.Position = UDim2.fromScale(.5, .5) ring.Size = UDim2.new(0, CFG.FOV, 0, CFG.FOV) ring.Visible = false
Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
local stk = Instance.new("UIStroke", ring)
stk.Color = Color3.fromRGB(255, 255, 255) stk.Thickness = 1.5 stk.Transparency = .35
local function updFov() ring.Size = UDim2.new(0, CFG.FOV, 0, CFG.FOV) ring.Visible = CFG.AIM end
updFov()

-- ===== scan: theo sự kiện, không quét cả workspace định kỳ =====
local botSet, botList, botDirty = {}, {}, true

local function isTargetModel(m)
	return m:IsA("Model") and not isPlayerChar(m) and m:FindFirstChildOfClass("Humanoid") ~= nil
end
local function addTarget(m)
	if not m or botSet[m] or not isTargetModel(m) then return end
	botSet[m] = true
	botDirty = true
end
local function dropTarget(m)
	if m and botSet[m] then botSet[m] = nil botDirty = true end
end
local function fullScan()
	for _, o in ipairs(W:GetDescendants()) do
		if o:IsA("Humanoid") and o.Parent then addTarget(o.Parent) end
	end
end
local function getBots()
	if botDirty then
		botList = {}
		for m in pairs(botSet) do
			if not isPlayerChar(m) then botList[#botList + 1] = m end
		end
		botDirty = false
	end
	return botList
end
local function scanBots() fullScan() end

W.DescendantAdded:Connect(function(d)
	if d:IsA("Humanoid") then
		local m = d.Parent
		task.defer(function() if m and m.Parent then addTarget(m) end end)
	end
end)
W.DescendantRemoving:Connect(function(d)
	if d:IsA("Humanoid") then dropTarget(d.Parent) end
	if d:IsA("Model") then dropTarget(d) end
end)
fullScan()
task.spawn(function()
	while true do
		task.wait(1)
		local changed = false
		for m in pairs(botSet) do
			if not m.Parent or not m:FindFirstChildOfClass("Humanoid") or isPlayerChar(m) then
				botSet[m] = nil
				changed = true
			end
		end
		if changed then botDirty = true end
	end
end)

getgenv().KAIZO_P1 = {
	CFG = CFG, BODY = BODY, NAMES = NAMES, pg = pg, P = P, U = U, RS = RS,
	myTeam = myTeam, isEnemy = isEnemy, alive = alive,
	scanBots = scanBots, bots = getBots, updFov = updFov,
	setLock = function(v) targetLock = v end,
}

print("[kaizo] core ok (export xong)")

-- ===== highlight strip =====
local function strip(ch)
	for _, x in ipairs(ch:GetDescendants()) do
		if x:IsA("Highlight") and x.Name ~= "EH" and x.Name ~= "BEH" then pcall(function() x:Destroy() end) end
	end
end
local function hookStrip(p)
	if p == LP then return end
	local function bind(ch)
		pcall(strip, ch)
		ch.DescendantAdded:Connect(function(x)
			if CFG.ESP and x:IsA("Highlight") and x.Name ~= "EH" and x.Name ~= "BEH" then
				task.defer(function() pcall(function() x:Destroy() end) end)
			end
		end)
	end
	if p.Character then bind(p.Character) end
	p.CharacterAdded:Connect(bind)
end
for _, p in ipairs(P:GetPlayers()) do hookStrip(p) end
P.PlayerAdded:Connect(hookStrip)
LP.CharacterAdded:Connect(function() targetLock = nil aimOff = CFrame.new() end)

-- ===== ESP helpers =====
local E = {}
local function TS(pos)
	local cam = W.CurrentCamera if not cam then return Vector2.new(), false end
	local v, on = cam:WorldToViewportPoint(pos)
	return Vector2.new(v.X, v.Y), (v.Z > 0 and on)
end
local function GetHead(ch)
	for _, n in ipairs({"Head", "head", "UpperTorso", "Torso"}) do
		local p = ch:FindFirstChild(n) if p and p:IsA("BasePart") then return p end
	end
	local b, by = nil, -math.huge
	for _, v in ipairs(ch:GetChildren()) do
		if v:IsA("BasePart") and v.Name ~= "HumanoidRootPart" and v.Position.Y > by then by = v.Position.Y b = v end
	end
	return b
end
local function GetRoot(ch)
	return ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("LowerTorso")
		or ch:FindFirstChild("Torso") or ch:FindFirstChildWhichIsA("BasePart")
end
-- box lấy từ đỉnh head và đáy chân thật của các part thân, không giả định HRP ở giữa người
local function bodyBox(ch)
	local cam = W.CurrentCamera
	if not cam then return nil end
	local hiP, loP = nil, nil
	local hiY, loY = -math.huge, math.huge
	for _, p in ipairs(ch:GetChildren()) do
		if p:IsA("BasePart") then
			local up = p.CFrame.UpVector * (p.Size.Y * 0.5)
			local a, b = p.Position + up, p.Position - up
			if a.Y < b.Y then a, b = b, a end
			if a.Y > hiY then hiY, hiP = a.Y, a end
			if b.Y < loY then loY, loP = b.Y, b end
		end
	end
	if not hiP or not loP then return nil end
	local tv = cam:WorldToViewportPoint(hiP)
	local bv = cam:WorldToViewportPoint(loP)
	if tv.Z <= 0 or bv.Z <= 0 then return nil end
	local top = math.min(tv.Y, bv.Y)
	local bot = math.max(tv.Y, bv.Y)
	local hh = bot - top
	if hh < 6 or hh > 2400 then return nil end
	local cx = (tv.X + bv.X) * 0.5
	local w = math.clamp(hh * 0.5, 10, 360)
	return cx - w * 0.5, top, w, hh
end
local function HPCol(p)
	if p > .6 then return Color3.fromRGB(50, 255, 50) elseif p > .3 then return Color3.fromRGB(255, 180, 0) end
	return Color3.fromRGB(255, 50, 50)
end
local function GetHP(ch)
	local h = hum(ch)
	return h and h.Health or 100, h and h.MaxHealth or 100
end
local function calcArrow(cam, wp, vp)
	local c = Vector2.new(vp.X / 2, vp.Y / 2)
	local rel = cam.CFrame:PointToObjectSpace(wp)
	local dir = Vector2.new(rel.X, -rel.Y)
	if dir.Magnitude < .5 then dir = rel.Z > 0 and Vector2.new(0, 1) or Vector2.new(0, -1) end
	dir = dir.Unit
	return c + dir * (math.min(vp.X, vp.Y) / 2 - 80), dir
end

-- ===== drawing helpers =====
local useTri = false
if D and D.new then
	local ok, t = pcall(function() return D.new("Triangle") end)
	if ok and t then pcall(function() t:Remove() end) useTri = true end
end
local function DN(t, p)
	if not D then return nil end
	local ok, d = pcall(D.new, t)
	if not ok or not d then return nil end
	if p then for k, v in pairs(p) do pcall(function() d[k] = v end) end end
	return d
end
local function mk(ch, col, isBot)
	local o = {bot = isBot}
	o.bo = DN("Square", {Visible = false, Color = Color3.new(), Thickness = 3, Filled = false})
	o.b = DN("Square", {Visible = false, Color = col, Thickness = 1.5, Filled = false})
	o.n = DN("Text", {Visible = false, Color = col, Size = 13, Center = true, Outline = true, OutlineColor = Color3.new(), Text = ch.Name})
	o.d = DN("Text", {Visible = false, Color = Color3.fromRGB(180, 180, 180), Size = 11, Center = true, Outline = true, OutlineColor = Color3.new()})
	o.hbg = DN("Square", {Visible = false, Color = Color3.new(), Thickness = 1, Filled = true})
	o.hf = DN("Square", {Visible = false, Color = Color3.fromRGB(50, 255, 50), Thickness = 1, Filled = true})
	o.ht = DN("Text", {Visible = false, Color = Color3.new(1, 1, 1), Size = 10, Center = true, Outline = true, OutlineColor = Color3.new()})
	return o
end
local ALL_KEYS = {"bo", "b", "n", "d", "hbg", "hf", "ht", "hc", "sn", "tl", "ar", "ad"}
local function hide(o)
	if not o then return end
	for _, k in ipairs(ALL_KEYS) do if o[k] then o[k].Visible = false end end
	if o.sk then for _, l in ipairs(o.sk) do l.Visible = false end end
end
local function del(o)
	if not o then return end
	for _, k in ipairs(ALL_KEYS) do if o[k] then pcall(function() o[k]:Remove() end) end end
	if o.sk then for _, l in ipairs(o.sk) do pcall(function() l:Remove() end) end end
end

-- ===== ESP update =====
local function upd(ch, o, col, isBot, cam, mp)
	if not D or not o or not o.b or not alive(ch) then hide(o) return end
	local r, h = GetRoot(ch), GetHead(ch)
	if not r or not h then hide(o) return end
	local distStuds = (r.Position - mp).Magnitude
	if distStuds > CFG.MAXD then hide(o) return end
	local vp = cam.ViewportSize
	local hs, hon = TS(h.Position)
	local pad = 24
	local inside = hon and hs.X >= pad and hs.X <= (vp.X - pad) and hs.Y >= pad and hs.Y <= (vp.Y - pad)

	if not inside then
		for _, k in ipairs({"bo", "b", "n", "d", "hbg", "hf", "ht", "hc", "sn"}) do if o[k] then o[k].Visible = false end end
		if o.sk then for _, l in ipairs(o.sk) do l.Visible = false end end
		if not CFG.OFF then
			for _, k in ipairs({"tl", "ar", "ad"}) do if o[k] then o[k].Visible = false end end
			return
		end
		if not o.tl then o.tl = DN("Line", {Visible = false, Thickness = 2.5}) end
		if not o.ad then o.ad = DN("Text", {Visible = false, Size = 11, Center = true, Outline = true, OutlineColor = Color3.new()}) end
		if not o.ar then o.ar = (useTri and DN("Triangle", {Visible = false, Filled = true})) or DN("Line", {Visible = false, Thickness = 2.5}) end
		local pos, dir = calcArrow(cam, h.Position, vp)
		local per = Vector2.new(-dir.Y, dir.X)
		if o.tl then o.tl.Color = col o.tl.From = pos - dir * 14 o.tl.To = pos o.tl.Visible = true end
		if o.ar then
			o.ar.Color = col
			if useTri then
				o.ar.PointA = pos + dir * 10
				o.ar.PointB = pos - dir * 3 + per * 6
				o.ar.PointC = pos - dir * 3 - per * 6
			else
				o.ar.From = pos - dir * 3 o.ar.To = pos + dir * 9
			end
			o.ar.Visible = true
		end
		if o.ad then
			o.ad.Color = col o.ad.Position = pos + Vector2.new(0, 12)
			o.ad.Text = math.floor(distStuds / 3.14) .. "m" o.ad.Visible = true
		end
		return
	end

	for _, k in ipairs({"tl", "ar", "ad"}) do if o[k] then o[k].Visible = false end end
	local x, y, w, hh = bodyBox(ch)
	if not x then hide(o) return end
	local cx = x + w * 0.5
	local tc = (targetLock == ch) and Color3.fromRGB(255, 50, 50) or col
	o.bo.Position = Vector2.new(x - 1, y - 1) o.bo.Size = Vector2.new(w + 2, hh + 2) o.bo.Visible = true
	o.b.Color = tc o.b.Position = Vector2.new(x, y) o.b.Size = Vector2.new(w, hh) o.b.Visible = true

	if CFG.HP then
		local cur, mx = GetHP(ch)
		local p = math.clamp(cur / math.max(mx, 1), 0, 1)
		local bx = x - 6
		local fh = math.max(1, math.floor(hh * p))
		o.hbg.Position = Vector2.new(bx, y) o.hbg.Size = Vector2.new(3, hh) o.hbg.Visible = true
		o.hf.Position = Vector2.new(bx, y + (hh - fh)) o.hf.Size = Vector2.new(3, fh) o.hf.Color = HPCol(p) o.hf.Visible = true
		o.ht.Text = math.floor(cur) .. "hp" o.ht.Position = Vector2.new(cx, math.max(8, y - 28)) o.ht.Visible = true
	else
		o.hbg.Visible = false o.hf.Visible = false o.ht.Visible = false
	end

	o.n.Text = (isBot and "[BOT] " or "") .. ch.Name
	o.n.Color = col o.n.Position = Vector2.new(cx, math.max(18, y - 15)) o.n.Visible = true
	o.d.Text = "[" .. math.floor(distStuds / 3.14) .. "m]"
	o.d.Position = Vector2.new(cx, math.min(vp.Y - 14, y + hh + 3)) o.d.Visible = true

	if CFG.SKEL then
		if not o.sk then
			o.sk = {}
			for i = 1, 6 do o.sk[i] = DN("Line", {Visible = false, Thickness = 1.5, Transparency = .15}) end
		end
		local bn, hd = {}, ch:FindFirstChild("Head")
		local ut, lt = ch:FindFirstChild("UpperTorso"), ch:FindFirstChild("LowerTorso")
		if ut and lt then
			if hd then table.insert(bn, {hd, ut}) end
			table.insert(bn, {ut, lt})
			for _, n in ipairs({"LeftUpperLeg", "RightUpperLeg"}) do local z = ch:FindFirstChild(n) if z then table.insert(bn, {lt, z}) end end
			for _, n in ipairs({"LeftUpperArm", "RightUpperArm"}) do local z = ch:FindFirstChild(n) if z then table.insert(bn, {ut, z}) end end
		else
			local t = ch:FindFirstChild("Torso") or r
			if hd and t then table.insert(bn, {hd, t}) end
			for _, n in ipairs({"Left Arm", "Right Arm", "Left Leg", "Right Leg"}) do local z = ch:FindFirstChild(n) if z and t then table.insert(bn, {t, z}) end end
		end
		for i = 1, 6 do
			local l, pt = o.sk[i], bn[i]
			if l and pt and pt[1].Parent and pt[2].Parent then
				local ap, aon = TS(pt[1].Position)
				local bp, bon = TS(pt[2].Position)
				if aon and bon then l.Color = col l.From = ap l.To = bp l.Visible = true else l.Visible = false end
			elseif l then
				l.Visible = false
			end
		end
	elseif o.sk then
		for _, l in ipairs(o.sk) do l.Visible = false end
	end

	if CFG.HC then
		if not o.hc then o.hc = DN("Circle", {Visible = false, Thickness = 2, Filled = false}) end
		local hp2, hon2 = TS(h.Position)
		if o.hc and hon2 then
			o.hc.Color = col o.hc.Position = hp2 o.hc.Radius = math.clamp(hh * .11, 6, 26) o.hc.Visible = true
		elseif o.hc then
			o.hc.Visible = false
		end
	elseif o.hc then
		o.hc.Visible = false
	end

	if CFG.SNAP then
		if not o.sn then o.sn = DN("Line", {Visible = false, Thickness = 1}) end
		if o.sn then
			o.sn.Color = col o.sn.From = Vector2.new(vp.X * 0.5, vp.Y) o.sn.To = Vector2.new(cx, y + hh) o.sn.Visible = true
		end
	elseif o.sn then
		o.sn.Visible = false
	end
end

pcall(function() R:UnbindFromRenderStep("DZ_ESP") end)
R:BindToRenderStep("DZ_ESP", Enum.RenderPriority.Last.Value + 3, function()
	if not D then return end
	local cam = W.CurrentCamera if not cam then return end
	local mc = LP.Character
	local mr = mc and GetRoot(mc)
	local mp = mr and mr.Position or cam.CFrame.Position
	for ch, o in pairs(E) do
		if not ch.Parent or not alive(ch) then del(o) E[ch] = nil end
	end
	if not CFG.ESP then for _, o in pairs(E) do hide(o) end return end
	local mt, seen = myTeam(), {}
	for _, p in ipairs(P:GetPlayers()) do
		local ch = p.Character
		if p ~= LP and ch and alive(ch) and (mt == nil or isEnemy(p)) then
			seen[ch] = true
			if not E[ch] then E[ch] = mk(ch, PCOL, false) end
			upd(ch, E[ch], PCOL, false, cam, mp)
		end
	end
	if CFG.BOT then
		for _, b in ipairs(getBots()) do
			if b.Parent and alive(b) then
				seen[b] = true
				if not E[b] then E[b] = mk(b, BCOL, true) end
				upd(b, E[b], BCOL, true, cam, mp)
			end
		end
	end
	for ch, o in pairs(E) do if not seen[ch] then hide(o) end end
end)
-- ===== touch: nhận biết đang vuốt camera =====
U.TouchStarted:Connect(function(input, gp)
	if gp then return end
	local cam = W.CurrentCamera
	if cam and input.Position.X > cam.ViewportSize.X * 0.45 then touchingCam = true end
end)
U.TouchEnded:Connect(function() touchingCam = false end)

-- ===== aim =====
local function aimPoint(ch)
	if not ch then return nil end
	local root = GetRoot(ch)
	local head = ch:FindFirstChild("Head")
	local torso = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
	local idx = CFG.BI or 1
	local pt
	if idx == 1 then
		pt = head or torso or root
	elseif idx == 2 then
		pt = torso or root or head
	else
		pt = root or torso or head
	end
	if not pt or not pt:IsA("BasePart") then return nil end
	if root and root:IsA("BasePart") and math.abs(pt.Position.Y - root.Position.Y) > 6 then return root end
	return pt
end
-- khoảng cách tới tâm màn hình (px), nil nếu đang sau lưng camera
local function screenDist(pt)
	local cam = W.CurrentCamera if not cam then return nil end
	local v = cam:WorldToViewportPoint(pt.Position)
	if v.Z <= 0 then return nil end
	return (Vector2.new(v.X, v.Y) - cam.ViewportSize * 0.5).Magnitude
end
local function validLock()
	local t = targetLock
	if not t or not t.Parent or not alive(t) then targetLock = nil return false end
	local pl = P:GetPlayerFromCharacter(t)
	if pl then
		if myTeam() ~= nil and not isEnemy(pl) then targetLock = nil return false end
	elseif not CFG.BOT then
		targetLock = nil return false
	end
	local mc = LP.Character
	local mr, tr = mc and GetRoot(mc), GetRoot(t)
	if mr and tr and (tr.Position - mr.Position).Magnitude > CFG.MAXD then targetLock = nil return false end
	local pt = aimPoint(t)
	if not pt then targetLock = nil return false end
	local sd = screenDist(pt)
	if not sd or sd > CFG.FOV * 0.625 then targetLock = nil return false end
	if not isVis(t, pt) then targetLock = nil return false end
	return true
end
local function findT()
	local mt = myTeam()
	local rad, best, bd = CFG.FOV * 0.5, nil, nil
	local function cc(ch)
		if not alive(ch) then return end
		local pt = aimPoint(ch)
		if not pt then return end
		local dd = screenDist(pt)
		if not dd or dd > rad or (bd and dd >= bd) then return end
		if not isVis(ch, pt) then return end
		best, bd = ch, dd
	end
	for _, p in ipairs(P:GetPlayers()) do
		local ch = p.Character
		if p ~= LP and ch and (mt == nil or isEnemy(p)) then cc(ch) end
	end
	if CFG.BOT then
		for _, b in ipairs(getBots()) do
			if b.Parent then cc(b) end
		end
	end
	return best
end

pcall(function() R:UnbindFromRenderStep("DZ_CAM") end)
local lastW, lastBase = nil, nil
R:BindToRenderStep("DZ_CAM", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local cam, mc = W.CurrentCamera, LP.Character
	if not CFG.AIM or not cam or not mc or not alive(mc) then
		targetLock = nil
		aimOff = CFrame.new()
		lastW = nil
		return
	end
	if not validLock() then targetLock = findT() end

	local cf = cam.CFrame
	local origin = cf.Position
	local base = cf - origin
	-- camera mặc định chưa ghi đè frame này thì dùng base đã lưu, tránh cộng offset 2 lần
	if lastW and (origin - lastW.Position).Magnitude < 0.01 and (cf.LookVector - lastW.LookVector).Magnitude < 1e-3 then
		base = lastBase
	end

	local want = nil
	local pt = targetLock and aimPoint(targetLock)
	if pt and isFiniteVec3(pt.Position) then
		local dir = pt.Position - origin
		local dist = dir.Magnitude
		if dist >= 2 and dist <= CFG.MAXD then
			local d = dir / dist
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude > 1e-4 then
				local pitch = math.asin(math.clamp(d.Y, -0.82, 0.82))
				want = flat.Unit * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
			end
		end
	end

	if want then
		local sm = math.clamp(CFG.SM, 0.01, 1) * (touchingCam and 0.3 or 1)
		local k = 1 - (1 - sm) ^ (dt * 60)
		aimOff = aimOff:Lerp(base:Inverse() * CFrame.lookAt(Vector3.zero, want), k)
	else
		aimOff = aimOff:Lerp(CFrame.new(), 1 - 0.85 ^ (dt * 60))
	end

	local w = CFrame.new(origin) * base * aimOff
	cam.CFrame = w
	lastW, lastBase = w, base
end)

-- ===================== menu =====================
local K = getgenv().KAIZO_P1
if not K then warn("[kaizo] KAIZO_P1 nil: chưa chạy kaizo_core_v2.lua trước, hoặc core lỗi ở trên") return end
local CFG, BODY, NAMES, pg, P, U, RS = K.CFG, K.BODY, K.NAMES, K.pg, K.P, K.U, K.RS
local orig = {}
local NR_KEYS = {
	"recoil", "kick", "kickmul", "kickdamp", "kickspeed",
	"climb", "shake", "sway", "spread", "aimpunch", "pattern"
}

local function isNRKey(k)
	local kl = tostring(k):lower()
	for _, kw in ipairs(NR_KEYS) do if kl:find(kw, 1, true) then return true end end
	return false
end
local function isFrozen(t)
	if type(table.isfrozen) ~= "function" then return false end
	local ok, fr = pcall(table.isfrozen, t)
	return ok and fr
end
local function zeroTable(t, seen, force)
	if type(t) ~= "table" or seen[t] or isFrozen(t) then return end
	seen[t] = true orig[t] = orig[t] or {} local st = orig[t]
	for k, v in pairs(t) do
		local z = force or isNRKey(k)
		if type(v) == "number" and z then
			if st[k] == nil then st[k] = v end pcall(function() t[k] = 0 end)
		elseif typeof(v) == "Vector2" and z then
			if st[k] == nil then st[k] = v end pcall(function() t[k] = Vector2.zero end)
		elseif typeof(v) == "Vector3" and z then
			if st[k] == nil then st[k] = v end pcall(function() t[k] = Vector3.zero end)
		elseif type(v) == "table" and z then zeroTable(v, seen, true)
		elseif type(v) == "table" then zeroTable(v, seen, false) end
	end
end
local function restoreR()
	for t, st in pairs(orig) do
		if not isFrozen(t) then for k, v in pairs(st) do pcall(function() t[k] = v end) end end
	end
end
-- full = true thì quét getgc (nặng), còn lại chỉ zero module đã require
local function applyNoRec(full)
	if not CFG.NR then return end
	local seen = {}
	local rel = RS:FindFirstChild("RELOCATED_MODULES")
	local sys = rel and rel:FindFirstChild("Systems")
	if sys then
		local paths = {
			{"Gameplay", "WeaponSystem", "SystemPackage", "RecoilPatterns"},
			{"Gameplay", "WeaponSystem", "SystemPackage", "WeaponStats"},
			{"Gameplay", "WeaponSystem", "SystemPackage", "WeaponConfig"},
			{"Presentation", "CameraSystem", "SystemPackage", "CameraConfig"},
		}
		for _, p in ipairs(paths) do
			local cur = sys
			for _, name in ipairs(p) do cur = cur and cur:FindFirstChild(name) end
			if cur and cur:IsA("ModuleScript") then
				pcall(function()
					local m = require(cur)
					if type(m) == "table" then zeroTable(m, seen, p[4] == "RecoilPatterns") end
				end)
			end
		end
	end
	if full and type(getgc) == "function" then
		pcall(function()
			for _, obj in ipairs(getgc(true)) do
				if type(obj) == "table" and not isFrozen(obj) and (
					rawget(obj, "aimPunch") ~= nil or rawget(obj, "KickMul") ~= nil
					or rawget(obj, "Climb") ~= nil or rawget(obj, "KickSpeed") ~= nil
					or (type(rawget(obj, "recoil")) == "table") or rawget(obj, "spread") ~= nil
				) then zeroTable(obj, seen, false) end
			end
		end)
	end
end
local nrTick = 0
task.spawn(function()
	while true do
		task.wait(2)
		nrTick += 1
		if CFG.NR then pcall(applyNoRec, nrTick % 7 == 0) end
	end
end)

local function tap(btn, fn)
	local last = 0
	btn.Activated:Connect(function() if tick() - last < .2 then return end last = tick() pcall(fn) end)
end
local function dragOnly(h, obj, onClick)
	local activeInput, ds, sp, mv = nil, nil, nil, false
	h.InputBegan:Connect(function(i)
		if activeInput then return end
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			activeInput = i ds, sp, mv = i.Position, obj.Position, false
		end
	end)
	U.InputChanged:Connect(function(i)
		if i ~= activeInput then return end
		if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
			local d = i.Position - ds
			if math.abs(d.X) > 10 or math.abs(d.Y) > 10 then mv = true end
			if mv then obj.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y) end
		end
	end)
	U.InputEnded:Connect(function(i)
		if i ~= activeInput then return end
		local wasMove = mv
		activeInput, ds, sp, mv = nil, nil, nil, false
		if not wasMove and onClick then pcall(onClick) end
	end)
end

local gui = Instance.new("ScreenGui")
gui.Name = "KAIZO_GUI" gui.ResetOnSpawn = false gui.IgnoreGuiInset = true
gui.DisplayOrder = 20 gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling gui.Parent = pg

local main = Instance.new("Frame", gui)
main.Name = "Main" main.AnchorPoint = Vector2.new(.5, .5) main.Position = UDim2.fromScale(.5, .5)
main.Size = UDim2.new(0, 460, 0, 394) main.BackgroundColor3 = Color3.fromRGB(20, 21, 25) main.BorderSizePixel = 0
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
local mSt = Instance.new("UIStroke", main) mSt.Color = Color3.fromRGB(55, 58, 66) mSt.Thickness = 1

local top = Instance.new("Frame", main)
top.Size = UDim2.new(1, 0, 0, 38) top.BackgroundColor3 = Color3.fromRGB(16, 17, 21) top.BorderSizePixel = 0 top.Active = true
Instance.new("UICorner", top).CornerRadius = UDim.new(0, 12)
local logo = Instance.new("Frame", top)
logo.Position = UDim2.new(0, 12, 0, 7) logo.Size = UDim2.new(0, 24, 0, 24) logo.BackgroundColor3 = Color3.fromRGB(160, 205, 175) logo.BorderSizePixel = 0
Instance.new("UICorner", logo).CornerRadius = UDim.new(0, 7)
local lgt = Instance.new("TextLabel", logo)
lgt.Size = UDim2.new(1, 0, 1, 0) lgt.BackgroundTransparency = 1 lgt.Text = "K" lgt.TextColor3 = Color3.fromRGB(20, 22, 25) lgt.Font = Enum.Font.GothamBold lgt.TextSize = 14
local title = Instance.new("TextLabel", top)
title.Position = UDim2.new(0, 44, 0, 5) title.Size = UDim2.new(0, 200, 0, 16) title.BackgroundTransparency = 1 title.Text = "Kaizo Hub"
title.TextXAlignment = Enum.TextXAlignment.Left title.TextColor3 = Color3.fromRGB(240, 240, 240) title.Font = Enum.Font.GothamBold title.TextSize = 13
local sub = Instance.new("TextLabel", top)
sub.Position = UDim2.new(0, 44, 0, 20) sub.Size = UDim2.new(0, 240, 0, 12) sub.BackgroundTransparency = 1 sub.Text = "DROPZONE · ESP + AIM"
sub.TextXAlignment = Enum.TextXAlignment.Left sub.TextColor3 = Color3.fromRGB(120, 125, 135) sub.Font = Enum.Font.Gotham sub.TextSize = 9

local function mkTopBtn(ox, txt, col)
	local b = Instance.new("TextButton", top)
	b.AnchorPoint = Vector2.new(1, 0) b.Position = UDim2.new(1, ox, 0, 7) b.Size = UDim2.new(0, 24, 0, 24)
	b.BackgroundColor3 = col b.BorderSizePixel = 0 b.Text = txt b.TextColor3 = Color3.fromRGB(235, 235, 235)
	b.Font = Enum.Font.GothamBold b.TextSize = txt == "-" and 16 or 12 b.AutoButtonColor = false b.Active = true
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	tap(b, function() main.Visible = false end)
end
mkTopBtn(-36, "-", Color3.fromRGB(36, 38, 44))
mkTopBtn(-8, "X", Color3.fromRGB(70, 36, 36))
dragOnly(top, main)

local hud = Instance.new("Frame", main)
hud.Position = UDim2.new(0, 12, 0, 46) hud.Size = UDim2.new(1, -24, 0, 24) hud.BackgroundColor3 = Color3.fromRGB(26, 28, 34) hud.BorderSizePixel = 0
Instance.new("UICorner", hud).CornerRadius = UDim.new(0, 7)
local hudText = Instance.new("TextLabel", hud)
hudText.Size = UDim2.new(1, 0, 1, 0) hudText.BackgroundTransparency = 1 hudText.Font = Enum.Font.GothamBold hudText.TextSize = 11
hudText.TextColor3 = Color3.fromRGB(225, 228, 235) hudText.Text = "Người: 0 | Địch: 0 | Bot: 0"

local grid = Instance.new("Frame", main)
grid.Position = UDim2.new(0, 12, 0, 76) grid.Size = UDim2.new(1, -24, 0, 208) grid.BackgroundTransparency = 1

local function swCard(x, y, txt, get, set)
	local card = Instance.new("TextButton", grid)
	card.Position = UDim2.new(0, x, 0, y) card.Size = UDim2.new(0, 206, 0, 24) card.BackgroundColor3 = Color3.fromRGB(30, 32, 38)
	card.BorderSizePixel = 0 card.Text = "" card.AutoButtonColor = false card.Active = true
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
	local lb = Instance.new("TextLabel", card)
	lb.Position = UDim2.new(0, 8, 0, 0) lb.Size = UDim2.new(1, -46, 1, 0) lb.BackgroundTransparency = 1 lb.Text = txt
	lb.TextXAlignment = Enum.TextXAlignment.Left lb.TextColor3 = Color3.fromRGB(220, 222, 228) lb.Font = Enum.Font.GothamMedium lb.TextSize = 10
	local sw = Instance.new("Frame", card)
	sw.AnchorPoint = Vector2.new(1, .5) sw.Position = UDim2.new(1, -6, .5, 0) sw.Size = UDim2.new(0, 34, 0, 16)
	sw.BackgroundColor3 = Color3.fromRGB(48, 52, 60) sw.BorderSizePixel = 0
	Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
	local kn = Instance.new("Frame", sw)
	kn.Size = UDim2.new(0, 12, 0, 12) kn.Position = UDim2.new(0, 2, .5, -6) kn.BackgroundColor3 = Color3.fromRGB(210, 215, 220) kn.BorderSizePixel = 0
	Instance.new("UICorner", kn).CornerRadius = UDim.new(1, 0)
	local function rf()
		local v = get()
		sw.BackgroundColor3 = v and Color3.fromRGB(95, 165, 125) or Color3.fromRGB(48, 52, 60)
		kn.Position = v and UDim2.new(1, -14, .5, -6) or UDim2.new(0, 2, .5, -6)
	end
	tap(card, function() set(not get()) rf() end) rf()
end

swCard(0, 0, "ESP Địch", function() return CFG.ESP end, function(v) CFG.ESP = v end)
swCard(0, 26, "ESP Bot", function() return CFG.BOT end, function(v) CFG.BOT = v if v then pcall(K.scanBots) end end)
swCard(0, 52, "Mũi tên ngoài MH", function() return CFG.OFF end, function(v) CFG.OFF = v end)
swCard(0, 78, "Khung xương", function() return CFG.SKEL end, function(v) CFG.SKEL = v end)
swCard(0, 104, "Vòng đầu", function() return CFG.HC end, function(v) CFG.HC = v end)
swCard(0, 130, "Đường chỉ", function() return CFG.SNAP end, function(v) CFG.SNAP = v end)
swCard(0, 156, "Thanh máu", function() return CFG.HP end, function(v) CFG.HP = v end)
swCard(210, 0, "Aimbot", function() return CFG.AIM end, function(v) CFG.AIM = v K.updFov() if not v then K.setLock(nil) end end)
swCard(210, 26, "Chống giật", function() return CFG.NR end, function(v) CFG.NR = v if v then pcall(applyNoRec, true) else restoreR() end end)

local extra = Instance.new("Frame", main)
extra.Position = UDim2.new(0, 12, 0, 290) extra.Size = UDim2.new(1, -24, 0, 24) extra.BackgroundTransparency = 1
local bp = Instance.new("TextButton", extra)
bp.Size = UDim2.new(0, 130, 0, 24) bp.BackgroundColor3 = Color3.fromRGB(42, 48, 58) bp.BorderSizePixel = 0
bp.Text = "Mục tiêu: " .. NAMES[CFG.BI] bp.TextColor3 = Color3.fromRGB(225, 230, 240) bp.Font = Enum.Font.GothamMedium bp.TextSize = 10 bp.AutoButtonColor = false bp.Active = true
Instance.new("UICorner", bp).CornerRadius = UDim.new(0, 6)
tap(bp, function() CFG.BI = CFG.BI % #BODY + 1 bp.Text = "Mục tiêu: " .. NAMES[CFG.BI] end)
local st = Instance.new("TextLabel", extra)
st.Position = UDim2.new(0, 140, 0, 0) st.Size = UDim2.new(1, -140, 0, 24) st.BackgroundTransparency = 1
st.TextColor3 = Color3.fromRGB(130, 135, 145) st.Font = Enum.Font.Gotham st.TextSize = 9 st.TextXAlignment = Enum.TextXAlignment.Right st.Text = "Bật Aimbot = tự khóa mục tiêu"

local function slider(x, y, w, txt, min, max, init, fmt, set)
	local h = Instance.new("Frame", main) h.Position = UDim2.new(0, x, 0, y) h.Size = UDim2.new(0, w, 0, 34) h.BackgroundTransparency = 1
	local lb = Instance.new("TextLabel", h) lb.Size = UDim2.new(1, -46, 0, 14) lb.BackgroundTransparency = 1 lb.Text = txt lb.TextColor3 = Color3.fromRGB(170, 175, 185) lb.Font = Enum.Font.Gotham lb.TextSize = 9 lb.TextXAlignment = Enum.TextXAlignment.Left
	local v = Instance.new("TextLabel", h) v.Position = UDim2.new(1, -42, 0, 0) v.Size = UDim2.new(0, 42, 0, 14) v.BackgroundColor3 = Color3.fromRGB(28, 30, 36) v.TextColor3 = Color3.fromRGB(230, 230, 230) v.Font = Enum.Font.GothamBold v.TextSize = 9 v.Text = fmt(init)
	Instance.new("UICorner", v).CornerRadius = UDim.new(0, 4)
	local bar = Instance.new("TextButton", h) bar.Position = UDim2.new(0, 0, 0, 24) bar.Size = UDim2.new(1, 0, 0, 10) bar.BackgroundColor3 = Color3.fromRGB(48, 52, 60) bar.BorderSizePixel = 0 bar.Text = "" bar.AutoButtonColor = false bar.Active = true
	local fill = Instance.new("Frame", bar) fill.Size = UDim2.new((init - min) / (max - min), 0, 0, 3) fill.Position = UDim2.new(0, 0, 0, 3) fill.BackgroundColor3 = Color3.fromRGB(130, 195, 155) fill.BorderSizePixel = 0
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local kn = Instance.new("Frame", bar) kn.AnchorPoint = Vector2.new(.5, .5) kn.Position = UDim2.new((init - min) / (max - min), 0, .5, 0) kn.Size = UDim2.new(0, 10, 0, 10) kn.BackgroundColor3 = Color3.fromRGB(130, 195, 155) kn.BorderSizePixel = 0
	Instance.new("UICorner", kn).CornerRadius = UDim.new(1, 0)
	local dr = false
	local function apply(px)
		local p = math.clamp((px - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local val = min + (max - min) * p
		fill.Size = UDim2.new(p, 0, 0, 3) kn.Position = UDim2.new(p, 0, .5, 0) v.Text = fmt(val) set(val)
	end
	bar.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dr = true apply(i.Position.X) end end)
	U.InputChanged:Connect(function(i) if dr and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then apply(i.Position.X) end end)
	U.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dr = false end end)
end

slider(12, 320, 206, "Tầm FOV", 50, 900, CFG.FOV, function(v) return tostring(math.floor(v)) end, function(v) CFG.FOV = math.floor(v) K.updFov() end)
slider(238, 320, 206, "Tầm ESP", 100, 1500, CFG.MAXD, function(v) return tostring(math.floor(v)) end, function(v) CFG.MAXD = math.floor(v) end)
slider(12, 356, 206, "Độ mượt Aim", 0.05, 1.00, CFG.SM, function(v) return string.format("%.2f", v) end, function(v) CFG.SM = v end)

local tip = Instance.new("TextLabel", main)
tip.Position = UDim2.new(0, 238, 0, 358) tip.Size = UDim2.new(0, 210, 0, 26) tip.BackgroundTransparency = 1
tip.TextColor3 = Color3.fromRGB(130, 135, 145) tip.Font = Enum.Font.Gotham tip.TextSize = 9 tip.TextXAlignment = Enum.TextXAlignment.Left tip.Text = "RightShift / K: bật tắt menu"

local btnGui = Instance.new("ScreenGui")
btnGui.Name = "KAIZO_BTN_GUI" btnGui.ResetOnSpawn = false btnGui.IgnoreGuiInset = true
btnGui.DisplayOrder = 999 btnGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling btnGui.Parent = pg

local kBtn = Instance.new("TextButton", btnGui)
kBtn.Name = "K_Toggle" kBtn.Size = UDim2.new(0, 48, 0, 48) kBtn.Position = UDim2.new(1, -72, .42, 0)
kBtn.BackgroundColor3 = Color3.fromRGB(24, 26, 31) kBtn.BorderSizePixel = 0 kBtn.Text = "K" kBtn.TextColor3 = Color3.fromRGB(170, 220, 185)
kBtn.Font = Enum.Font.GothamBold kBtn.TextSize = 18 kBtn.AutoButtonColor = false kBtn.Active = true kBtn.ZIndex = 50
Instance.new("UICorner", kBtn).CornerRadius = UDim.new(1, 0)
local kSt = Instance.new("UIStroke", kBtn) kSt.Color = Color3.fromRGB(120, 170, 140) kSt.Thickness = 1.5

local function toggleMenu()
	main.Visible = not main.Visible
end
dragOnly(kBtn, kBtn, toggleMenu)

task.spawn(function()
	while true do
		task.wait(.4)
		local tot, en = 0, 0
		for _, p in ipairs(P:GetPlayers()) do
			if p ~= P.LocalPlayer and p.Character and K.alive(p.Character) then
				tot += 1 if K.isEnemy(p) then en += 1 end
			end
		end
		local bc = 0
		if CFG.BOT then for _, b in ipairs(K.bots()) do if b.Parent and K.alive(b) then bc += 1 end end end
		local tm = K.myTeam()
		hudText.Text = "Người: " .. tot .. " | Địch: " .. en .. " | Bot: " .. bc .. " | Team: " .. (tm ~= nil and tostring(tm) or "Chưa vào trận")
	end
end)

U.InputBegan:Connect(function(i, pr)
	if pr then return end
	if i.KeyCode == Enum.KeyCode.RightShift or i.KeyCode == Enum.KeyCode.K then toggleMenu() end
end)

task.spawn(function() task.wait(2) if CFG.NR then pcall(applyNoRec, true) end end)
print("[kaizo] menu ok")
