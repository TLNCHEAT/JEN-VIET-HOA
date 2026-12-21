-- DROPZONE v10 (ESP viền xuyên tường + phân màu sau tường | Silent Aim có Wall Check chỉnh được | No Recoil cũ)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = workspace
local LP = Players.LocalPlayer

local CFG = {
	ESP = true,
	BOT = true,
	SILENT = false,       -- bật tay sau khi vào trận
	WALL_CHECK = true,    -- TRUE = không aim sau tường
	NR = false,
	MAX_DIST = 900,
	FOV = 220,
	TARGET_PART = 1       -- 1: Đầu, 2: Ngực, 3: Chân
}

local PARTS = {{"Head"}, {"UpperTorso", "Torso"}, {"HumanoidRootPart", "LowerTorso"}}
local PART_NAMES = {"Đầu", "Ngực", "Chân"}

local function humOf(m) return m and m:FindFirstChildOfClass("Humanoid") end
local function alive(m) local h = humOf(m) return h and h.Health > 0 end
local function rootOf(m)
	return m and (m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("LowerTorso") or m:FindFirstChild("Torso") or m:FindFirstChildWhichIsA("BasePart"))
end
local function headOf(m) return m and (m:FindFirstChild("Head") or rootOf(m)) end
local function teamOf(p)
	if not p then return nil end
	local c = p.Character
	if c and c:GetAttribute("TeamId") ~= nil then return c:GetAttribute("TeamId") end
	if p:GetAttribute("TeamId") ~= nil then return p:GetAttribute("TeamId") end
	return p.Team and p.Team.Name or nil
end
local function enemyOf(p)
	if not p or p == LP then return false end
	local a, b = teamOf(LP), teamOf(p)
	if a == nil or b == nil then return true end
	return tostring(a) ~= tostring(b)
end

-- Dọn UI & ESP cũ
local pg = LP:WaitForChild("PlayerGui")
for _, n in ipairs({"DZ_FOV_G", "DZ_FALLBACK_GUI", "DZ_FALLBACK_BTN"}) do
	local o = pg:FindFirstChild(n) if o then o:Destroy() end
end
for _, v in ipairs(Workspace:GetDescendants()) do
	if v.Name == "DZ_HL" or v.Name == "DZ_TG" then pcall(function() v:Destroy() end) end
end

