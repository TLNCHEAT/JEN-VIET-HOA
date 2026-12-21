--// ============================================================
--//  FLOATING BUBBLE (kiểu "định vị" Free Fire) + MENU KÍNH MỜ
--//  Dán vào executor  |  kéo thả bong bóng, chạm để mở menu
--// ============================================================
local Players            = game:GetService("Players")
local UserInputService   = game:GetService("UserInputService")
local TweenService       = game:GetService("TweenService")
local lp                 = Players.LocalPlayer

local PARENT = (gethui and gethui()) or game:GetService("CoreGui")

-- ================== CONFIG ==================
local CFG = {
    accent      = Color3.fromRGB(0, 214, 255),   -- xanh cyan
    accent2     = Color3.fromRGB(138, 92, 255),  -- tím
    panelBg     = Color3.fromRGB(18, 18, 24),
    textColor   = Color3.fromRGB(235, 240, 250),
    dimText     = Color3.fromRGB(140, 148, 165),
    bubbleSize  = 54,
    snapMargin  = 14,
    menuWidth   = 288,
    menuHeight  = 366,
}
local ACCENT, ACCENT2 = CFG.accent, CFG.accent2
local TWEEN_FAST = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_SNAP = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- ================== HELPERS ==================
local function corner(o, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = r or UDim.new(0, 12)
    c.Parent = o
    return c
end
local function stroke(o, col, th, tr)
    local s = Instance.new("UIStroke")
    s.Color = col or ACCENT
    s.Thickness = th or 1
    s.Transparency = tr or 0.4
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = o
    return s
end
local function grad(o, c1, c2, rot)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(c1, c2)
    g.Rotation = rot or 90
    g.Parent = o
    return g
end
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end
local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end
local function viewport()
    local cam = workspace.CurrentCamera
    if cam then return cam.ViewportSize end
    return Vector2.new(1280, 720)
end

-- ================== ROOT ==================
local gui = Instance.new("ScreenGui")
gui.Name = "FFMenu_" .. tostring(math.random(100000, 999999))
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999
gui.Parent = PARENT

-- ================== SHADOW LAYER ==================
local function softShadow(parent, radius)
    for i = 1, 3 do
        local s = new("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.72 + i * 0.05,
            Size = UDim2.new(1, i * 8, 1, i * 8),
            Position = UDim2.new(0, -i * 4, 0, -i * 4),
            ZIndex = parent.ZIndex - 1,
            BorderSizePixel = 0,
        }, parent.Parent)
        corner(s, UDim.new(0, radius + i * 4))
    end
end

-- ================== BUBBLE (định vị) ==================
local kb = new("TextButton", {
    Name = "Bubble",
    Size = UDim2.fromOffset(CFG.bubbleSize, CFG.bubbleSize),
    Position = UDim2.new(1, -90, 0.5, -27),
    BackgroundColor3 = Color3.fromRGB(28, 28, 38),
    Text = "",
    AutoButtonColor = false,
    ClipsDescendants = true,
    ZIndex = 50,
}, gui)

corner(kb, UDim.new(1, 0))
stroke(kb, ACCENT, 1.6, 0.15)
local kbGrad = grad(kb, Color3.fromRGB(40, 42, 58), Color3.fromRGB(22, 22, 30), 135)

local glow = new("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = ACCENT,
    BackgroundTransparency = 0.55,
    ZIndex = 49,
    BorderSizePixel = 0,
}, gui)
glow.Position = kb.Position
corner(glow, UDim.new(1, 0))
stroke(glow, ACCENT, 2, 0.55)
grad(glow, ACCENT, ACCENT2, 90)

-- icon trong bong bóng
local icon = new("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = "✦",
    TextColor3 = Color3.fromRGB(245, 250, 255),
    TextScaled = true,
    Font = Enum.Font.GothamBold,
    ZIndex = 51,
}, kb)
new("UIPadding", { PaddingTop = UDim.new(0, 11), PaddingBottom = UDim.new(0, 11), PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) }, icon)

