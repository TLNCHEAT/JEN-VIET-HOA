local P=game:GetService("Players")local R=game:GetService("RunService")
local W=game:GetService("Workspace")local U=game:GetService("UserInputService")
local C=W.CurrentCamera local LP=P.LocalPlayer

local CFG={
ESP=true,ESP_P=true,ESP_B=false,MAXD=1500,TEAM=true,
C_ENE=Color3.fromRGB(255,60,60),C_ALLY=Color3.fromRGB(60,255,60),C_BOT=Color3.fromRGB(255,180,0),
AIM=false,AIM_KEY=Enum.KeyCode.E,AIM_FOV=150,AIM_SM=0.15,AIM_VIS=false,AIM_TEAM=true,
MY_TEAM=nil}

local function getTeam(plr)
if not plr then return nil end
local c=plr.Character
if c then
local t=c:GetAttribute("TeamId")if t==nil then t=c:GetAttribute("Team")end
if t~=nil then return t end end
local t=plr:GetAttribute("TeamId")if t==nil then t=plr:GetAttribute("Team")end
if t~=nil then return t end
if plr.Team then return plr.Team.TeamId end
return nil end

local function myTeamId()
if CFG.MY_TEAM~=nil then return CFG.MY_TEAM end
return getTeam(LP) end

local function sameteam(o)
if not o or o==LP then return false end
local mt=myTeamId()local ot=getTeam(o)
if mt~=nil and ot~=nil then return tostring(mt)==tostring(ot) end
return false end

local function hum(c)return c and c:FindFirstChildOfClass("Humanoid")end
local function alive(c)local h=hum(c)return h and h.Health>0 end
local function part(c)if not c then return end
local p=c:FindFirstChild("Head")if p and p:IsA("BasePart")then return p end
for _,n in ipairs({"UpperTorso","Torso","HumanoidRootPart"})do
local x=c:FindFirstChild(n)if x and x:IsA("BasePart")then return x end end end
local function ischar(c)for _,p in ipairs(P:GetPlayers())do if p.Character==c then return p end end end
local function vis(c,pt)if not pt then return false end
local q=RaycastParams.new()q.FilterType=Enum.RaycastFilterType.Exclude
q.FilterDescendantsInstances={c}if LP.Character then table.insert(q.FilterDescendantsInstances,LP.Character)end
return W:Raycast(C.CFrame.Position,pt.Position-C.CFrame.Position,q)==nil end

for _,d in ipairs(W:GetDescendants())do
if d.Name=="EH"or d.Name=="EB"then d:Destroy()end end
local og=LP.PlayerGui:FindFirstChild("AG")if og then og:Destroy()end

local E={}
local function mk(c,col)
local h=Instance.new("Highlight",c)h.Name="EH"h.FillColor=col h.OutlineColor=col
h.FillTransparency=.55 h.Adornee=c
local b=Instance.new("BillboardGui",c)b.Name="EB"b.Size=UDim2.new(0,160,0,38)
b.StudsOffset=Vector3.new(0,3.5,0)b.AlwaysOnTop=true b.Adornee=c
local nm=Instance.new("TextLabel",b)nm.Size=UDim2.new(1,0,0,18)nm.BackgroundTransparency=1
nm.Text=c.Name nm.TextColor3=col nm.Font=Enum.Font.GothamBold nm.TextSize=12 nm.TextStrokeTransparency=.3
local hp=Instance.new("TextLabel",b)hp.Position=UDim2.new(0,0,0,18)hp.Size=UDim2.new(1,0,0,16)
hp.BackgroundTransparency=1 hp.TextColor3=Color3.new(1,1,1)hp.Font=Enum.Font.Gotham hp.TextSize=10 hp.TextStrokeTransparency=.3
return{h=h,b=b,n=nm,hp=hp}end

local function del(d)if d.h and d.h.Parent then d.h:Destroy()end if d.b and d.b.Parent then d.b:Destroy()end end
local function clr()for _,d in pairs(E)do del(d)end E={}end

