local P=game:GetService("Players")local R=game:GetService("RunService")
local W=game:GetService("Workspace")local U=game:GetService("UserInputService")
local RS=game:GetService("ReplicatedStorage")local LP=P.LocalPlayer

local CFG={ESP=true,BOT=true,MAXD=1500,
AIM=false,HEAD=true,FIRE_AIM=true,FOV=150,WALL=true,NO_REC=true}

local aiming=false
local snapUntil=0
local locked=nil

local function getTeam(p)
if not p then return nil end
local c=p.Character
if c then
local t=c:GetAttribute("TeamId")
if t~=nil then return t end
t=c:GetAttribute("Team")
if t~=nil then return t end end
local t=p:GetAttribute("TeamId")
if t~=nil then return t end
t=p:GetAttribute("Team")
if t~=nil then return t end
return nil end

local function myTeam()return getTeam(LP)end
local function isEnemy(p)
if not p or p==LP then return false end
local a,b=myTeam(),getTeam(p)
if a==nil or b==nil then return false end
return tostring(a)~=tostring(b) end

local function hum(c)return c and c:FindFirstChildOfClass("Humanoid")end
local function alive(c)local h=hum(c)return h and h.Health>0 end
local function isPlayerChar(ch)
for _,p in ipairs(P:GetPlayers())do
if p.Character==ch then return p end end
return nil end

local FT=Enum.RaycastFilterType.Exclude
pcall(function() if not FT then FT=Enum.RaycastFilterType.Blacklist end end)

local function rayClear(from,to,ch)
local q=RaycastParams.new()
q.FilterType=FT
local filt={ch}
if LP.Character then table.insert(filt,LP.Character)end
q.FilterDescendantsInstances=filt
pcall(function() q.RespectCanCollide=true end)
local r=W:Raycast(from,to-from,q)
if not r then return true end
return r.Instance and r.Instance.Transparency>=0.9 end

local function isVis(ch,pt)
if not pt then return false end
local cam=W.CurrentCamera
if rayClear(cam.CFrame.Position,pt.Position,ch)then return true end
local lh=LP.Character and LP.Character:FindFirstChild("Head")
if lh then return rayClear(lh.Position,pt.Position,ch)end
return false end

local function getPart(ch,wall)
local names
if CFG.HEAD then
names={"Head","UpperTorso","Torso","HumanoidRootPart"}
else
names={"UpperTorso","Torso","HumanoidRootPart","Head"} end
for _,n in ipairs(names)do
local p=ch:FindFirstChild(n)
if p and p:IsA("BasePart")then
if not wall or isVis(ch,p)then return p end end end
return nil end

for _,d in ipairs(W:GetDescendants())do
if d.Name=="EH"or d.Name=="EB"or d.Name=="BEH"or d.Name=="BEB"then d:Destroy()end end
for _,n in ipairs({"DZ_GUI","DZ_FOV"})do
local o=LP.PlayerGui:FindFirstChild(n)if o then o:Destroy()end end

local fovGui=Instance.new("ScreenGui")
fovGui.Name="DZ_FOV"fovGui.IgnoreGuiInset=true fovGui.ResetOnSpawn=false
fovGui.DisplayOrder=5 fovGui.Parent=LP:WaitForChild("PlayerGui")
local ring=Instance.new("Frame")
ring.BackgroundTransparency=1
ring.AnchorPoint=Vector2.new(.5,.5)
ring.Position=UDim2.fromScale(.5,.5)
ring.Size=UDim2.new(0,CFG.FOV,0,CFG.FOV)
ring.Visible=false
ring.Parent=fovGui
Instance.new("UICorner",ring).CornerRadius=UDim.new(1,0)
local stk=Instance.new("UIStroke",ring)
stk.Color=Color3.fromRGB(255,255,255)stk.Thickness=1.5 stk.Transparency=.25
local function updFov()
ring.Size=UDim2.new(0,CFG.FOV,0,CFG.FOV)
ring.Visible=CFG.AIM end
updFov()

