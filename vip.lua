local P=game:GetService("Players")local R=game:GetService("RunService")
local W=game:GetService("Workspace")local U=game:GetService("UserInputService")
local C=W.CurrentCamera local LP=P.LocalPlayer

local CFG={
ESP=true,ESP_P=true,ESP_B=true,MAXD=1500,TEAM=true,
C_ENE=Color3.fromRGB(255,60,60),C_ALLY=Color3.fromRGB(60,255,60),C_BOT=Color3.fromRGB(255,180,0),
AIM=false,AIM_KEY=Enum.KeyCode.E,AIM_FOV=150,AIM_SM=0.15,AIM_VIS=false,AIM_TEAM=true,
SPD=false,SPD_VAL=60,SPD_M="walkspeed",SPD_STEP=1.5,SPD_KEY=Enum.KeyCode.LeftShift,SPD_HOLD=false,
GUI_KEY=Enum.KeyCode.RightShift,T_AIM=Enum.KeyCode.R,T_SPD=Enum.KeyCode.T,
}

local function sameteam(o)if not o or o==LP then return false end
if LP.Team and o.Team and LP.Team==o.Team then return true end
if LP.TeamColor and o.TeamColor and LP.TeamColor==o.TeamColor then return true end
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

for _,d in ipairs(W:GetDescendants())do if d.Name=="EH"or d.Name=="EB"then d:Destroy()end end
local og=LP.PlayerGui:FindFirstChild("AG")if og then og:Destroy()end

local E={}
local function mk(c,col)
local h=Instance.new("Highlight",c)h.Name="EH"h.FillColor=col h.OutlineColor=col
h.FillTransparency=0.55 h.Adornee=c
local b=Instance.new("BillboardGui",c)b.Name="EB"b.Size=UDim2.new(0,150,0,46)
b.StudsOffset=Vector3.new(0,3.5,0)b.AlwaysOnTop=true b.Adornee=c
local nm=Instance.new("TextLabel",b)nm.Size=UDim2.new(1,0,0,16)nm.BackgroundTransparency=1
nm.Text=c.Name nm.TextColor3=col nm.Font=Enum.Font.GothamBold nm.TextSize=13 nm.TextStrokeTransparency=.3
local hp=Instance.new("TextLabel",b)hp.Position=UDim2.new(0,0,0,16)hp.Size=UDim2.new(1,0,0,14)
hp.BackgroundTransparency=1 hp.TextColor3=Color3.new(1,1,1)hp.Font=Enum.Font.Gotham hp.TextSize=11 hp.TextStrokeTransparency=.3
local ds=Instance.new("TextLabel",b)ds.Position=UDim2.new(0,0,0,31)ds.Size=UDim2.new(1,0,0,14)
ds.BackgroundTransparency=1 ds.TextColor3=Color3.new(1,1,1)ds.Font=Enum.Font.Gotham ds.TextSize=10 ds.TextStrokeTransparency=.3
return{h=h,b=b,n=nm,hp=hp,d=ds}end

local function del(d)if d.h and d.h.Parent then d.h:Destroy()end if d.b and d.b.Parent then d.b:Destroy()end end
local function clr()for _,d in pairs(E)do del(d)end E={}end
local function upd(c,d,mp)local h=hum(c)local rt=c:FindFirstChild("HumanoidRootPart")or part(c)
if not rt or not h then return end local dist=(rt.Position-mp).Magnitude
if dist>CFG.MAXD then d.h.Enabled=false d.b.Enabled=false return end
d.h.Enabled=true d.b.Enabled=true
d.hp.Text=string.format("%d/%d",math.floor(h.Health),math.floor(h.MaxHealth))
d.d.Text=("["..math.floor(dist).."]")end