-- Raycast check tường (dùng chung cho cả ESP và Silent Aim, chạy NGOÀI hook)
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
local function canSee(origin, pt, model)
	if not pt or not model then return false end
	local ignore = {}
	if LP.Character then ignore[#ignore + 1] = LP.Character end
	wallParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(origin, pt.Position - origin, wallParams)
	return (not hit) or hit.Instance:IsDescendantOf(model) or hit.Instance.Transparency >= 0.85
end

-- ================= NO RECOIL (GIỮ NGUYÊN) =================
local orig = {}
local NR_KEYS = {"recoil", "kick", "kickmul", "kickdamp", "kickspeed", "climb", "shake", "sway", "spread", "aimpunch", "pattern"}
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
	seen[t] = true
	orig[t] = orig[t] or {}
	local st = orig[t]
	for k, v in pairs(t) do
		local z = force or isNRKey(k)
		if type(v) == "number" and z then
			if st[k] == nil then st[k] = v end
			pcall(function() t[k] = 0 end)
		elseif typeof(v) == "Vector2" and z then
			if st[k] == nil then st[k] = v end
			pcall(function() t[k] = Vector2.zero end)
		elseif typeof(v) == "Vector3" and z then
			if st[k] == nil then st[k] = v end
			pcall(function() t[k] = Vector3.zero end)
		elseif type(v) == "table" then
			zeroTable(v, seen, force or z)
		end
	end
end
local function restoreR()
	for t, st in pairs(orig) do
		if not isFrozen(t) then
			for k, v in pairs(st) do pcall(function() t[k] = v end) end
		end
	end
end
local function applyNoRec()
	if not CFG.NR then return end
	local seen = {}
	local rel = ReplicatedStorage:FindFirstChild("RELOCATED_MODULES")
	local sys = rel and rel:FindFirstChild("Systems")
	if not sys then return end
	local paths = {
		{"Gameplay", "WeaponSystem", "SystemPackage", "RecoilPatterns"},
		{"Gameplay", "WeaponSystem", "SystemPackage", "WeaponStats"},
		{"Gameplay", "WeaponSystem", "SystemPackage", "WeaponConfig"},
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

-- ================= QUÉT BOT (GIỚI HẠN 35 CON ĐỂ NHẸ) =================
local bots = {}
local function scanBots()
	local out, pc = {}, {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then pc[p.Character] = true end end
	for _, o in ipairs(Workspace:GetDescendants()) do
		if #out >= 35 then break end
		if o:IsA("Model") and not pc[o] and alive(o) and rootOf(o) then
			out[#out + 1] = o
		end
	end
	bots = out
end
scanBots()

-- ================= ESP ĐỊNH VỊ MỚI (VIỀN + TAG + PHÂN MÀU SAU TƯỜNG) =================
local tracked = {}
local function clearEsp(m)
	if not m then return end
	local hl = m:FindFirstChild("DZ_HL") if hl then hl:Destroy() end
	local h = headOf(m)
	local tg = h and h:FindFirstChild("DZ_TG") if tg then tg:Destroy() end
end
local function attachEsp(m, isBot, dist, visible)
	local h = headOf(m) if not h then return end
	-- Xanh lá = địch thấy rõ | Đỏ = địch sau tường | Vàng = bot thấy rõ | Cam = bot sau tường
	local col
	if isBot then
		col = visible and Color3.fromRGB(255, 220, 60) or Color3.fromRGB(255, 130, 35)
	else
		col = visible and Color3.fromRGB(60, 255, 130) or Color3.fromRGB(255, 65, 65)
	end

	local hl = m:FindFirstChild("DZ_HL")
	if not hl then
		hl = Instance.new("Highlight")
		hl.Name = "DZ_HL"
		hl.FillTransparency = 0.78
		hl.OutlineTransparency = 0.1
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Parent = m
	end
	hl.FillColor = col
	hl.OutlineColor = col

	local tg = h:FindFirstChild("DZ_TG")
	if not tg then
		tg = Instance.new("BillboardGui", h)
		tg.Name = "DZ_TG"
		tg.Adornee = h
		tg.AlwaysOnTop = true
		tg.Size = UDim2.new(0, 150, 0, 20)
		tg.StudsOffset = Vector3.new(0, 2.4, 0)
		tg.MaxDistance = CFG.MAX_DIST
		local lb = Instance.new("TextLabel", tg)
		lb.Name = "L"
		lb.Size = UDim2.fromScale(1, 1)
		lb.BackgroundTransparency = 1
		lb.Font = Enum.Font.GothamBold
		lb.TextSize = 11
		lb.TextStrokeTransparency = 0.2
		lb.TextStrokeColor3 = Color3.new(0, 0, 0)
	end
	local lb = tg:FindFirstChild("L")
	if lb then
		local hm = humOf(m)
		local tagVis = visible and "●" or "○"
		lb.TextColor3 = col
		lb.Text = string.format("%s %s%s · %dHP · %dm", tagVis, isBot and "BOT " or "", m.Name, hm and math.floor(hm.Health) or 0, math.floor(dist / 3.14))
	end
end

task.spawn(function()
	local n = 0
	while true do
		task.wait(0.22)
		n += 1
		if n % 25 == 0 and CFG.BOT then pcall(scanBots) end
		local cam = Workspace.CurrentCamera
		local mr = LP.Character and rootOf(LP.Character)
		local mp = mr and mr.Position or (cam and cam.CFrame.Position) or Vector3.zero
		local origin = cam and cam.CFrame.Position or mp
		local seen = {}
		if CFG.ESP then
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP and p.Character and alive(p.Character) and enemyOf(p) then
					local r = rootOf(p.Character)
					if r then
						local d = (r.Position - mp).Magnitude
						if d <= CFG.MAX_DIST then
							seen[p.Character] = true tracked[p.Character] = true
							attachEsp(p.Character, false, d, canSee(origin, headOf(p.Character), p.Character))
						end
					end
				end
			end
			if CFG.BOT then
				for _, b in ipairs(bots) do
					if b.Parent and alive(b) then
						local r = rootOf(b)
						if r then
							local d = (r.Position - mp).Magnitude
							if d <= CFG.MAX_DIST then
								seen[b] = true tracked[b] = true
								attachEsp(b, true, d, canSee(origin, headOf(b), b))
							end
						end
					end
				end
			end
		end
		for m in pairs(tracked) do if not seen[m] then clearEsp(m) tracked[m] = nil end end
	end
end)

-- ================= FOV + SILENT AIM (CACHE NGOÀI HOOK, CÓ WALL CHECK) =================
local fovGui = Instance.new("ScreenGui", pg)
fovGui.Name = "DZ_FOV_G" fovGui.IgnoreGuiInset = true fovGui.ResetOnSpawn = false fovGui.DisplayOrder = 4
local ring = Instance.new("Frame", fovGui)
ring.AnchorPoint = Vector2.new(0.5, 0.5) ring.Position = UDim2.fromScale(0.5, 0.5) ring.BackgroundTransparency = 1 ring.Visible = false
Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
local ringSt = Instance.new("UIStroke", ring) ringSt.Color = Color3.fromRGB(120, 235, 185) ringSt.Thickness = 1.3 ringSt.Transparency = 0.35
local function syncFov() ring.Size = UDim2.new(0, CFG.FOV, 0, CFG.FOV) ring.Visible = CFG.SILENT end
syncFov()

local cachedTargetPos = nil
local function pickPart(m)
	for _, n in ipairs(PARTS[CFG.TARGET_PART] or {}) do
		local p = m:FindFirstChild(n) if p and p:IsA("BasePart") then return p end
	end
	return headOf(m) or rootOf(m)
end

local lastCheck = 0
RunService.Heartbeat:Connect(function()
	if not CFG.SILENT then cachedTargetPos = nil return end
	if tick() - lastCheck < 0.06 then return end
	lastCheck = tick()

	local cam = Workspace.CurrentCamera
	local mc = LP.Character
	local mr = mc and alive(mc) and rootOf(mc)
	if not cam or not mr then cachedTargetPos = nil return end

	local origin = cam.CFrame.Position
	local ctr = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
	local rad = CFG.FOV * 0.5
	local bestPos, bestDist = nil, math.huge

	local function test(m, ok)
		if not ok or not alive(m) then return end
		local r = rootOf(m)
		if not r or (r.Position - mr.Position).Magnitude > CFG.MAX_DIST then return end
		local pt = pickPart(m)
		if not pt then return end
		local v, on = cam:WorldToViewportPoint(pt.Position)
		if not on or v.Z <= 1 then return end
		local d = (Vector2.new(v.X, v.Y) - ctr).Magnitude
		if d <= rad and d < bestDist then
			if (not CFG.WALL_CHECK) or canSee(origin, pt, m) then
				bestPos, bestDist = pt.Position, d
			end
		end
	end

	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and p.Character then test(p.Character, enemyOf(p)) end
	end
	if CFG.BOT then
		for _, b in ipairs(bots) do if b.Parent then test(b, true) end end
	end
	cachedTargetPos = bestPos
end)

if not getgenv().DZ_SAFE_HOOK and type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
	getgenv().DZ_SAFE_HOOK = true
	local oldNamecall
	oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
		if not checkcaller() and CFG.SILENT and cachedTargetPos and self == Workspace then
			local method = getnamecallmethod()
			if method == "Raycast" then
				local origin, dir = ...
				if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and dir.Magnitude > 25 then
					local delta = cachedTargetPos - origin
					if delta.Magnitude > 2 and delta.Magnitude <= CFG.MAX_DIST then
						return oldNamecall(self, origin, delta.Unit * math.max(dir.Magnitude, delta.Magnitude + 4), select(3, ...))
					end
				end
			end
		end
		return oldNamecall(self, ...)
	end)
end

-- ================= MENU + NÚT K =================
local g = Instance.new("ScreenGui", pg) g.Name = "DZ_FALLBACK_GUI" g.IgnoreGuiInset = true g.ResetOnSpawn = false g.DisplayOrder = 50
local f = Instance.new("Frame", g)
f.AnchorPoint = Vector2.new(0.5, 0.5) f.Position = UDim2.fromScale(0.5, 0.5) f.Size = UDim2.new(0, 290, 0, 266)
f.BackgroundColor3 = Color3.fromRGB(16, 18, 23) f.BorderSizePixel = 0 f.Visible = false
Instance.new("UICorner", f).CornerRadius = UDim.new(0, 12)
Instance.new("UIListLayout", f).Padding = UDim.new(0, 6)
local pad = Instance.new("UIPadding", f) pad.PaddingTop = UDim.new(0, 12) pad.PaddingLeft = UDim.new(0, 12) pad.PaddingRight = UDim.new(0, 12)

local function mkSw(txt, key, cb)
	local b = Instance.new("TextButton", f) b.Size = UDim2.new(1, 0, 0, 30) b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBold b.TextSize = 12 b.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	local function rf()
		b.Text = txt .. ": " .. (CFG[key] and "ON" or "OFF")
		b.BackgroundColor3 = CFG[key] and Color3.fromRGB(38, 112, 78) or Color3.fromRGB(31, 35, 44)
	end
	rf()
	b.Activated:Connect(function() CFG[key] = not CFG[key] rf() if cb then pcall(cb, CFG[key]) end end)
end
mkSw("ESP", "ESP")
mkSw("ESP Bot", "BOT", scanBots)
mkSw("Silent Aim", "SILENT", syncFov)
mkSw("Wall Check (ko aim sau tường)", "WALL_CHECK")
mkSw("No Recoil", "NR", function(v) if v then applyNoRec() else restoreR() end end)

local partBtn = Instance.new("TextButton", f) partBtn.Size = UDim2.new(1, 0, 0, 30) partBtn.BorderSizePixel = 0
partBtn.BackgroundColor3 = Color3.fromRGB(44, 50, 62) partBtn.Font = Enum.Font.GothamBold partBtn.TextSize = 12 partBtn.TextColor3 = Color3.new(1, 1, 1)
Instance.new("UICorner", partBtn).CornerRadius = UDim.new(0, 8)
local function rfPart() partBtn.Text = "Vùng aim: " .. PART_NAMES[CFG.TARGET_PART] end
rfPart()
partBtn.Activated:Connect(function() CFG.TARGET_PART = (CFG.TARGET_PART % #PARTS) + 1 rfPart() end)

local bg = Instance.new("ScreenGui", pg) bg.Name = "DZ_FALLBACK_BTN" bg.IgnoreGuiInset = true bg.ResetOnSpawn = false bg.DisplayOrder = 999
local kb = Instance.new("TextButton", bg) kb.Size = UDim2.new(0, 48, 0, 48) kb.Position = UDim2.new(1, -72, 0.42, 0)
kb.BackgroundColor3 = Color3.fromRGB(16, 18, 23) kb.Text = "K" kb.TextColor3 = Color3.fromRGB(130, 230, 180)
kb.Font = Enum.Font.GothamBold kb.TextSize = 18
Instance.new("UICorner", kb).CornerRadius = UDim.new(1, 0)
local ai, sp, su, mv = nil, nil, nil, false
kb.InputBegan:Connect(function(i) if not ai and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) then ai, sp, su, mv = i, i.Position, kb.Position, false end end)
UserInputService.InputChanged:Connect(function(i) if i == ai then local d = i.Position - sp if d.Magnitude > 10 then mv = true end if mv then kb.Position = UDim2.new(su.X.Scale, su.X.Offset + d.X, su.Y.Scale, su.Y.Offset + d.Y) end end end)
UserInputService.InputEnded:Connect(function(i) if i == ai then local w = mv ai, mv = nil, false if not w then f.Visible = not f.Visible end end end)