local E={}
local function mk(c,col,isBot)
local h=Instance.new("Highlight",c)
h.Name=isBot and"BEH"or"EH"
h.FillColor=col h.OutlineColor=col
h.FillTransparency=.55 h.Adornee=c
local b=Instance.new("BillboardGui",c)
b.Name=isBot and"BEB"or"EB"
b.Size=UDim2.new(0,150,0,34)
b.StudsOffset=Vector3.new(0,3.4,0)
b.AlwaysOnTop=true b.Adornee=c
local nm=Instance.new("TextLabel",b)
nm.Size=UDim2.new(1,0,0,18)nm.BackgroundTransparency=1
nm.Text=c.Name nm.TextColor3=col nm.Font=Enum.Font.GothamMedium
nm.TextSize=12 nm.TextStrokeTransparency=.3
local hp=Instance.new("TextLabel",b)
hp.Position=UDim2.new(0,0,0,18)hp.Size=UDim2.new(1,0,0,14)
hp.BackgroundTransparency=1 hp.TextColor3=Color3.new(1,1,1)
hp.Font=Enum.Font.Gotham hp.TextSize=10 hp.TextStrokeTransparency=.3
return{h=h,b=b,n=nm,hp=hp,bot=isBot}end

local function del(d)
if d.h and d.h.Parent then d.h:Destroy()end
if d.b and d.b.Parent then d.b:Destroy()end end
local function clr()for _,d in pairs(E)do del(d)end E={}end

local function stripNative(ch)
for _,x in ipairs(ch:GetDescendants())do
if x:IsA("Highlight")and x.Name~="EH"and x.Name~="BEH"then x:Destroy()end end end

task.spawn(function()
while true do
task.wait(.3)
if CFG.ESP then
for _,p in ipairs(P:GetPlayers())do
if p.Character then stripNative(p.Character)end end end end end)

R.Heartbeat:Connect(function()
if not CFG.ESP then if next(E)then clr()end return end
local mt=myTeam()
if mt==nil then return end
local mc=LP.Character
local mr=mc and mc:FindFirstChild("HumanoidRootPart")
local mp=mr and mr.Position or W.CurrentCamera.CFrame.Position
for ch,d in pairs(E)do
if not ch.Parent or not alive(ch)then del(d)E[ch]=nil end end

for _,p in ipairs(P:GetPlayers())do
if p~=LP and p.Character then
local ch=p.Character
if alive(ch)and isEnemy(p)then
local col=Color3.fromRGB(255,60,60)
if not E[ch]then E[ch]=mk(ch,col,false)end
local d=E[ch]
d.h.FillColor=col d.h.OutlineColor=col d.n.TextColor3=col
d.n.Text=p.Name
local h=hum(ch)
local rt=ch:FindFirstChild("HumanoidRootPart")
local dist=rt and(rt.Position-mp).Magnitude or 0
if dist>CFG.MAXD then d.h.Enabled=false d.b.Enabled=false
else d.h.Enabled=true d.b.Enabled=true
d.hp.Text=math.floor(h.Health).." HP | "..math.floor(dist).."m" end
elseif E[ch]then del(E[ch])E[ch]=nil end end end

for ch,d in pairs(E)do
if d.bot then
local h=hum(ch)
if not h or h.Health<=0 then del(d)E[ch]=nil
else
local rt=ch:FindFirstChild("HumanoidRootPart")or ch:FindFirstChildWhichIsA("BasePart")
local dist=rt and(rt.Position-mp).Magnitude or 0
if dist>CFG.MAXD then d.h.Enabled=false d.b.Enabled=false
else d.h.Enabled=true d.b.Enabled=true
d.n.Text="[BOT] "..ch.Name
d.hp.Text=math.floor(h.Health).." HP | "..math.floor(dist).."m" end end end end
end)

task.spawn(function()
while true do
task.wait(2)
if CFG.ESP and CFG.BOT then
for _,o in ipairs(W:GetDescendants())do
if o:IsA("Model")and not isPlayerChar(o)then
local h=o:FindFirstChildOfClass("Humanoid")
if h and h.Health>0 and not E[o]then
E[o]=mk(o,Color3.fromRGB(255,190,0),true)end end end end end end)
local function findTarget()
local cam=W.CurrentCamera
local sc=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2)
local rad=CFG.FOV/2
local best,bd
local function cc(ch)
if not alive(ch)then return end
local pt=getPart(ch,CFG.WALL)
if not pt then return end
local s,on=cam:WorldToViewportPoint(pt.Position)
if not on then return end
local dx,dy=s.X-sc.X,s.Y-sc.Y
local dd=math.sqrt(dx*dx+dy*dy)
if dd<=rad and(not bd or dd<bd)then best,bd=ch,dd end end

