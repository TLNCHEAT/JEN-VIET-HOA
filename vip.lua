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
local targetLock, lockTime = nil, 0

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
local function playerOf(ch) for _, p in ipairs(P:GetPlayers()) do if p.Character == ch then return p end end end

local FT = Enum.RaycastFilterType.Exclude
pcall(function() if not FT then FT = Enum.RaycastFilterType.Blacklist end end)
local function rayC(f, t, ch)
	local q = RaycastParams.new() q.FilterType = FT
	local fi = {ch} if LP.Character then table.insert(fi, LP.Character) end
	q.FilterDescendantsInstances = fi pcall(function() q.RespectCanCollide = true end)
	local r = W:Raycast(f, t - f, q)
	return (not r) or (r.Instance and r.Instance.Transparency >= 0.9)
end
local function isVis(ch, pt)
	if not pt then return false end
	local cam = W.CurrentCamera if not cam then return false end
	if rayC(cam.CFrame.Position, pt.Position, ch) then return true end
	local lh = LP.Character and LP.Character:FindFirstChild("Head")
	return lh and rayC(lh.Position, pt.Position, ch) or false
end
local function partBy(ch, names)
	for _, n in ipairs(names) do
		local p = ch:FindFirstChild(n)
		if p and p:IsA("BasePart") and isVis(ch, p) then return p end
	end
end
local function getPart(ch)
	local bp = BODY[CFG.BI] if bp then local p = partBy(ch, bp) if p then return p end end
	for _, bp2 in ipairs(BODY) do local p = partBy(ch, bp2) if p then return p end end
end

local pg = LP:WaitForChild("PlayerGui")
for _, n in ipairs({"DZ_FOV", "KAIZO_GUI"}) do local o = pg:FindFirstChild(n) if o then o:Destroy() end end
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

local bots = {}
local function scanBots()
	local l, pc = {}, {}
	for _, p in ipairs(P:GetPlayers()) do if p.Character then pc[p.Character] = true end end
	for _, o in ipairs(W:GetDescendants()) do
		if o:IsA("Model") and not pc[o] then
			local h = o:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then table.insert(l, o) end
		end
	end
	bots = l
end
scanBots()
task.spawn(function() while true do task.wait(5) if CFG.ESP and CFG.BOT then pcall(scanBots) end end end)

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
LP.CharacterAdded:Connect(function() targetLock, lockTime = nil, 0 end)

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
	for _, v in ipairs(ch:GetDescendants()) do
		if v:IsA("BasePart") and v.Name ~= "HumanoidRootPart" and v.Position.Y > by then by = v.Position.Y b = v end
	end
	return b
