local P=game:GetService("Players")local R=game:GetService("RunService")
local W=game:GetService("Workspace")local U=game:GetService("UserInputService")
local RS=game:GetService("ReplicatedStorage")local LP=P.LocalPlayer

local CFG={ESP=true,ESP_BOT=true,MAXD=1500,C_ENE=Color3.fromRGB(255,60,60),
C_BOT=Color3.fromRGB(255,190,0),AIM=false,AIM_HEAD=true,AIM_ON_FIRE=true,
AIM_FOV=150,WALL=true,NO_REC=true}

local lastFire=0
local aiming=false

local function getTeam(plr)
if not plr then return nil end
local c=plr.Character
if c then
local t=c:GetAttribute("TeamId")
if t~=nil then return t end
t=c:GetAttribute("Team")
if t~=nil then return t end end
local t=plr:GetAttribute("TeamId")
if t~=nil then return t end
t=plr:GetAttribute("Team")
if t~=nil then return t end
return nil end
local function myTeam()return getTeam(LP)end
local function isEnemy(plr)
if not plr or plr==LP then return false end
local a,b=myTeam(),getTeam(plr)
if a==nil or b==nil then return false end
return tostring(a)~=tostring(b) end
local function hum(c)return c and c:FindFirstChildOfClass("Humanoid")end
local function alive(c)local h=hum(c)return h and h.Health>0 end
local function isPlayerChar(ch)
for _,p in ipairs(P:GetPlayers())do
if p.Character==ch then return p end end
return nil end

local FT=Enum.RaycastFilterType.Blacklist
pcall(function() FT=Enum.RaycastFilterType.Exclude end)
local function isVis(ch,pt)
if not pt then return false end
local cam=W.CurrentCamera
local q=RaycastParams.new()q.FilterType=FT
q.FilterDescendantsInstances={ch}
if LP.Character then table.insert(q.FilterDescendantsInstances,LP.Character)end
pcall(function() q.RespectCanCollide=true end)
return W:Raycast(cam.CFrame.Position,pt.Position-cam.CFrame.Position,q)==nil end

local function getAimPart(ch,wall)
local names
if CFG.AIM_HEAD then
names={"Head","UpperTorso","Torso","HumanoidRootPart"}
else
names={"UpperTorso","Torso","HumanoidRootPart","Head"} end
for _,n in ipairs(names)do
local p=ch:FindFirstChild(n)
if p and p:IsA("BasePart")then
if not wall or isVis(ch,p)then return p end end end
return nil end

for _,d in ipairs(W:GetDescendants())do
if d.Name=="EH"or d.Name=="EB"or d.Name=="BOT_EH"or d.Name=="BOT_EB"then d:Destroy()end end
local oldGui=LP.PlayerGui:FindFirstChild("DZ_GUI")if oldGui then oldGui:Destroy()end
local oldFov=LP.PlayerGui:FindFirstChild("DZ_FOV")if oldFov then oldFov:Destroy()end

local fovGui=Instance.new("ScreenGui")
fovGui.Name="DZ_FOV"fovGui.IgnoreGuiInset=true fovGui.ResetOnSpawn=false
fovGui.DisplayOrder=5 fovGui.Parent=LP:WaitForChild("PlayerGui")
local ring=Instance.new("Frame")
ring.BackgroundTransparency=1
ring.AnchorPoint=Vector2.new(.5,.5)
ring.Position=UDim2.fromScale(.5,.5)
ring.Size=UDim2.new(0,CFG.AIM_FOV,0,CFG.AIM_FOV)
ring.Visible=false
ring.Parent=fovGui
Instance.new("UICorner",ring).CornerRadius=UDim.new(1,0)
local stroke=Instance.new("UIStroke",ring)
stroke.Color=Color3.fromRGB(255,255,255)
stroke.Thickness=1.5
stroke.Transparency=.25
local function updateFovRing()
ring.Size=UDim2.new(0,CFG.AIM_FOV,0,CFG.AIM_FOV)
ring.Visible=CFG.AIM end
updateFovRing()

local E={}
local function mk(c,col,isBot)
local h=Instance.new("Highlight",c)
h.Name=isBot and"BOT_EH"or"EH"
h.FillColor=col h.OutlineColor=col
h.FillTransparency=.55 h.Adornee=c
local b=Instance.new("BillboardGui",c)
b.Name=isBot and"BOT_EB"or"EB"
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
return{h=h,b=b,n=nm,hp=hp,isBot=isBot}end
local function del(d)
if d.h and d.h.Parent then d.h:Destroy()end
if d.b and d.b.Parent then d.b:Destroy()end end
local function clr()for _,d in pairs(E)do del(d)end E={}end