for _,p in ipairs(P:GetPlayers())do
if p~=LP and isEnemy(p)and p.Character then cc(p.Character)end end
for ch,d in pairs(E)do
if d.bot and ch.Parent then cc(ch)end end
return best end

local function lockPart(ch)
return getPart(ch,CFG.WALL)or getPart(ch,false)end

local function snapTo(ch)
if not ch or not alive(ch)then return end
local pt=lockPart(ch)
if not pt then return end
local cam=W.CurrentCamera
cam.CFrame=CFrame.lookAt(cam.CFrame.Position,pt.Position)end

if hookmetamethod and getnamecallmethod then
pcall(function()
local old
old=hookmetamethod(game,"__namecall",function(self,...)
if getnamecallmethod()=="FireServer"and typeof(self)=="Instance"then
local n=self.Name
if n=="WeaponFire"or n:find("Fire")then
snapUntil=tick()+.12
if CFG.AIM and CFG.FIRE_AIM then
if not locked or not alive(locked)then locked=findTarget()end
if locked then snapTo(locked)end end end end
return old(self,...)end)
end)end

local lastT,tStart,tDelay=nil,0,0
pcall(function() R:UnbindFromRenderStep("DZ_CAM")end)
R:BindToRenderStep("DZ_CAM",Enum.RenderPriority.Last.Value,function()
local cam=W.CurrentCamera
local mc=LP.Character
if not mc or not alive(mc)then return end

local firing=tick()<snapUntil
if firing then
if CFG.AIM and CFG.FIRE_AIM then
if locked and alive(locked)then
snapTo(locked)
return end
locked=nil end
return end

locked=nil
if not CFG.AIM or not aiming then return end
local t=findTarget()
if not t then lastT=nil return end
if t~=lastT then lastT=t tStart=tick()tDelay=.06+math.random()*.06 end
if tick()-tStart<tDelay then return end
local pt=lockPart(t)
if not pt then return end
local pos=pt.Position+Vector3.new((math.random()-.5)*.12,(math.random()-.5)*.12,(math.random()-.5)*.12)
local want=CFrame.lookAt(cam.CFrame.Position,pos)
local sm=.22*(.85+math.random()*.3)
cam.CFrame=cam.CFrame:Lerp(want,math.clamp(sm,.05,1))end)

local orig={}
local function zeroRec(t,seen,force)
if type(t)~="table"or seen[t]then return end
seen[t]=true orig[t]=orig[t]or{} local st=orig[t]
for k,v in pairs(t)do
local kl=tostring(k):lower()
local rk=kl:find("recoil")or kl:find("kick")or kl:find("spread")or kl:find("climb")or kl:find("shake")or kl:find("sway")or kl:find("pattern")
local z=force or rk
if type(v)=="number"and z then st[k]=st[k]or v t[k]=0
elseif typeof(v)=="Vector2"and z then st[k]=st[k]or v t[k]=Vector2.zero
elseif typeof(v)=="Vector3"and z then st[k]=st[k]or v t[k]=Vector3.zero
elseif type(v)=="table"then zeroRec(v,seen,z)end end end

local function restoreRec()
for t,st in pairs(orig)do for k,v in pairs(st)do pcall(function()t[k]=v end)end end end
local function applyNoRec()
if not CFG.NO_REC then return end
for _,n in ipairs({"RecoilPatterns","WeaponStats","WeaponConfig","CameraConfig","CameraClientService","WeaponClientService"})do
local d=RS:FindFirstChild(n,true)
if d and d:IsA("ModuleScript")then
pcall(function() local m=require(d)if type(m)=="table"then zeroRec(m,{},false)end end)end end end

task.spawn(function() while true do task.wait(2) if CFG.NO_REC then applyNoRec()end end end)