end
local function GetRoot(ch)
	return ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("LowerTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChildWhichIsA("BasePart")
end
local function getBounds3D(ch)
	local r, h = GetRoot(ch), GetHead(ch)
	if not r and not h then return nil end
	local pos = r and r.Position or h.Position
	local cf = r and r.CFrame or CFrame.new(pos)
	local minY, maxY, found = math.huge, -math.huge, false
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			local half = d.Size * 0.5
			local y0, y1 = d.Position.Y - half.Y, d.Position.Y + half.Y
			if y0 < minY then minY = y0 end
			if y1 > maxY then maxY = y1 end
			found = true
		end
	end
	if not found then
		minY, maxY = pos.Y - 3.0, pos.Y + 2.6
	elseif h then
		maxY = math.max(maxY, h.Position.Y + h.Size.Y * 0.55)
	end
	return Vector3.new(cf.Position.X, maxY + 0.15, cf.Position.Z), Vector3.new(cf.Position.X, minY - 0.1, cf.Position.Z)
end
local function Box(ch)
	local topW, botW = getBounds3D(ch)
	if not topW or not botW then return nil end
	local t, ton = TS(topW)
	local b, bon = TS(botW)
	if not ton and not bon then return nil end
	local topY, botY = math.min(t.Y, b.Y), math.max(t.Y, b.Y)
	local hh = botY - topY
	if hh < 8 or hh > 2500 then return nil end
	local cx = (t.X + b.X) * 0.5
	local w = math.clamp(hh * 0.52, 12, 460)
	return cx - w * 0.5, topY, w, hh
end
local function HPCol(p)
	if p > .6 then return Color3.fromRGB(50, 255, 50) elseif p > .3 then return Color3.fromRGB(255, 180, 0) else return Color3.fromRGB(255, 50, 50) end
end
local function GetHP(ch) local h = hum(ch) return h and h.Health or 100, h and h.MaxHealth or 100 end
local function calcArrow(cam, wp, vp)
	local c = Vector2.new(vp.X / 2, vp.Y / 2)
	local rel = cam.CFrame:PointToObjectSpace(wp)
	local dir = Vector2.new(rel.X, -rel.Y)
	if dir.Magnitude < .5 then dir = rel.Z > 0 and Vector2.new(0, 1) or Vector2.new(0, -1) end
	dir = dir.Unit
	return c + dir * (math.min(vp.X, vp.Y) / 2 - 80), dir
end

local useTri = false
if D and D.new then
	local ok, t = pcall(function() return D.new("Triangle") end)
	if ok and t then pcall(function() t:Remove() end) useTri = true end
end
local function DN(t, p)
	if not D then return nil end
	local ok, d = pcall(D.new, t) if not ok or not d then return nil end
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
local function hide(o)
	for _, k in ipairs({"bo", "b", "n", "d", "hbg", "hf", "ht"}) do if o[k] then o[k].Visible = false end end
	if o.sk then for _, l in ipairs(o.sk) do l.Visible = false end end
	for _, k in ipairs({"hc", "sn", "tl", "ar", "ad"}) do if o[k] then o[k].Visible = false end end
end
local function del(o)
	for _, k in ipairs({"bo", "b", "n", "d", "hbg", "hf", "ht", "hc", "sn", "tl", "ar", "ad"}) do if o[k] then pcall(function() o[k]:Remove() end) end end
	if o.sk then for _, l in ipairs(o.sk) do pcall(function() l:Remove() end) end end
end

local function upd(ch, o, col, isBot, cam, mp)
	if not D or not o or not o.b or not alive(ch) then hide(o) return end
	local r, h = GetRoot(ch), GetHead(ch) if not r or not h then hide(o) return end
	local distStuds = (r.Position - mp).Magnitude if distStuds > CFG.MAXD then hide(o) return end
	local vp = cam.ViewportSize local anchorPos = h.Position local hs, hon = TS(anchorPos) local m = 36
	local inside = hon and hs.X > m and hs.X < vp.X - m and hs.Y > m and hs.Y < vp.Y - m
	if not inside then
		for _, k in ipairs({"bo", "b", "n", "d", "hbg", "hf", "ht"}) do if o[k] then o[k].Visible = false end end
		if o.sk then for _, l in ipairs(o.sk) do l.Visible = false end end
		if o.hc then o.hc.Visible = false end if o.sn then o.sn.Visible = false end
		if CFG.OFF then
			if not o.tl then o.tl = DN("Line", {Visible = false, Thickness = 3}) end
			if not o.ad then o.ad = DN("Text", {Visible = false, Size = 12, Center = true, Outline = true, OutlineColor = Color3.new()}) end
			if not o.ar then o.ar = useTri and DN("Triangle", {Visible = false, Filled = true}) or DN("Line", {Visible = false, Thickness = 3}) end
			local pos, dir = calcArrow(cam, anchorPos, vp) local per = Vector2.new(-dir.Y, dir.X)
			if o.tl then o.tl.Color = col o.tl.From = pos - dir * 18 o.tl.To = pos o.tl.Visible = true end
			if o.ar then
				o.ar.Color = col
				if useTri then o.ar.PointA = pos + dir * 12 o.ar.PointB = pos - dir * 4 + per * 7 o.ar.PointC = pos - dir * 4 - per * 7
				else o.ar.From = pos - dir * 4 o.ar.To = pos + dir * 10 end
				o.ar.Visible = true
			end
			if o.ad then o.ad.Color = col o.ad.Position = pos + Vector2.new(0, 14) o.ad.Text = math.floor(distStuds / 3.14) .. "m" o.ad.Visible = true end
		else
			for _, k in ipairs({"tl", "ar", "ad"}) do if o[k] then o[k].Visible = false end end
		end
		return
	end
	for _, k in ipairs({"tl", "ar", "ad"}) do if o[k] then o[k].Visible = false end end
	local x, y, w, hh = Box(ch) if not x then hide(o) return end
	local tc = (targetLock == ch) and Color3.fromRGB(255, 50, 50) or col
	o.bo.Position = Vector2.new(x - 1, y - 1) o.bo.Size = Vector2.new(w + 2, hh + 2) o.bo.Visible = true
	o.b.Color = tc o.b.Position = Vector2.new(x, y) o.b.Size = Vector2.new(w, hh) o.b.Visible = true
	if CFG.HP then
		local cur, max = GetHP(ch) local p = math.clamp(cur / math.max(max, 1), 0, 1)
		local bw, bx = 4, x - 7 local fh = math.max(1, math.floor(hh * p))
		o.hbg.Position = Vector2.new(bx, y) o.hbg.Size = Vector2.new(bw, hh) o.hbg.Visible = true
		o.hf.Position = Vector2.new(bx, y + (hh - fh)) o.hf.Size = Vector2.new(bw, fh) o.hf.Color = HPCol(p) o.hf.Visible = true
		o.ht.Text = math.floor(cur) .. "hp" o.ht.Position = Vector2.new(bx + bw * 0.5, math.max(6, y - 14)) o.ht.Visible = true
	else o.hbg.Visible = false o.hf.Visible = false o.ht.Visible = false end
	local cx = x + w * 0.5
	o.n.Text = (isBot and "[BOT] " or "") .. ch.Name o.n.Color = col o.n.Position = Vector2.new(cx, math.max(6, y - 16)) o.n.Visible = true
	o.d.Text = "[" .. math.floor(distStuds / 3.14) .. "m]" o.d.Position = Vector2.new(cx, math.min(vp.Y - 14, y + hh + 2)) o.d.Visible = true
	if CFG.SKEL then
		if not o.sk then o.sk = {} for i = 1, 6 do o.sk[i] = DN("Line", {Visible = false, Thickness = 1.5, Transparency = .15}) end end
		local bn, hd = {}, ch:FindFirstChild("Head")
		local ut, lt = ch:FindFirstChild("UpperTorso"), ch:FindFirstChild("LowerTorso")
		if ut and lt then
			if hd then table.insert(bn, {hd, ut}) end table.insert(bn, {ut, lt})
			for _, n in ipairs({"LeftUpperLeg", "RightUpperLeg"}) do local z = ch:FindFirstChild(n) if z then table.insert(bn, {lt, z}) end end
			for _, n in ipairs({"LeftUpperArm", "RightUpperArm"}) do local z = ch:FindFirstChild(n) if z then table.insert(bn, {ut, z}) end end
		else
			local t = ch:FindFirstChild("Torso") or r if hd and t then table.insert(bn, {hd, t}) end
			for _, n in ipairs({"Left Arm", "Right Arm", "Left Leg", "Right Leg"}) do local z = ch:FindFirstChild(n) if z and t then table.insert(bn, {t, z}) end end
		end
		for i = 1, 6 do
			local l, pt = o.sk[i], bn[i]
			if l and pt and pt[1].Parent and pt[2].Parent then
				local ap, aon = TS(pt[1].Position) local bp, bon = TS(pt[2].Position)
				if aon and bon then l.Color = col l.From = ap l.To = bp l.Visible = true else l.Visible = false end
			elseif l then l.Visible = false end
		end
	elseif o.sk then for _, l in ipairs(o.sk) do l.Visible = false end end
	if CFG.HC then
		if not o.hc then o.hc = DN("Circle", {Visible = false, Thickness = 2, Filled = false}) end
		local hp2, hon2 = TS(h.Position)
		if hon2 then o.hc.Color = col o.hc.Position = hp2 o.hc.Radius = math.clamp(hh * .11, 6, 26) o.hc.Visible = true else o.hc.Visible = false end
	elseif o.hc then o.hc.Visible = false end
	if CFG.SNAP then
		if not o.sn then o.sn = DN("Line", {Visible = false, Thickness = 1}) end
		o.sn.Color = col o.sn.From = Vector2.new(vp.X * 0.5, vp.Y) o.sn.To = Vector2.new(cx, y + hh) o.sn.Visible = true
	elseif o.sn then o.sn.Visible = false end
end

pcall(function() R:UnbindFromRenderStep("DZ_ESP") end)
R:BindToRenderStep("DZ_ESP", Enum.RenderPriority.Last.Value + 3, function()
	if not D then return end
	local cam = W.CurrentCamera if not cam then return end
	local mc = LP.Character local mr = mc and GetRoot(mc) local mp = mr and mr.Position or cam.CFrame.Position
	for ch, o in pairs(E) do if not ch.Parent or not alive(ch) then del(o) E[ch] = nil end end
	if not CFG.ESP then for _, o in pairs(E) do hide(o) end return end
	local mt, seen = myTeam(), {}
	for _, p in ipairs(P:GetPlayers()) do
		if p ~= LP and p.Character and alive(p.Character) and (mt == nil or isEnemy(p)) then
			local ch = p.Character seen[ch] = true
			if not E[ch] then E[ch] = mk(ch, Color3.fromRGB(255, 60, 60), false) end
			upd(ch, E[ch], Color3.fromRGB(255, 60, 60), false, cam, mp)
		end
	end
	if CFG.BOT then
		for _, b in ipairs(bots) do
			if b.Parent and alive(b) then
				seen[b] = true
				if not E[b] then E[b] = mk(b, Color3.fromRGB(255, 180, 0), true) end
				upd(b, E[b], Color3.fromRGB(255, 180, 0), true, cam, mp)
			end
		end
	end
	for ch, o in pairs(E) do if not seen[ch] then hide(o) end end
end)

local touchingCam = false
U.TouchStarted:Connect(function(input, gp)
	if gp then return end
	local cam = W.CurrentCamera
	if cam and input.Position.X > cam.ViewportSize.X * 0.45 then touchingCam = true end
end)
U.TouchEnded:Connect(function() touchingCam = false end)

local function botAllowed(b) return GetRoot(b) ~= nil end
local function validLock()
	if not targetLock or not targetLock.Parent or not alive(targetLock) then targetLock = nil return false end
	local pl = playerOf(targetLock)
	if pl then
		if myTeam() ~= nil and not isEnemy(pl) then targetLock = nil return false end
	elseif not CFG.BOT or not botAllowed(targetLock) then
		targetLock = nil return false
	end
	local mc = LP.Character
	if mc then
		local mr, tr = GetRoot(mc), GetRoot(targetLock)
		if mr and tr and (tr.Position - mr.Position).Magnitude > CFG.MAXD then targetLock = nil return false end
	end
	return true
end
local function isFiniteVec3(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function aimPoint(ch)
	if not ch then return nil end
	local root = GetRoot(ch)
	local head = ch:FindFirstChild("Head")
	local torso = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
	local idx = CFG.BI or 1
	local pt = idx == 1 and (head or torso or root) or idx == 2 and (torso or root or head) or (root or torso or head)
	if not pt or not pt:IsA("BasePart") then return nil end
	if root and root:IsA("BasePart") and math.abs(pt.Position.Y - root.Position.Y) > 6 then return root end
	return pt
end
local function findT()
	local cam = W.CurrentCamera if not cam then return nil end
	local sc = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
	local rad, best, bd = CFG.FOV * 0.5, nil, nil
	local mt = myTeam()
	local function cc(ch)
		if not alive(ch) then return end
		local pt = aimPoint(ch) if not pt then return end
		local v, on = cam:WorldToViewportPoint(pt.Position) if not on or v.Z <= 0 then return end
		local dd = (Vector2.new(v.X, v.Y) - sc).Magnitude
		if dd <= rad and (not bd or dd < bd) then best, bd = ch, dd end
	end
	for _, p in ipairs(P:GetPlayers()) do
		if p ~= LP and p.Character and (mt == nil or isEnemy(p)) then cc(p.Character) end
	end
	if CFG.BOT then
		for _, b in ipairs(bots) do if b.Parent and botAllowed(b) then cc(b) end end
	end
	return best
end
local lastAimLook = nil
local function setCam(pos, al)
	local cam = W.CurrentCamera
	if not cam or not isFiniteVec3(pos) then return end
	local origin = cam.CFrame.Position
	if not isFiniteVec3(origin) then return end
	local dist = (pos - origin).Magnitude
	if dist < 2 or dist > CFG.MAXD then return end
	local dir = (pos - origin).Unit
	local pitch = math.asin(math.clamp(dir.Y, -0.82, 0.82))
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 1e-4 then return end
	local clampedDir = (flat.Unit * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)).Unit
	local want = CFrame.lookAt(origin, origin + clampedDir)
	local curCf = cam.CFrame
	local base = (lastAimLook and curCf.LookVector:Dot(lastAimLook.LookVector) > 0.2) and curCf or CFrame.lookAt(origin, origin + curCf.LookVector)
	local alpha = touchingCam and math.min(al * 0.2, 0.1) or math.clamp(al, 0.05, 0.45)
	cam.CFrame = CFrame.lookAt(origin, origin + base:Lerp(want, alpha).LookVector)
	lastAimLook = cam.CFrame
end
pcall(function() R:UnbindFromRenderStep("DZ_CAM") end)
R:BindToRenderStep("DZ_CAM", Enum.RenderPriority.Camera.Value + 2, function()
	local cam, mc = W.CurrentCamera, LP.Character
	if not cam or not mc or not alive(mc) then lastAimLook = nil return end
	if not CFG.AIM then targetLock = nil lastAimLook = nil return end
	if not validLock() then targetLock = findT() lockTime = tick() end
	local pt = targetLock and aimPoint(targetLock)
	if pt then setCam(pt.Position, CFG.SM) else lastAimLook = nil end
end)

getgenv().KAIZO_P1 = {CFG = CFG, BODY = BODY, NAMES = NAMES, pg = pg, P = P, U = U, RS = RS, myTeam = myTeam, isEnemy = isEnemy, alive = alive, scanBots = scanBots, bots = function() return bots end, updFov = updFov, setLock = function(v) targetLock = v end}
local K = getgenv().KAIZO_P1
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
local function applyNoRec()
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
	if type(getgc) == "function" then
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
task.spawn(function() while true do task.wait(2) if CFG.NR then pcall(applyNoRec) end end end)

local function tap(btn, fn)
	local last = 0
	btn.Activated:Connect(function() if tick() - last < .2 then return end last = tick() pcall(fn) end)
end
local function dragOnly(h, obj, onClick)
	local dn, mv, ds, sp = false, false
	h.InputBegan:Connect(function(i)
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
		if dn and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType.Touch) then
			dn = false if not mv and onClick then pcall(onClick) end
		end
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
swCard(210, 26, "Chống giật", function() return CFG.NR end, function(v) CFG.NR = v if v then pcall(applyNoRec) else restoreR() end end)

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

local kBtn = Instance.new("TextButton", gui)
kBtn.Name = "K_Toggle" kBtn.Size = UDim2.new(0, 44, 0, 44) kBtn.Position = UDim2.new(1, -64, .42, 0)
kBtn.BackgroundColor3 = Color3.fromRGB(24, 26, 31) kBtn.BorderSizePixel = 0 kBtn.Text = "K" kBtn.TextColor3 = Color3.fromRGB(170, 220, 185)
kBtn.Font = Enum.Font.GothamBold kBtn.TextSize = 18 kBtn.AutoButtonColor = false kBtn.Active = true kBtn.ZIndex = 30
Instance.new("UICorner", kBtn).CornerRadius = UDim.new(1, 0)
local kSt = Instance.new("UIStroke", kBtn) kSt.Color = Color3.fromRGB(120, 170, 140) kSt.Thickness = 1.5
dragOnly(kBtn, kBtn, function() main.Visible = not main.Visible end)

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
	if i.KeyCode == Enum.KeyCode.RightShift or i.KeyCode == Enum.KeyCode.K then main.Visible = not main.Visible end
end)

task.spawn(function() task.wait(2) if CFG.NR then pcall(applyNoRec) end end)
print("[Kaizo Hub v9 - Full Patch] Team=" .. tostring(K.myTeam()))