-- nhịp thở nhẹ cho glow
task.spawn(function()
    while gui.Parent do
        local t = TweenService:Create(glow, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { BackgroundTransparency = 0.75 })
        t:Play(); t.Completed:Wait()
        local t2 = TweenService:Create(glow, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { BackgroundTransparency = 0.45 })
        t2:Play(); t2.Completed:Wait()
    end
end)

-- ================== MENU PANEL ==================
local menu = new("Frame", {
    Name = "Menu",
    Size = UDim2.fromOffset(CFG.menuWidth, CFG.menuHeight),
    Position = UDim2.fromOffset(-1000, -1000),
    BackgroundColor3 = CFG.panelBg,
    BackgroundTransparency = 0.06,
    Visible = false,
    ClipsDescendants = false,
    ZIndex = 60,
}, gui)
corner(menu, UDim.new(0, 18))
stroke(menu, Color3.fromRGB(70, 76, 96), 1.4, 0.35)
grad(menu, Color3.fromRGB(30, 31, 42), Color3.fromRGB(14, 14, 20), 90)

-- viền gradient phát sáng
local edge = new("Frame", {
    Size = UDim2.new(1, 0, 0, 2),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    ZIndex = 62,
}, menu)
corner(edge, UDim.new(1, 0))
grad(edge, ACCENT, ACCENT2, 0)

-- header
local header = new("Frame", {
    Size = UDim2.new(1, 0, 0, 58),
    BackgroundTransparency = 1,
    ZIndex = 61,
}, menu)

new("TextLabel", {
    Text = "KAIZO HUB",
    Position = UDim2.fromOffset(18, 12),
    Size = UDim2.fromOffset(170, 20),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = CFG.textColor,
    ZIndex = 62,
}, header)

local sub = new("TextLabel", {
    Text = "v1 • floating menu",
    Position = UDim2.fromOffset(18, 30),
    Size = UDim2.fromOffset(170, 14),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = CFG.dimText,
    ZIndex = 62,
}, header)

local dot = new("Frame", {
    Size = UDim2.fromOffset(8, 8),
    Position = UDim2.new(1, -26, 0, 18),
    BackgroundColor3 = Color3.fromRGB(60, 230, 130),
    BorderSizePixel = 0,
    ZIndex = 62,
}, header)
corner(dot, UDim.new(1, 0))

-- nút đóng
local close = new("TextButton", {
    Text = "✕",
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -34, 0, 14),
    BackgroundColor3 = Color3.fromRGB(48, 48, 62),
    BackgroundTransparency = 0.35,
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    TextColor3 = Color3.fromRGB(220, 226, 240),
    AutoButtonColor = false,
    ZIndex = 63,
}, header)
corner(close, UDim.new(0, 9))

-- đường kẻ
new("Frame", {
    Size = UDim2.new(1, -36, 0, 1),
    Position = UDim2.fromOffset(18, 58),
    BackgroundColor3 = Color3.fromRGB(70, 76, 96),
    BackgroundTransparency = 0.4,
    BorderSizePixel = 0,
    ZIndex = 62,
}, menu)

-- vùng nội dung
local scroll = new("ScrollingFrame", {
    Position = UDim2.fromOffset(14, 68),
    Size = UDim2.new(1, -28, 1, -136),
    BackgroundTransparency = 1,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = ACCENT,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ZIndex = 62,
}, menu)

-- ================== ROW / TOGGLE ==================
local state = {}
local actions = {}