local function drag(obj,onClick)
local dn,mv=false,false
local ds,sp
obj.InputBegan:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
dn=true mv=false ds=i.Position sp=obj.Position end end)
U.InputChanged:Connect(function(i)
if dn and(i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch)then
local d=i.Position-ds
if math.abs(d.X)>5 or math.abs(d.Y)>5 then mv=true end
obj.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y)end end)
U.InputEnded:Connect(function(i)
if dn and(i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch)then dn=false end end)
if onClick then obj.Activated:Connect(function()if not mv then onClick()end end)end end

local function gui()
local g=Instance.new("ScreenGui",LP:WaitForChild("PlayerGui"))
g.Name="DZ_GUI"g.ResetOnSpawn=false
local m=Instance.new("Frame",g)m.Name="Main"
m.Size=UDim2.new(0,206,0,346)m.Position=UDim2.new(0,10,.15,0)
m.BackgroundColor3=Color3.fromRGB(28,28,32)m.BackgroundTransparency=.12
m.BorderSizePixel=0
Instance.new("UICorner",m).CornerRadius=UDim.new(0,8)
drag(m)

local t=Instance.new("TextLabel",m)
t.Size=UDim2.new(1,0,0,26)t.BackgroundTransparency=1 t.Text="Menu"
t.TextColor3=Color3.fromRGB(220,220,220)t.Font=Enum.Font.GothamMedium t.TextSize=14

local function tog(txt,y,get,set)
local b=Instance.new("TextButton",m)b.Size=UDim2.new(.9,0,0,22)
b.Position=UDim2.new(.05,0,0,y)b.TextColor3=Color3.fromRGB(230,230,230)
b.Font=Enum.Font.Gotham b.TextSize=11 b.AutoButtonColor=false
Instance.new("UICorner",b).CornerRadius=UDim.new(0,4)
local function rf()local v=get()b.Text=txt..": "..(v and"Bật"or"Tắt")
b.BackgroundColor3=v and Color3.fromRGB(60,110,80)or Color3.fromRGB(45,45,50)end
b.Activated:Connect(function()set(not get())rf()end)rf()return b end

tog("ESP địch",28,function()return CFG.ESP end,function(v)CFG.ESP=v if not v then clr()end end)
tog("ESP bot",52,function()return CFG.BOT end,function(v)CFG.BOT=v end)
tog("Aimbot",76,function()return CFG.AIM end,function(v)CFG.AIM=v updFov()end)

local abt=Instance.new("TextButton",m)
abt.Size=UDim2.new(.9,0,0,22)abt.Position=UDim2.new(.05,0,0,100)
abt.BackgroundColor3=Color3.fromRGB(50,60,80)abt.TextColor3=Color3.fromRGB(230,230,230)
abt.Font=Enum.Font.Gotham abt.TextSize=11 abt.AutoButtonColor=false
Instance.new("UICorner",abt).CornerRadius=UDim.new(0,4)
local function rfhp()abt.Text="Mục tiêu: "..(CFG.HEAD and"Đầu"or"Thân")end
abt.Activated:Connect(function()CFG.HEAD=not CFG.HEAD rfhp()end)rfhp()

tog("Bắn là Aim",124,function()return CFG.FIRE_AIM end,function(v)CFG.FIRE_AIM=v end)
tog("Chống xuyên tường",148,function()return CFG.WALL end,function(v)CFG.WALL=v end)
tog("Chống giật",172,function()return CFG.NO_REC end,function(v)CFG.NO_REC=v if v then applyNoRec()else restoreRec()end end)