R.Heartbeat:Connect(function()
if not CFG.ESP then if next(E)then clr()end return end
local mc=LP.Character local mr=mc and mc:FindFirstChild("HumanoidRootPart")
local mp=mr and mr.Position or C.CFrame.Position
for c,d in pairs(E)do if not c.Parent or not alive(c)then del(d)E[c]=nil end end
if CFG.ESP_P then
for _,p in ipairs(P:GetPlayers())do
if p~=LP and p.Character and alive(p.Character)then
local c=p.Character local al=CFG.TEAM and sameteam(p)
local col=al and CFG.C_ALLY or CFG.C_ENE
if not E[c]then E[c]=mk(c,col)end
local d=E[c]d.h.FillColor=col d.h.OutlineColor=col d.n.TextColor3=col
d.n.Text=(al and"[ALLY] "or"[ENEMY] ")..p.Name.." ["..tostring(getTeam(p)).."]"
local h=hum(c)local rt=c:FindFirstChild("HumanoidRootPart")or part(c)
local dist=rt and(rt.Position-mp).Magnitude or 0
if dist>CFG.MAXD then d.h.Enabled=false d.b.Enabled=false
else d.h.Enabled=true d.b.Enabled=true
d.hp.Text=math.floor(h.Health).." HP | "..math.floor(dist).."m" end end end end
if CFG.ESP_B then
for c,d in pairs(E)do if not ischar(c)then
local rt=c:FindFirstChild("HumanoidRootPart")or part(c)
local h=hum(c)if rt and h then
local dist=(rt.Position-mp).Magnitude
d.h.Enabled=dist<=CFG.MAXD d.b.Enabled=dist<=CFG.MAXD
d.hp.Text=math.floor(h.Health).." HP | "..math.floor(dist).."m"
d.n.Text="[BOT] "..c.Name end end end end
end)

task.spawn(function()while true do task.wait(2)
if CFG.ESP and CFG.ESP_B then
local pc={}for _,p in ipairs(P:GetPlayers())do if p.Character then pc[p.Character]=true end end
for _,o in ipairs(W:GetDescendants())do
if o:IsA("Model")and not pc[o]then
local h=o:FindFirstChildOfClass("Humanoid")
if h and h.Health>0 and not E[o]then E[o]=mk(o,CFG.C_BOT)end end end end end end)

local aiming=false

local function find()
local sc=Vector2.new(C.ViewportSize.X/2,C.ViewportSize.Y/2)local rad=CFG.AIM_FOV/2
local best,bd
local function cc(c)if not alive(c)then return end local pt=part(c)if not pt then return end
if CFG.AIM_VIS and not vis(c,pt)then return end
local s,on=C:WorldToViewportPoint(pt.Position)if not on then return end
local dx,dy=s.X-sc.X,s.Y-sc.Y local dd=math.sqrt(dx*dx+dy*dy)
if dd<=rad and(not bd or dd<bd)then best,bd=c,dd end end
for _,p in ipairs(P:GetPlayers())do
if p~=LP and p.Character and not(CFG.AIM_TEAM and sameteam(p))then cc(p.Character)end end
for c in pairs(E)do if c.Parent and not ischar(c)then cc(c)end end
return best end

R:BindToRenderStep("AimCam",Enum.RenderPriority.Camera.Value+1,function()
if not CFG.AIM or not aiming then return end
if not LP.Character or not alive(LP.Character)then return end
local t=find()if not t then return end local pt=part(t)if not pt then return end
local s=C:WorldToViewportPoint(pt.Position)local c=C.ViewportSize/2
local sm=CFG.AIM_SM if sm<=0 then sm=.05 end
if U.TouchEnabled or not mousemoverel then
C.CFrame=C.CFrame:Lerp(CFrame.lookAt(C.CFrame.Position,pt.Position),sm*.6)
else
mousemoverel((s.X-c.X)*sm,(s.Y-c.Y)*sm) end end)

U.InputBegan:Connect(function(i,pr)if pr then return end
if i.KeyCode==CFG.AIM_KEY then aiming=true end
if i.KeyCode==Enum.KeyCode.R then CFG.AIM=not CFG.AIM print("Aim:"..tostring(CFG.AIM))end
if i.KeyCode==Enum.KeyCode.RightShift then
local g=LP.PlayerGui:FindFirstChild("AG")
if g then local f=g:FindFirstChild("Main")if f then f.Visible=not f.Visible end end end end)
U.InputEnded:Connect(function(i)if i.KeyCode==CFG.AIM_KEY then aiming=false end end)