local function makeRow(parent, label, desc, defaultOn, onChanged)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundColor3 = Color3.fromRGB(30, 31, 42),
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        ZIndex = 62,
    }, parent)
    corner(row, UDim.new(0, 12))
    stroke(row, Color3.fromRGB(70, 76, 96), 1, 0.6)

    local lbl = new("TextLabel", {
        Text = label,
        Position = UDim2.fromOffset(12, 7),
        Size = UDim2.new(1, -74, 0, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = CFG.textColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 63,
    }, row)

    new("TextLabel", {
        Text = desc,
        Position = UDim2.fromOffset(12, 24),
        Size = UDim2.new(1, -74, 0, 14),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextColor3 = CFG.dimText,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 63,
    }, row)

    local track = new("TextButton", {
        Text = "",
        Size = UDim2.fromOffset(44, 22),
        Position = UDim2.new(1, -56, 0.5, -11),
        BackgroundColor3 = Color3.fromRGB(56, 58, 74),
        AutoButtonColor = false,
        ZIndex = 63,
    }, row)
    corner(track, UDim.new(1, 0))
    stroke(track, Color3.fromRGB(90, 96, 120), 1, 0.6)

    local knob = new("Frame", {
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.fromRGB(200, 205, 220),
        BorderSizePixel = 0,
        ZIndex = 64,
    }, track)
    corner(knob, UDim.new(1, 0))

    local on = defaultOn and true or false
    state[label] = on

    local function render()
        if on then
            TweenService:Create(track, TWEEN_FAST, { BackgroundColor3 = ACCENT }):Play()
            TweenService:Create(knob, TWEEN_FAST, { Position = UDim2.fromOffset(25, 3), BackgroundColor3 = Color3.new(1, 1, 1) }):Play()
        else
            TweenService:Create(track, TWEEN_FAST, { BackgroundColor3 = Color3.fromRGB(56, 58, 74) }):Play()
            TweenService:Create(knob, TWEEN_FAST, { Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.fromRGB(200, 205, 220) }):Play()
        end
    end
    render()

    track.MouseButton1Click:Connect(function()
        on = not on
        state[label] = on
        render()
        if onChanged then pcall(onChanged, on) end
    end)

    -- hover
    row.MouseEnter:Connect(function()
        TweenService:Create(row, TWEEN_FAST, { BackgroundTransparency = 0.15 }):Play()
    end)
    row.MouseLeave:Connect(function()
        TweenService:Create(row, TWEEN_FAST, { BackgroundTransparency = 0.35 }):Play()
    end)

    row.LayoutOrder = #parent:GetChildren()
    return row
end

local list = new("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, scroll)

-- ================== CONTENT ==================
makeRow(scroll, "ESP", "Hiện tên & khoảng cách", true, function(on)
    if actions.esp then pcall(actions.esp, on) end
end)
makeRow(scroll, "Aimbot", "Khóa mục tiêu gần nhất", false, function(on)
    if actions.aimbot then pcall(actions.aimbot, on) end
end)
makeRow(scroll, "Auto Farm", "Tự động farm mob/coin", false, function(on)
    if actions.farm then pcall(actions.farm, on) end
end)
makeRow(scroll, "Speed", "Tăng tốc di chuyển", false, function(on)
    if actions.speed then pcall(actions.speed, on) end
end)

-- nút footer
local foot = new("TextButton", {
    Text = "LƯU CẤU HÌNH",
    Size = UDim2.new(1, -28, 0, 34),
    Position = UDim2.new(0, 14, 1, -46),
    BackgroundColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = Color3.fromRGB(12, 12, 16),
    AutoButtonColor = false,
    ZIndex = 63,
}, menu)
corner(foot, UDim.new(0, 11))
grad(foot, ACCENT, ACCENT2, 20)
foot.MouseButton1Click:Connect(function()
    TweenService:Create(foot, TWEEN_FAST, { Size = UDim2.new(1, -34, 0, 30), Position = UDim2.new(0, 17, 1, -44) }):Play()
    task.wait(0.08)
    TweenService:Create(foot, TWEEN_FAST, { Size = UDim2.new(1, -28, 0, 34), Position = UDim2.new(0, 14, 1, -46) }):Play()
end)

-- ================== HIỂN THỊ MENU CẠNH BONG BÓNG ==================
local menuOpen = false
local function placeMenu()
    local vp = viewport()
    local bp = kb.AbsolutePosition
    local bs = kb.AbsoluteSize
    local x
    if bp.X + bs.X / 2 > vp.X / 2 then
        x = bp.X - CFG.menuWidth - 12
    else
        x = bp.X + bs.X + 12
    end
    x = clamp(x, 8, vp.X - CFG.menuWidth - 8)
    local y = clamp(bp.Y + bs.Y / 2 - CFG.menuHeight / 2, 44, vp.Y - CFG.menuHeight - 44)
    menu.Position = UDim2.fromOffset(x, y)
end

local function openMenu()
    if menuOpen then return end
    menuOpen = true
    placeMenu()
    menu.Visible = true
    menu.Size = UDim2.fromOffset(CFG.menuWidth * 0.92, CFG.menuHeight * 0.92)
    menu.BackgroundTransparency = 1
    TweenService:Create(menu, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(CFG.menuWidth, CFG.menuHeight),
        BackgroundTransparency = 0.06,
    }):Play()
    TweenService:Create(kb, TWEEN_FAST, { Rotation = 45 }):Play()
    TweenService:Create(glow, TWEEN_FAST, { BackgroundTransparency = 0.85 }):Play()
end

local function closeMenu()
    if not menuOpen then return end
    menuOpen = false
    local t = TweenService:Create(menu, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = UDim2.fromOffset(CFG.menuWidth * 0.9, CFG.menuHeight * 0.9),
        BackgroundTransparency = 1,
    })
    t:Play()
    t.Completed:Connect(function()
        if not menuOpen then menu.Visible = false end
    end)
    TweenService:Create(kb, TWEEN_FAST, { Rotation = 0 }):Play()