local function stripNative(ch)
for _,x in ipairs(ch:GetDescendants())do
if x:IsA("Highlight")and x.Name~="EH"and x.Name~="BOT_EH"then x:Destroy()end end end

task.spawn(function()
while true do
task.wait(.2)
if CFG.ESP then
for _,plr in ipairs(P:GetPlayers())do
if plr~=LP and plr.Character then stripNative(plr.Character)end end end end end)

R.Heartbeat:Connect(function()
if not CFG.ESP then if next(E)then clr()end return end
local mt=myTeam()
local mc=LP.Character
local mr=mc and mc:FindFirstChild("HumanoidRootPart")
local mp=mr and mr.Position or W.CurrentCamera.CFrame.Position
for ch,d in pairs(E)do
if not ch.Parent or not alive(ch)then del(d)E[ch]=nil end end
if mt==nil then return end
for _,plr in ipairs(P:GetPlayers())do
if plr~=LP and plr.Character then
local ch=plr.Character
if alive(ch)then
if isEnemy(plr)then
local col=CFG.C_ENE
if not E[ch]then E[ch]=mk(ch,col,false)end
local d=E[ch]
d.h.FillColor=col d.h.OutlineColor=col d.n.TextColor3=col
d.n.Text=plr.Name
local h=hum(ch)
local rt=ch:FindFirstChild("HumanoidRootPart")
local dist=rt and(rt.Position-mp).Magnitude or 0
if dist>CFG.MAXD then d.h.Enabled=false d.b.Enabled=false
else d.h.Enabled=true d.b.Enabled=true
d.hp.Text=math.floor(h.Health).." HP | "..math.floor(dist).."m" end
elseif E[ch]then del(E[ch])E[ch]=nil end
elseif E[ch]then del(E[ch])E[ch]=nil end
end end end
for ch,d in pairs(E)do
if d.isBot then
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
if CFG.ESP and CFG.ESP_BOT then
for _,o in ipairs(W:GetDescendants())do
if o:IsA("Model")and not isPlayerChar(o)then
local h=o:FindFirstChildOfClass("Humanoid")
if h and h.Health>0 and not E[o]then E[o]=mk(o,CFG.C_BOT,true)end end end end end end)
if hookmetamethod and getnamecallmethod then
pcall(function()
local old
old=hookmetamethod(game,"__namecall",function(self,...)
if getnamecallmethod()=="FireServer"and typeof(self)=="Instance"then
local n=self.Name
if n=="WeaponFire"or n:find("WeaponFire")then lastFire=tick()end end
return old(self,...)end)
end)end

U.InputBegan:Connect(function(i,p)
if p then return end
if i.UserInputType==Enum.UserInputType.MouseButton1 then lastFire=tick()end end)

local lastTarget,targetStart,targetDelay=nil,0,0
local function findTarget()
local cam=W.CurrentCamera
local sc=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2)
local rad=CFG.AIM_FOV/2
local best,bd
local function consider(ch)
if not alive(ch)then return end
local pt=getAimPart(ch,CFG.WALL)
if not pt then return end
local s,on=cam:WorldToViewportPoint(pt.Position)
if not on then return end
local dx,dy=s.X-sc.X,s.Y-sc.Y
local dd=math.sqrt(dx*dx+dy*dy)
if dd<=rad and(not bd or dd<bd)then best,bd=ch,dd end end
for _,plr in ipairs(P:GetPlayers())do
if plr~=LP and isEnemy(plr)and plr.Character then consider(plr.Character)end end
for ch,d in pairs(E)do if d.isBot and ch.Parent then consider(ch)end end
return best end

pcall(function() R:UnbindFromRenderStep("DZ_AIM")end)
R:BindToRenderStep("DZ_AIM",Enum.RenderPriority.Camera.Value+1,function()
if not CFG.AIM then return end
local cam=W.CurrentCamera
local myChar=LP.Character
if not myChar or not alive(myChar)then return end
local firing=(tick()-lastFire)<.35
if CFG.AIM_ON_FIRE and firing then
local ch=findTarget()
if not ch then return end
local pt=getAimPart(ch,CFG.WALL)
if not pt then return end
cam.CFrame=CFrame.lookAt(cam.CFrame.Position,pt.Position)
return end
if not aiming then return end
local t=findTarget()
if not t then lastTarget=nil return end
if t~=lastTarget then
lastTarget=t targetStart=tick() targetDelay=.07+math.random()*.06 end
if tick()-targetStart<targetDelay then return end
local pt=getAimPart(t,CFG.WALL)
if not pt then return end
local pos=pt.Position+Vector3.new((math.random()-.5)*.14,(math.random()-.5)*.14,(math.random()-.5)*.14)
local desired=CFrame.lookAt(cam.CFrame.Position,pos)
local smooth=.22*(.85+math.random()*.3)
cam.CFrame=cam.CFrame:Lerp(desired,math.clamp(smooth,.05,1))end)