local fl=Instance.new("TextLabel",m)
fl.Size=UDim2.new(.42,0,0,22)fl.Position=UDim2.new(.05,0,0,196)
fl.BackgroundColor3=Color3.fromRGB(45,45,50)fl.TextColor3=Color3.fromRGB(230,230,230)
fl.Font=Enum.Font.Gotham fl.TextSize=11
Instance.new("UICorner",fl).CornerRadius=UDim.new(0,4)
local function rff()fl.Text="FOV: "..CFG.FOV updFov()end
rff()
local fm=Instance.new("TextButton",m)
fm.Size=UDim2.new(.22,0,0,22)fm.Position=UDim2.new(.49,0,0,196)
fm.Text="-" fm.BackgroundColor3=Color3.fromRGB(70,50,50)
fm.TextColor3=Color3.fromRGB(240,240,240)fm.Font=Enum.Font.GothamBold fm.TextSize=13 fm.AutoButtonColor=false
Instance.new("UICorner",fm).CornerRadius=UDim.new(0,4)
fm.Activated:Connect(function()CFG.FOV=math.max(20,CFG.FOV-10)rff()end)
local fp=Instance.new("TextButton",m)
fp.Size=UDim2.new(.22,0,0,22)fp.Position=UDim2.new(.73,0,0,196)
fp.Text="+" fp.BackgroundColor3=Color3.fromRGB(50,70,50)
fp.TextColor3=Color3.fromRGB(240,240,240)fp.Font=Enum.Font.GothamBold fp.TextSize=13 fp.AutoButtonColor=false
Instance.new("UICorner",fp).CornerRadius=UDim.new(0,4)
fp.Activated:Connect(function()CFG.FOV=math.min(600,CFG.FOV+10)rff()end)

local aimBtn=Instance.new("TextButton",m)
aimBtn.Size=UDim2.new(.9,0,0,30)aimBtn.Position=UDim2.new(.05,0,0,224)
aimBtn.Text="GIỮ ĐỂ NGẮM"
aimBtn.BackgroundColor3=Color3.fromRGB(50,70,110)aimBtn.TextColor3=Color3.fromRGB(235,235,235)
aimBtn.Font=Enum.Font.GothamMedium aimBtn.TextSize=12 aimBtn.AutoButtonColor=false
Instance.new("UICorner",aimBtn).CornerRadius=UDim.new(0,5)
aimBtn.InputBegan:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then aiming=true end end)
aimBtn.InputEnded:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then aiming=false end end)

local hb=Instance.new("TextButton",m)hb.Size=UDim2.new(.9,0,0,22)
hb.Position=UDim2.new(.05,0,0,260)hb.Text="ẨN"
hb.BackgroundColor3=Color3.fromRGB(90,50,50)hb.TextColor3=Color3.fromRGB(240,240,240)
hb.Font=Enum.Font.Gotham hb.TextSize=11 hb.AutoButtonColor=false
Instance.new("UICorner",hb).CornerRadius=UDim.new(0,4)
hb.Activated:Connect(function()m.Visible=false end)

local st=Instance.new("TextLabel",m)st.Size=UDim2.new(.9,0,0,44)st.Position=UDim2.new(.05,0,0,288)
st.BackgroundTransparency=1 st.TextColor3=Color3.fromRGB(160,160,160)st.Font=Enum.Font.Gotham st.TextSize=10
st.Text="TeamId: "..tostring(myTeam()).."\nBắn = ghim "..(CFG.HEAD and"đầu"or"thân")

local kb=Instance.new("TextButton",g)kb.Name="OpenK"
kb.Size=UDim2.new(0,42,0,42)kb.Position=UDim2.new(1,-55,.45,0)
kb.Text="K"kb.BackgroundColor3=Color3.fromRGB(40,40,46)kb.TextColor3=Color3.fromRGB(220,220,220)
kb.Font=Enum.Font.GothamMedium kb.TextSize=18 kb.AutoButtonColor=false kb.ZIndex=10
Instance.new("UICorner",kb).CornerRadius=UDim.new(0,21)
drag(kb,function()m.Visible=not m.Visible end)
end

U.InputBegan:Connect(function(i,pr)if pr then return end
if i.KeyCode==Enum.KeyCode.E then aiming=true end
if i.KeyCode==Enum.KeyCode.R then CFG.AIM=not CFG.AIM updFov()end
if i.KeyCode==Enum.KeyCode.RightShift then
local g=LP.PlayerGui:FindFirstChild("DZ_GUI")
if g then local f=g:FindFirstChild("Main")if f then f.Visible=not f.Visible end end end end)
U.InputEnded:Connect(function(i)if i.KeyCode==Enum.KeyCode.E then aiming=false end end)

pcall(gui)
task.spawn(function() task.wait(2) applyNoRec() end)
print("[DZ] FULL Loaded | TeamId="..tostring(myTeam()))