R.Heartbeat:Connect(function()
if not CFG.ESP then if next(E)then clr()end return end
local mc=LP.Character local mr=mc and mc:FindFirstChild("HumanoidRootPart")
local mp=mr and mr.Position or C.CFrame.Position
for c,d in pairs(E)do if not c.Parent or not alive(c)then del(d)E[c]=nil end end
if CFG.ESP_P then for _,p in ipairs(P:GetPlayers())do
if p~=LP and p.Character and alive(p.Character)then
local c=p.Character local al=CFG.TEAM and sameteam(p)
local col=al and CFG.C_ALLY or CFG.C_ENE
if not E[c]then E[c]=mk(c,col)end
local d=E[c]d.h.FillColor=col d.h.OutlineColor=col d.n.TextColor3=col
d.n.Text=(al and "[A] "or"")..p.Name upd(c,d,mp)end end end
if CFG.ESP_B then for c,d in pairs(E)do if not ischar(c)then upd(c,d,mp)end end end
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
for _,p in ipairs(P:GetPlayers())do if p~=LP and p.Character and not(CFG.AIM_TEAM and sameteam(p))then cc(p.Character)end end
for c in pairs(E)do if c.Parent and not ischar(c)then cc(c)end end
return best end

R.RenderStepped:Connect(function()
if not CFG.AIM or not aiming then return end
if not LP.Character or not alive(LP.Character)then return end
local t=find()if not t then return end local pt=part(t)if not pt then return end
local s=C:WorldToViewportPoint(pt.Position)local c=C.ViewportSize/2
local sm=CFG.AIM_SM if sm<=0 then sm=.05 end
if mousemoverel then mousemoverel((s.X-c.X)*sm,(s.Y-c.Y)*sm)else
C.CFrame=C.CFrame:Lerp(CFrame.lookAt(C.CFrame.Position,pt.Position),sm*.5)end end)
local sk=false local ow={}
local function rest()local c=LP.Character local h=hum(c)
if h and ow[h]then h.WalkSpeed=ow[h]ow[h]=nil end end

local function spd_walk()local c=LP.Character local h=hum(c)if not h then return end
if not ow[h]then ow[h]=h.WalkSpeed end
if CFG.SPD_HOLD and not sk then h.WalkSpeed=ow[h]or 16
else h.WalkSpeed=CFG.SPD_VAL end end

local function spd_cf()if CFG.SPD_HOLD and not sk then return end
local c=LP.Character local r=c and c:FindFirstChild("HumanoidRootPart")
local h=hum(c)if not r or not h then return end
local d=h.MoveDirection if d.Magnitude<.01 then return end
r.CFrame=r.CFrame+d.Unit*CFG.SPD_STEP end

R.Heartbeat:Connect(function()
if not CFG.SPD then rest()return end
if CFG.SPD_M=="walkspeed"then spd_walk()
elseif CFG.SPD_M=="cframe"then spd_cf()end end)

LP.CharacterAdded:Connect(function(c)ow={}c:WaitForChild("Humanoid",5)end)

U.InputBegan:Connect(function(i,pr)if pr then return end
if i.KeyCode==CFG.AIM_KEY then aiming=true end
if i.KeyCode==CFG.SPD_KEY then sk=true end
if i.KeyCode==CFG.T_AIM then CFG.AIM=not CFG.AIM print("Aim:"..tostring(CFG.AIM))end
if i.KeyCode==CFG.T_SPD then CFG.SPD=not CFG.SPD if not CFG.SPD then rest()end
print("Speed:"..tostring(CFG.SPD))end
if i.KeyCode==CFG.GUI_KEY then local g=LP.PlayerGui:FindFirstChild("AG")
if g then local f=g:FindFirstChildWhichIsA("Frame")if f then f.Visible=not f.Visible end end end
end)

U.InputEnded:Connect(function(i)
if i.KeyCode==CFG.AIM_KEY then aiming=false end
if i.KeyCode==CFG.SPD_KEY then sk=false end end)

local function gui()
local g=Instance.new("ScreenGui",LP:WaitForChild("PlayerGui"))
g.Name="AG"g.ResetOnSpawn=false
local m=Instance.new("Frame",g)m.Size=UDim2.new(0,230,0,270)
m.Position=UDim2.new(0,12,0.3,0)m.BackgroundColor3=Color3.fromRGB(18,18,24)
m.BackgroundTransparency=.1 m.Active=true m.Draggable=true
Instance.new("UICorner",m).CornerRadius=UDim.new(0,10)
local t=Instance.new("TextLabel",m)t.Size=UDim2.new(1,0,0,28)t.BackgroundTransparency=1
t.Text="ESP + Aim + Speed"t.TextColor3=Color3.fromRGB(0,200,255)
t.Font=Enum.Font.GothamBold t.TextSize=15

local function tog(txt,y,get,set)
local b=Instance.new("TextButton",m)b.Size=UDim2.new(.9,0,0,24)
b.Position=UDim2.new(.05,0,0,y)b.TextColor3=Color3.new(1,1,1)
b.Font=Enum.Font.Gotham b.TextSize=12
Instance.new("UICorner",b).CornerRadius=UDim.new(0,5)
local function rf()local v=get()b.Text=txt..": "..(v and"ON"or"OFF")
b.BackgroundColor3=v and Color3.fromRGB(0,130,90)or Color3.fromRGB(40,40,50)end
b.MouseButton1Click:Connect(function()set(not get())rf()end)rf()end

tog("ESP",32,function()return CFG.ESP end,function(v)CFG.ESP=v if not v then clr()end end)
tog("ESP Bots",60,function()return CFG.ESP_B end,function(v)CFG.ESP_B=v end)
tog("Aimbot",88,function()return CFG.AIM end,function(v)CFG.AIM=v end)
tog("Speed",116,function()return CFG.SPD end,function(v)CFG.SPD=v if not v then rest()end end)
tog("Speed Hold",144,function()return CFG.SPD_HOLD end,function(v)CFG.SPD_HOLD=v end)

local mb=Instance.new("TextButton",m)mb.Size=UDim2.new(.9,0,0,24)
mb.Position=UDim2.new(.05,0,0,172)mb.BackgroundColor3=Color3.fromRGB(40,80,130)
mb.TextColor3=Color3.new(1,1,1)mb.Font=Enum.Font.Gotham mb.TextSize=12
Instance.new("UICorner",mb).CornerRadius=UDim.new(0,5)
mb.Text="Method: "..CFG.SPD_M
mb.MouseButton1Click:Connect(function()
CFG.SPD_M=CFG.SPD_M=="walkspeed"and"cframe"or"walkspeed"
mb.Text="Method: "..CFG.SPD_M end)

local sl=Instance.new("TextLabel",m)sl.Size=UDim2.new(.9,0,0,20)
sl.Position=UDim2.new(.05,0,0,200)sl.BackgroundTransparency=1
sl.Text="Speed: "..CFG.SPD_VAL sl.TextColor3=Color3.fromRGB(200,200,200)
sl.Font=Enum.Font.Gotham sl.TextSize=12

local mn=Instance.new("TextButton",m)mn.Size=UDim2.new(.15,0,0,22)
mn.Position=UDim2.new(.05,0,0,222)mn.Text="-"mn.BackgroundColor3=Color3.fromRGB(80,40,40)
mn.TextColor3=Color3.new(1,1,1)mn.Font=Enum.Font.GothamBold mn.TextSize=14
Instance.new("UICorner",mn).CornerRadius=UDim.new(0,4)

local pl=Instance.new("TextButton",m)pl.Size=UDim2.new(.15,0,0,22)
pl.Position=UDim2.new(.8,0,0,222)pl.Text="+"pl.BackgroundColor3=Color3.fromRGB(40,80,40)
pl.TextColor3=Color3.new(1,1,1)pl.Font=Enum.Font.GothamBold pl.TextSize=14
Instance.new("UICorner",pl).CornerRadius=UDim.new(0,4)

mn.MouseButton1Click:Connect(function()CFG.SPD_VAL=math.max(16,CFG.SPD_VAL-10)sl.Text="Speed: "..CFG.SPD_VAL end)
pl.MouseButton1Click:Connect(function()CFG.SPD_VAL=math.min(500,CFG.SPD_VAL+10)sl.Text="Speed: "..CFG.SPD_VAL end)
end
pcall(gui)
print("[AG] Loaded | RShift=GUI | E=aim | LShift=spd | R/T=toggle")