local orig={}
local function zeroRec(t,seen,force)
if type(t)~="table"or seen[t]then return end
seen[t]=true orig[t]=orig[t]or{} local st=orig[t]
for k,v in pairs(t)do
local kl=tostring(k):lower()
local rk=kl:find("recoil")or kl:find("kick")or kl:find("spread")or kl:find("climb")or kl:find("shake")or kl:find("pattern")or kl:find("sway")
local z=force or rk
if type(v)=="number"and z then st[k]=st[k]or v t[k]=0
elseif typeof(v)=="Vector2"and z then st[k]=st[k]or v t[k]=Vector2.zero
elseif typeof(v)=="Vector3"and z then st[k]=st[k]or v t[k]=Vector3.zero
elseif type(v)=="table"then zeroRec(v,seen,z)end end end
local function restoreRec()
for t,st in pairs(orig)do for k,v in pairs(st)do pcall(function()t[k]=v end)end end end
local function applyNoRec()
if not CFG.NO_REC then return end
for _,name in ipairs({"RecoilPatterns","WeaponStats","WeaponConfig","CameraConfig","CameraClientService","WeaponClientService"})do
local d=RS:FindFirstChild(name,true)
if d and d:IsA("ModuleScript")then
pcall(function() local m=require(d)if type(m)=="table"then zeroRec(m,{},false)end end)end end end

local function makeDraggable(obj,onClick)
local dragging,moved=false,false
local dragStart,startPos
obj.InputBegan:Connect(function(input)
if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
dragging=true moved=false dragStart=input.Position startPos=obj.Position end end)
U.InputChanged:Connect(function(input)
if dragging and(input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch)then
local delta=input.Position-dragStart
if math.abs(delta.X)>5 or math.abs(delta.Y)>5 then moved=true end
obj.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)end end)
U.InputEnded:Connect(function(input)
if dragging and(input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch)then dragging=false end end)
if onClick then obj.Activated:Connect(function()if not moved then onClick()end end)end end