local function gui()
local g=Instance.new("ScreenGui",LP:WaitForChild("PlayerGui"))
g.Name="AG"g.ResetOnSpawn=false
local m=Instance.new("Frame",g)m.Name="Main"
m.Size=UDim2.new(0,210,0,235)m.Position=UDim2.new(0,10,.25,0)
m.BackgroundColor3=Color3.fromRGB(18,18,24)m.BackgroundTransparency=.1
m.Active=true m.Draggable=true
Instance.new("UICorner",m).CornerRadius=UDim.new(0,10)
local t=Instance.new("TextLabel",m)t.Size=UDim2.new(1,0,0,26)
t.BackgroundTransparency=1 t.Text="DROPZONE AIM+ESP"
t.TextColor3=Color3.fromRGB(0,200,255)t.Font=Enum.Font.GothamBold t.TextSize=14

local function tog(txt,y,get,set)
local b=Instance.new("TextButton",m)b.Size=UDim2.new(.9,0,0,22)
b.Position=UDim2.new(.05,0,0,y)b.TextColor3=Color3.new(1,1,1)
b.Font=Enum.Font.Gotham b.TextSize=11
Instance.new("UICorner",b).CornerRadius=UDim.new(0,4)
local function rf()local v=get()b.Text=txt..": "..(v and"ON"or"OFF")
b.BackgroundColor3=v and Color3.fromRGB(0,130,90)or Color3.fromRGB(40,40,50)end
b.MouseButton1Click:Connect(function()set(not get())rf()end)rf()end

tog("ESP",28,function()return CFG.ESP end,function(v)CFG.ESP=v if not v then clr()end end)
tog("ESP Bots",52,function()return CFG.ESP_B end,function(v)CFG.ESP_B=v end)
tog("Aimbot",76,function()return CFG.AIM end,function(v)CFG.AIM=v end)
tog("Team Check",100,function()return CFG.TEAM end,function(v)CFG.TEAM=v CFG.AIM_TEAM=v end)

local tb=Instance.new("TextButton",m)tb.Size=UDim2.new(.9,0,0,22)
tb.Position=UDim2.new(.05,0,0,124)tb.BackgroundColor3=Color3.fromRGB(40,80,130)
tb.TextColor3=Color3.new(1,1,1)tb.Font=Enum.Font.Gotham tb.TextSize=11
Instance.new("UICorner",tb).CornerRadius=UDim.new(0,4)
local function rft()
local mt=myTeamId()
tb.Text="My Team: "..(CFG.MY_TEAM==nil and("Auto("..tostring(mt)..")")or tostring(CFG.MY_TEAM))end
tb.MouseButton1Click:Connect(function()
if CFG.MY_TEAM==nil then CFG.MY_TEAM=1
elseif CFG.MY_TEAM==1 then CFG.MY_TEAM=2
else CFG.MY_TEAM=nil end rft()end)
rft()

local ab=Instance.new("TextButton",m)ab.Size=UDim2.new(.9,0,0,30)
ab.Position=UDim2.new(.05,0,0,152)ab.Text="HOLD AIM"
ab.BackgroundColor3=Color3.fromRGB(0,80,160)ab.TextColor3=Color3.new(1,1,1)
ab.Font=Enum.Font.GothamBold ab.TextSize=12
Instance.new("UICorner",ab).CornerRadius=UDim.new(0,6)
ab.MouseButton1Down:Connect(function()aiming=true end)
ab.MouseButton1Up:Connect(function()aiming=false end)
ab.MouseLeave:Connect(function()aiming=false end)

local hb=Instance.new("TextButton",m)hb.Size=UDim2.new(.9,0,0,22)
hb.Position=UDim2.new(.05,0,0,190)hb.Text="X"
hb.BackgroundColor3=Color3.fromRGB(180,40,40)hb.TextColor3=Color3.new(1,1,1)
hb.Font=Enum.Font.GothamBold hb.TextSize=13
Instance.new("UICorner",hb).CornerRadius=UDim.new(0,4)
hb.MouseButton1Click:Connect(function()m.Visible=false end)

local kb=Instance.new("TextButton",g)kb.Name="OpenK"
kb.Size=UDim2.new(0,42,0,42)
kb.Position=UDim2.new(1,-55,.45,0)
kb.Text="K"
kb.BackgroundColor3=Color3.fromRGB(0,140,95)
kb.TextColor3=Color3.new(1,1,1)
kb.Font=Enum.Font.GothamBold kb.TextSize=20
kb.Active=true kb.Draggable=true
Instance.new("UICorner",kb).CornerRadius=UDim.new(0,21)
kb.MouseButton1Click:Connect(function()m.Visible=not m.Visible end)
end
pcall(gui)
print("[AG] Loaded | MyTeamId="..tostring(myTeamId()))