end

close.MouseButton1Click:Connect(closeMenu)

-- ================== KÉO THẢ + SNAP MÉP (kiểu định vị FF) ==================
local dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, false

kb.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging, dragInput, dragStart, startPos, moved = true, input, input.Position, kb.Position, false
        TweenService:Create(kb, TWEEN_FAST, { Size = UDim2.fromOffset(CFG.bubbleSize + 6, CFG.bubbleSize + 6) }):Play()
        TweenService:Create(glow, TWEEN_FAST, { BackgroundTransparency = 0.3 }):Play()
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        if delta.Magnitude > 8 then moved = true end
        local vp = viewport()
        local nx = clamp(startPos.X.Offset + delta.X, 6, vp.X - kb.AbsoluteSize.X - 6)
        local ny = clamp(startPos.Y.Offset + delta.Y, 40, vp.Y - kb.AbsoluteSize.Y - 110)
        kb.Position = UDim2.fromOffset(nx, ny)
        glow.Position = kb.Position
        if menuOpen then placeMenu() end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if dragging and input == dragInput then
        dragging = false
        local wasMoved = moved
        local vp = viewport()
        local pos = kb.AbsolutePosition
        local targetX = CFG.snapMargin
        if pos.X + kb.AbsoluteSize.X / 2 > vp.X / 2 then
            targetX = vp.X - CFG.bubbleSize - CFG.snapMargin
        end
        local targetY = clamp(pos.Y, 40, vp.Y - CFG.bubbleSize - 110)
        TweenService:Create(kb, TWEEN_SNAP, {
            Position = UDim2.fromOffset(targetX, targetY),
            Size = UDim2.fromOffset(CFG.bubbleSize, CFG.bubbleSize),
        }):Play()
        TweenService:Create(glow, TWEEN_SNAP, { Position = UDim2.fromOffset(targetX, targetY), BackgroundTransparency = 0.55 }):Play()
        if menuOpen then
            task.delay(0.12, placeMenu)
        end
        if not wasMoved then
            if menuOpen then closeMenu() else openMenu() end
        end
    end
end)

-- ================== API cho bố gắn code thật ==================
local API = {}
API.gui       = gui
API.bubble    = kb
API.menu      = menu
API.state     = state
API.actions   = actions         -- gán: API.actions.esp = function(on) ... end
API.open      = openMenu
API.close     = closeMenu
API.toggle    = function() if menuOpen then closeMenu() else openMenu() end end
getgenv().KaizoUI = API

print("[KaizoUI] Sẵn sàng — bong bóng nổi đã hiện, chạm để mở menu.")