local function gui()
local g=Instance.new("ScreenGui",LP:WaitForChild("PlayerGui"))
g.Name="DZ_GUI"g.ResetOnSpawn=false
local m=Instance.new("Frame",g)m.Name="Main"
m.Size=UDim2.new(0,206,0,320)m.Position=UDim2.new(0,10,.18,0)
m.BackgroundColor3=Color3.fromRGB(28,28,32)m.BackgroundTransparency=.12
m.BorderSizePixel=0
Instance.new("UICorner",m).CornerRadius=UDim.new(0,8)
makeDraggable(m)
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
tog("ESP bot",52,function()return CFG.ESP_BOT end,function(v)CFG.ESP_BOT=v end)
tog("Aimbot",76,function()return CFG.AIM end,function(v)CFG.AIM=v updateFovRing()end)
local aimPartBtn=Instance.new("TextButton",m)
aimPartBtn.Size=UDim2.new(.9,0,0,22)
aimPartBtn.Position=UDim2.new(.05,0,0,100)
aimPartBtn.BackgroundColor3=Color3.fromRGB(50,60,80)
aimPartBtn.TextColor3=Color3.fromRGB(230,230,230)
aimPartBtn.Font=Enum.Font.Gotham aimPartBtn.TextSize=11 aimPartBtn.AutoButtonColor=false
Instance.new("UICorner",aimPartBtn).CornerRadius=UDim.new(0,4)
local function refreshAimPart()
aimPartBtn.Text="Mục tiêu: "..(CFG.AIM_HEAD and"Đầu"or"Thân")end
aimPartBtn.Activated:Connect(function()
CFG.AIM_HEAD=not CFG.AIM_HEAD
refreshAimPart()end)
refreshAimPart()
tog("Bắn là Aim",124,function()return CFG.AIM_ON_FIRE end,function(v)CFG.AIM_ON_FIRE=v end)
tog("Chống xuyên tường",148,function()return CFG.WALL end,function(v)CFG.WALL=v end)
tog("Chống giật",172,function()return CFG.NO_REC end,function(v)CFG.NO_REC=v if v then applyNoRec()else restoreRec()end end)
local fovLbl=Instance.new("TextLabel",m)
fovLbl.Size=UDim2.new(.42,0,0,22)fovLbl.Position=UDim2.new(.05,0,0,196)
fovLbl.BackgroundColor3=Color3.fromRGB(45,45,50)fovLbl.TextColor3=Color3.fromRGB(230,230,230)
fovLbl.Font=Enum.Font.Gotham fovLbl.TextSize=11
Instance.new("UICorner",fovLbl).CornerRadius=UDim.new(0,4)
local function rfov()fovLbl.Text="FOV: "..CFG.AIM_FOV updateFovRing()end
rfov()
local fovM=Instance.new("TextButton",m)
fovM.Size=UDim2.new(.22,0,0,22)fovM.Position=UDim2.new(.49,0,0,196)
fovM.Text="-" fovM.BackgroundColor3=Color3.fromRGB(70,50,50)
fovM.TextColor3=Color3.fromRGB(240,240,240)fovM.Font=Enum.Font.GothamBold fovM.TextSize=13 fovM.AutoButtonColor=false
Instance.new("UICorner",fovM).CornerRadius=UDim.new(0,4)
fovM.Activated:Connect(function()CFG.AIM_FOV=math.max(20,CFG.AIM_FOV-10)rfov()end)
local fovP=Instance.new("TextButton",m)
fovP.Size=UDim2.new(.22,0,0,22)fovP.Position=UDim2.new(.73,0,0,196)
fovP.Text="+" fovP.BackgroundColor3=Color3.fromRGB(50,70,50)
fovP.TextColor3=Color3.fromRGB(240,240,240)fovP.Font=Enum.Font.GothamBold fovP.TextSize=13 fovP.AutoButtonColor=false
Instance.new("UICorner",fovP).CornerRadius=UDim.new(0,4)
fovP.Activated:Connect(function()CFG.AIM_FOV=math.min(600,CFG.AIM_FOV+10)rfov()end)
local hb=Instance.new("TextButton",m)hb.Size=UDim2.new(.9,0,0,22)
hb.Position=UDim2.new(.05,0,0,224)hb.Text="Ẩn"
hb.BackgroundColor3=Color3.fromRGB(90,50,50)hb.TextColor3=Color3.fromRGB(240,240,240)
hb.Font=Enum.Font.Gotham hb.TextSize=11 hb.AutoButtonColor=false
Instance.new("UICorner",hb).CornerRadius=UDim.new(0,4)
hb.Activated:Connect(function()m.Visible=false end)
local st=Instance.new("TextLabel",m)st.Size=UDim2.new(.9,0,0,40)st.Position=UDim2.new(.05,0,0,252)
st.BackgroundTransparency=1 st.TextColor3=Color3.fromRGB(160,160,160)st.Font=Enum.Font.Gotham st.TextSize=10
st.Text="TeamId: "..tostring(myTeam()).."\nBắn = tự ghim "..(CFG.AIM_HEAD and"đầu"or"thân")
local kb=Instance.new("TextButton",g)kb.Name="OpenK"
kb.Size=UDim2.new(0,42,0,42)kb.Position=UDim2.new(1,-55,.45,0)
kb.Text="K"kb.BackgroundColor3=Color3.fromRGB(40,40,46)kb.TextColor3=Color3.fromRGB(220,220,220)
kb.Font=Enum.Font.GothamMedium kb.TextSize=18 kb.AutoButtonColor=false kb.ZIndex=10
Instance.new("UICorner",kb).CornerRadius=UDim.new(0,21)
makeDraggable(kb,function()m.Visible=not m.Visible end)
end

U.InputBegan:Connect(function(i,pr)if pr then return end
if i.KeyCode==Enum.KeyCode.E then aiming=true end
if i.KeyCode==Enum.KeyCode.R then CFG.AIM=not CFG.AIM updateFovRing()print("Aimbot: "..tostring(CFG.AIM))end
if i.KeyCode==Enum.KeyCode.RightShift then
local g=LP.PlayerGui:FindFirstChild("DZ_GUI")
if g then local f=g:FindFirstChild("Main")if f then f.Visible=not f.Visible end end end end)
U.InputEnded:Connect(function(i)if i.KeyCode==Enum.KeyCode.E then aiming=false end end)

pcall(gui)
task.spawn(function() task.wait(2) applyNoRec() end)
task.spawn(function() task.wait(6) if CFG.NO_REC then applyNoRec() end end)
print("[DZ] Loaded | Bắn là Aim | TeamId="..tostring(myTeam()))
