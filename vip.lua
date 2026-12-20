local P=game:GetService("Players")local R=game:GetService("RunService")
local W=game:GetService("Workspace")local U=game:GetService("UserInputService")
local RS=game:GetService("ReplicatedStorage")local T=game:GetService("TweenService")
local LP=P.LocalPlayer
local D=Drawing

local CFG={
ESP=true,BOT=true,SKEL=true,HEAD_CIRCLE=true,SNAP=true,HPBAR=true,
AIM=false,FIRE_AIM=true,WALL=true,NO_REC=true,HEAD=true,
SPEED=false,SPD_VAL=45,LOCK=true,
FOV=150,MAXD=900,SMOOTH=0.20
}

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
return tostring(a)~=tostring(b)end

local function hum(c)return c and c:FindFirstChildOfClass("Humanoid")end
local function alive(c)local h=hum(c)return h and h.Health>0 end
local function isPC(ch)for _,p in ipairs(P:GetPlayers())do if p.Character==ch then return p end end end

local FT=Enum.RaycastFilterType.Exclude
pcall(function() if not FT then FT=Enum.RaycastFilterType.Blacklist end end)

local function rayC(f,t,ch)
local q=RaycastParams.new()q.FilterType=FT
local fi={ch}
if LP.Character then table.insert(fi,LP.Character)end
q.FilterDescendantsInstances=fi
pcall(function() q.RespectCanCollide=true end)
local r=W:Raycast(f,t-f,q)
return(not r)or(r.Instance and r.Instance.Transparency>=0.9)end

local function isVis(ch,pt)
if not pt then return false end
local c=W.CurrentCamera
if rayC(c.CFrame.Position,pt.Position,ch)then return true end
local lh=LP.Character and LP.Character:FindFirstChild("Head")
if lh then return rayC(lh.Position,pt.Position,ch)end
return false end

local function getPart(ch,wall)
local nm=CFG.HEAD and{"Head","UpperTorso","Torso","HumanoidRootPart"}or{"UpperTorso","Torso","HumanoidRootPart","Head"}
for _,n in ipairs(nm)do
local p=ch:FindFirstChild(n)
if p and p:IsA("BasePart")and(not wall or isVis(ch,p))then return p end end end

-- Dọn GUI cũ
for _,n in ipairs({"DZ_FOV","DZ_HUD","NT_GUI"})do
local o=LP.PlayerGui:FindFirstChild(n)if o then o:Destroy()end end

-- Vòng FOV
local fg=Instance.new("ScreenGui")fg.Name="DZ_FOV"
fg.IgnoreGuiInset=true fg.ResetOnSpawn=false fg.DisplayOrder=4
fg.Parent=LP:WaitForChild("PlayerGui")
local ring=Instance.new("Frame",fg)
ring.BackgroundTransparency=1 ring.AnchorPoint=Vector2.new(.5,.5)
ring.Position=UDim2.fromScale(.5,.5)
ring.Size=UDim2.new(0,CFG.FOV,0,CFG.FOV)ring.Visible=false
Instance.new("UICorner",ring).CornerRadius=UDim.new(1,0)
local stk=Instance.new("UIStroke",ring)
stk.Color=Color3.fromRGB(255,255,255)stk.Thickness=1.5 stk.Transparency=.3
local function updFov()ring.Size=UDim2.new(0,CFG.FOV,0,CFG.FOV)ring.Visible=CFG.AIM end
updFov()

-- Quét Bot (cache 5s)
local bots={}
local function scanBots()
local t={}local pc={}
for _,p in ipairs(P:GetPlayers())do if p.Character then pc[p.Character]=true end end
for _,o in ipairs(W:GetDescendants())do
if o:IsA("Model")and not pc[o]then
local h=o:FindFirstChildOfClass("Humanoid")
if h and h.Health>0 then table.insert(t,o)end end end
bots=t end
scanBots()
task.spawn(function()while true do task.wait(5)if CFG.ESP and CFG.BOT then scanBots()end end end)

-- ESP Free Fire
local E={}
local counts={enemy=0,bot=0}
local function getBones(ch)
local B={}local h=ch:FindFirstChild("Head")
local ut=ch:FindFirstChild("UpperTorso")local lt=ch:FindFirstChild("LowerTorso")
if ut and lt then
if h then table.insert(B,{h,ut})end
table.insert(B,{ut,lt})
local lul,rul=ch:FindFirstChild("LeftUpperLeg"),ch:FindFirstChild("RightUpperLeg")
local lua,rua=ch:FindFirstChild("LeftUpperArm"),ch:FindFirstChild("RightUpperArm")
if lul then table.insert(B,{lt,lul})end if rul then table.insert(B,{lt,rul})end
if lua then table.insert(B,{ut,lua})end if rua then table.insert(B,{ut,rua})end
else
local t=ch:FindFirstChild("Torso")
if h and t then table.insert(B,{h,t})end
for _,n in ipairs({"Left Arm","Right Arm","Left Leg","Right Leg"})do
local x=ch:FindFirstChild(n)
if x and t then table.insert(B,{t,x})end end end
return B end

if D then
local function mkFF(ch,col,isBot)
local o={bot=isBot,ch=ch,C={},B={},
hpBg=D.new("Rectangle"),hpFill=D.new("Rectangle"),
head=D.new("Circle"),snap=D.new("Line"),
name=D.new("Text"),dist=D.new("Text")}
o.hd=ch:FindFirstChild("Head")
o.rt=ch:FindFirstChild("HumanoidRootPart")
o.lt=ch:FindFirstChild("LowerTorso")or ch:FindFirstChild("Torso")
o.bones=getBones(ch)
for i=1,4 do local l=D.new("Line")l.Color=col l.Thickness=1.5 l.Transparency=1 table.insert(o.C,l)end
for i=1,6 do local l=D.new("Line")l.Color=col l.Thickness=1 l.Transparency=.8 table.insert(o.B,l)end
o.hpBg.Color=Color3.fromRGB(0,0,0)o.hpBg.Filled=true o.hpBg.Transparency=.7
o.hpFill.Filled=true o.head.Color=col o.head.Thickness=1.5 o.head.Filled=false
o.snap.Color=col o.snap.Thickness=1
o.name.Color=col o.name.Size=13 o.name.Outline=true o.name.Center=true
o.dist.Color=Color3.fromRGB(255,255,255)o.dist.Size=11 o.dist.Outline=true o.dist.Center=true
return o end

local function hide(o)
for _,l in ipairs(o.C)do l.Visible=false end
for _,l in ipairs(o.B)do l.Visible=false end
o.hpBg.Visible=false o.hpFill.Visible=false o.head.Visible=false
o.snap.Visible=false o.name.Visible=false o.dist.Visible=false end

local function del(o)
for _,l in ipairs(o.C)do l:Remove()end
for _,l in ipairs(o.B)do l:Remove()end
o.hpBg:Remove()o.hpFill:Remove()o.head:Remove()
o.snap:Remove()o.name:Remove()o.dist:Remove()end

local function upd(ch,o,cam,mp)
if not o.hd then o.hd=ch:FindFirstChild("Head")end
if not o.rt then o.rt=ch:FindFirstChild("HumanoidRootPart")end
if not o.lt then o.lt=ch:FindFirstChild("LowerTorso")or ch:FindFirstChild("Torso")end
if not o.hd or not o.rt then hide(o)return end
local d=(o.rt.Position-mp).Magnitude
if d>CFG.MAXD then hide(o)return end
local hs,hon=cam:WorldToViewportPoint(o.hd.Position+Vector3.new(0,.6,0))
local base=(o.lt and o.lt.Position or o.rt.Position)-Vector3.new(0,2.5,0)
local fs,fon=cam:WorldToViewportPoint(base)
if not hon or not fon or fs.Y<=hs.Y then hide(o)return end
local H=fs.Y-hs.Y local Wd=H*.55
local x1=hs.X-Wd/2 local x2=hs.X+Wd/2
local y1=hs.Y local y2=fs.Y local cl=math.min(Wd,H)*.2
local C=o.C
C[1].From=Vector2.new(x1,y1)C[1].To=Vector2.new(x1+cl,y1)C[1].Visible=true
C[2].From=Vector2.new(x1,y1)C[2].To=Vector2.new(x1,y1+cl)C[2].Visible=true
C[3].From=Vector2.new(x2-cl,y1)C[3].To=Vector2.new(x2,y1)C[3].Visible=true
C[4].From=Vector2.new(x2,y1)C[4].To=Vector2.new(x2,y1+cl)C[4].Visible=true
local hh=hum(ch)local pc=hh and math.clamp(hh.Health/hh.MaxHealth,0,1)or 0
local bx=x1-6
o.hpBg.Position=Vector2.new(bx,y1)o.hpBg.Size=Vector2.new(4,H)o.hpBg.Visible=CFG.HPBAR
o.hpFill.Position=Vector2.new(bx,y1+H*(1-pc))o.hpFill.Size=Vector2.new(4,H*pc)
o.hpFill.Color=Color3.fromHSV(.33*pc,1,1)o.hpFill.Visible=CFG.HPBAR
local hd2,hon2=cam:WorldToViewportPoint(o.hd.Position)
if hon2 and CFG.HEAD_CIRCLE then
o.head.Position=Vector2.new(hd2.X,hd2.Y)
o.head.Radius=math.max(5,H*.09)o.head.Visible=true else o.head.Visible=false end
local B=o.B
if CFG.SKEL and o.bones and #o.bones>0 then
for i=1,#B do
if i<=#o.bones then
local a,b=o.bones[i][1],o.bones[i][2]
local ap,aon=cam:WorldToViewportPoint(a.Position)
local bp,bon=cam:WorldToViewportPoint(b.Position)
if aon and bon then B[i].From=Vector2.new(ap.X,ap.Y)
B[i].To=Vector2.new(bp.X,bp.Y)B[i].Visible=true
else B[i].Visible=false end else B[i].Visible=false end end
else for i=1,#B do B[i].Visible=false end end
local vp=cam.ViewportSize
o.snap.From=Vector2.new(vp.X/2,vp.Y)
o.snap.To=Vector2.new((x1+x2)/2,y2)o.snap.Visible=CFG.SNAP
o.name.Position=Vector2.new((x1+x2)/2,y1-18)
o.name.Text=ch.Name o.name.Visible=true
o.dist.Position=Vector2.new((x1+x2)/2,y2+4)
o.dist.Text="["..math.floor(d).."m]"o.dist.Visible=true end

R.RenderStepped:Connect(function()
local cam=W.CurrentCamera
local mc=LP.Character local mr=mc and mc:FindFirstChild("HumanoidRootPart")
local mp=mr and mr.Position or cam.CFrame.Position
local en,bc=0,0
if not CFG.ESP then
for _,o in pairs(E)do hide(o)end
counts.enemy=0 counts.bot=0 return end
local mt=myTeam()
if mt==nil then return end
local seen={}
for _,p in ipairs(P:GetPlayers())do
if p~=LP and p.Character and alive(p.Character)then
if isEnemy(p)then
en=en+1
local ch=p.Character seen[ch]=true
if not E[ch]then E[ch]=mkFF(ch,Color3.fromRGB(255,60,60),false)end
upd(ch,E[ch],cam,mp)end end end
if CFG.BOT then
for _,b in ipairs(bots)do
if b.Parent and alive(b)then
bc=bc+1 seen[b]=true
if not E[b]then E[b]=mkFF(b,Color3.fromRGB(255,180,0),true)end
upd(b,E[b],cam,mp)end end end
counts.enemy=en counts.bot=bc
for ch,o in pairs(E)do if not seen[ch]then hide(o)end end
for ch,o in pairs(E)do if not ch.Parent or not alive(ch)then del(o)E[ch]=nil end end end)
else
-- Fallback nhẹ
local function mk(ch,col)
local b=Instance.new("BillboardGui",ch)b.Name="EB"
b.Size=UDim2.new(0,140,0,32)b.StudsOffset=Vector3.new(0,3.4,0)
b.AlwaysOnTop=true b.Adornee=ch
local n=Instance.new("TextLabel",b)n.Size=UDim2.new(1,0,0,16)
n.BackgroundTransparency=1 n.Text=ch.Name n.TextColor3=col
n.Font=Enum.Font.GothamMedium n.TextSize=12 n.TextStrokeTransparency=.3
local hp=Instance.new("TextLabel",b)hp.Position=UDim2.new(0,0,0,16)
hp.Size=UDim2.new(1,0,0,14)hp.BackgroundTransparency=1
hp.TextColor3=Color3.new(1,1,1)hp.Font=Enum.Font.Gotham
hp.TextSize=10 hp.TextStrokeTransparency=.3
return{b=b,n=n,hp=hp}end
local function clr()for _,d in pairs(E)do if d.b then d.b:Destroy()end end E={}end
R.Heartbeat:Connect(function()
if not CFG.ESP then if next(E)then clr()end return end
local mt=myTeam()if mt==nil then return end
local mc=LP.Character local mr=mc and mc:FindFirstChild("HumanoidRootPart")
local mp=mr and mr.Position or W.CurrentCamera.CFrame.Position
for _,p in ipairs(P:GetPlayers())do
if p~=LP and p.Character and alive(p.Character)and isEnemy(p)then
local ch=p.Character
if not E[ch]then E[ch]=mk(ch,Color3.fromRGB(255,60,60))end
local d=E[ch]d.b.Enabled=true d.n.Text=p.Name
local h=hum(ch)local rt=ch:FindFirstChild("HumanoidRootPart")
local dd=rt and(rt.Position-mp).Magnitude or 0
d.hp.Text=math.floor(h.Health).."HP | "..math.floor(dd).."m"
elseif E[p.Character]then E[p.Character].b:Destroy()E[p.Character]=nil end end end) end
local function findTarget()
local cam=W.CurrentCamera
local sc=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2)
local rad=CFG.FOV/2 local best,bd
local function cc(ch)
if not alive(ch)then return end
local pt=getPart(ch,CFG.WALL)if not pt then return end
local s,on=cam:WorldToViewportPoint(pt.Position)if not on then return end
local dx,dy=s.X-sc.X,s.Y-sc.Y local dd=math.sqrt(dx*dx+dy*dy)
if dd<=rad and(not bd or dd<bd)then best,bd=ch,dd end end
for _,p in ipairs(P:GetPlayers())do
if p~=LP and isEnemy(p)and p.Character then cc(p.Character)end end
if CFG.BOT then for _,b in ipairs(bots)do if b.Parent then cc(b)end end end
return best end

local function lockPart(ch)return getPart(ch,CFG.WALL)or getPart(ch,false)end
local function snapTo(ch)
if not ch or not alive(ch)then return end
local pt=lockPart(ch)if not pt then return end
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
if not CFG.LOCK or not locked or not alive(locked)then locked=findTarget()end
if locked then snapTo(locked)end end end end
return old(self,...)end)end)end

local lastT,tStart,tDelay=nil,0,0
pcall(function() R:UnbindFromRenderStep("DZ_CAM")end)
R:BindToRenderStep("DZ_CAM",Enum.RenderPriority.Last.Value,function()
local cam=W.CurrentCamera
local mc=LP.Character
if not mc or not alive(mc)then return end
local firing=tick()<snapUntil
if firing then
if CFG.AIM and CFG.FIRE_AIM then
if locked and alive(locked)then snapTo(locked)return end
locked=nil end return end
locked=nil
if not CFG.AIM or not aiming then return end
local t=findTarget()if not t then lastT=nil return end
if t~=lastT then lastT=t tStart=tick()tDelay=.06+math.random()*.06 end
if tick()-tStart<tDelay then return end
local pt=lockPart(t)if not pt then return end
local pos=pt.Position+Vector3.new((math.random()-.5)*.12,(math.random()-.5)*.12,(math.random()-.5)*.12)
local want=CFrame.lookAt(cam.CFrame.Position,pos)
local sm=CFG.SMOOTH*(.85+math.random()*.3)
cam.CFrame=cam.CFrame:Lerp(want,math.clamp(sm,.05,1))end)

-- Speed nhẹ
local oldWS=nil
R.Heartbeat:Connect(function()
local h=hum(LP.Character)
if h then
if CFG.SPEED then
if not oldWS then oldWS=h.WalkSpeed end
h.WalkSpeed=CFG.SPD_VAL
elseif oldWS then
h.WalkSpeed=oldWS oldWS=nil end end end)

-- No Recoil
local orig={}
local function zeroR(t,seen,force)
if type(t)~="table"or seen[t]then return end seen[t]=true
orig[t]=orig[t]or{} local st=orig[t]
for k,v in pairs(t)do
local kl=tostring(k):lower()
local rk=kl:find("recoil")or kl:find("kick")or kl:find("spread")or kl:find("climb")or kl:find("shake")or kl:find("sway")or kl:find("pattern")
local z=force or rk
if type(v)=="number"and z then st[k]=st[k]or v t[k]=0
elseif typeof(v)=="Vector2"and z then st[k]=st[k]or v t[k]=Vector2.zero
elseif typeof(v)=="Vector3"and z then st[k]=st[k]or v t[k]=Vector3.zero
elseif type(v)=="table"then zeroR(v,seen,z)end end end
local function restoreR()
for t,st in pairs(orig)do for k,v in pairs(st)do pcall(function()t[k]=v end)end end end
local function applyNoRec()
if not CFG.NO_REC then return end
for _,n in ipairs({"RecoilPatterns","WeaponStats","WeaponConfig","CameraConfig","CameraClientService","WeaponClientService"})do
local d=RS:FindFirstChild(n,true)
if d and d:IsA("ModuleScript")then
pcall(function() local m=require(d)if type(m)=="table"then zeroR(m,{},false)end end)end end end
task.spawn(function()while true do task.wait(3)if CFG.NO_REC then applyNoRec()end end end)

-- Kéo thả
local function drag(o,onClick)
local dn,mv=false,false local ds,sp
o.InputBegan:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
dn=true mv=false ds=i.Position sp=o.Position end end)
U.InputChanged:Connect(function(i)
if dn and(i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch)then
local d=i.Position-ds
if math.abs(d.X)>5 or math.abs(d.Y)>5 then mv=true end
o.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y)end end)
U.InputEnded:Connect(function(i)
if dn and(i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch)then dn=false end end)
if onClick then o.Activated:Connect(function()if not mv then onClick()end end)end end

-- ================= MENU NT PHÓNG TO =================
local gui=Instance.new("ScreenGui")
gui.Name="NT_GUI"gui.ResetOnSpawn=false gui.IgnoreGuiInset=true
gui.DisplayOrder=20 gui.Parent=LP:WaitForChild("PlayerGui")

local main=Instance.new("Frame",gui)
main.Name="Main"main.AnchorPoint=Vector2.new(.5,.5)
main.Position=UDim2.fromScale(.5,.5)
main.Size=UDim2.new(0,620,0,340)
main.BackgroundColor3=Color3.fromRGB(20,21,25)
main.BorderSizePixel=0
Instance.new("UICorner",main).CornerRadius=UDim.new(0,14)
local mStroke=Instance.new("UIStroke",main)
mStroke.Color=Color3.fromRGB(55,58,66)mStroke.Thickness=1
drag(main)

local side=Instance.new("Frame",main)
side.Size=UDim2.new(0,150,1,0)
side.BackgroundColor3=Color3.fromRGB(15,16,19)
side.BorderSizePixel=0
Instance.new("UICorner",side).CornerRadius=UDim.new(0,14)
local cover=Instance.new("Frame",side)
cover.Size=UDim2.new(0,14,1,0)cover.Position=UDim2.new(1,-14,0,0)
cover.BackgroundColor3=Color3.fromRGB(15,16,19)cover.BorderSizePixel=0

-- Logo NT
local logo=Instance.new("Frame",side)
logo.Size=UDim2.new(0,34,0,34)logo.Position=UDim2.new(0,14,0,14)
logo.BackgroundColor3=Color3.fromRGB(160,205,175)logo.BorderSizePixel=0
Instance.new("UICorner",logo).CornerRadius=UDim.new(0,10)
local lt=Instance.new("TextLabel",logo)
lt.Size=UDim2.new(1,0,1,0)lt.BackgroundTransparency=1
lt.Text="NT"lt.TextColor3=Color3.fromRGB(20,22,25)
lt.Font=Enum.Font.GothamBlack lt.TextSize=16

local lname=Instance.new("TextLabel",side)
lname.Position=UDim2.new(0,54,0,14)
lname.Size=UDim2.new(1,-60,0,18)lname.BackgroundTransparency=1
lname.Text="DZ WORKSPACE"lname.TextXAlignment=Enum.TextXAlignment.Left
lname.TextColor3=Color3.fromRGB(235,235,235)lname.Font=Enum.Font.GothamBold lname.TextSize=12
local lsub=Instance.new("TextLabel",side)
lsub.Position=UDim2.new(0,54,0,30)
lsub.Size=UDim2.new(1,-60,0,14)lsub.BackgroundTransparency=1
lsub.Text="FLOATING MENU"lsub.TextXAlignment=Enum.TextXAlignment.Left
lsub.TextColor3=Color3.fromRGB(120,125,135)lsub.Font=Enum.Font.Gotham lsub.TextSize=9

-- Nút sidebar
local function nav(txt,y,active)
local b=Instance.new("TextButton",side)
b.Size=UDim2.new(0,126,0,32)b.Position=UDim2.new(0,12,0,y)
b.BackgroundColor3=active and Color3.fromRGB(38,43,40)or Color3.fromRGB(15,16,19)
b.TextColor3=active and Color3.fromRGB(170,220,185)or Color3.fromRGB(150,155,165)
b.Text="  "..txt b.TextXAlignment=Enum.TextXAlignment.Left
b.Font=Enum.Font.GothamMedium b.TextSize=12 b.AutoButtonColor=false
b.BorderSizePixel=0
Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
if active then
local s=Instance.new("UIStroke",b)
s.Color=Color3.fromRGB(120,170,140)s.Thickness=1 end
return b end

nav("Tổng quan",70,true)
nav("Tự động ngắm",108,false)
nav("Vũ khí & Tốc độ",146,false)
nav("Cài đặt",184,false)

local dot=Instance.new("Frame",side)
dot.Position=UDim2.new(0,16,1,-44)dot.Size=UDim2.new(0,7,0,7)
dot.BackgroundColor3=Color3.fromRGB(120,210,150)dot.BorderSizePixel=0
Instance.new("UICorner",dot).CornerRadius=UDim.new(1,0)
local statTxt=Instance.new("TextLabel",side)
statTxt.Position=UDim2.new(0,28,1,-49)
statTxt.Size=UDim2.new(1,-32,0,16)statTxt.BackgroundTransparency=1
statTxt.Text="Đã kết nối · LOCAL"statTxt.TextXAlignment=Enum.TextXAlignment.Left
statTxt.TextColor3=Color3.fromRGB(150,155,165)statTxt.Font=Enum.Font.Gotham statTxt.TextSize=9
local verTxt=Instance.new("TextLabel",side)
verTxt.Position=UDim2.new(0,16,1,-26)
verTxt.Size=UDim2.new(1,-24,0,16)verTxt.BackgroundTransparency=1
verTxt.Text="NT v2 · 60 FPS"verTxt.TextXAlignment=Enum.TextXAlignment.Left
verTxt.TextColor3=Color3.fromRGB(105,110,120)verTxt.Font=Enum.Font.Gotham statTxt.TextSize=9

-- Content
local right=Instance.new("Frame",main)
right.Position=UDim2.new(0,160,0,0)
right.Size=UDim2.new(1,-160,1,0)
right.BackgroundTransparency=1 right.BorderSizePixel=0

local crumb=Instance.new("TextLabel",right)
crumb.Position=UDim2.new(0,10,0,12)
crumb.Size=UDim2.new(1,-80,0,14)crumb.BackgroundTransparency=1
crumb.Text="HỆ THỐNG / TỔNG QUAN"crumb.TextXAlignment=Enum.TextXAlignment.Left
crumb.TextColor3=Color3.fromRGB(130,135,145)crumb.Font=Enum.Font.Gotham lcrumb=crumb
crumb.TextSize=9

local title=Instance.new("TextLabel",right)
title.Position=UDim2.new(0,10,0,26)
title.Size=UDim2.new(1,-160,0,26)title.BackgroundTransparency=1
title.Text="Hệ thống hỗ trợ"title.TextXAlignment=Enum.TextXAlignment.Left
title.TextColor3=Color3.fromRGB(240,240,240)title.Font=Enum.Font.GothamBold title.TextSize=18

local subTitle=Instance.new("TextLabel",right)
subTitle.Position=UDim2.new(0,10,0,50)
subTitle.Size=UDim2.new(1,-180,0,16)subTitle.BackgroundTransparency=1
subTitle.Text="Cấu hình nhanh ESP & Aim"subTitle.TextXAlignment=Enum.TextXAlignment.Left
subTitle.TextColor3=Color3.fromRGB(125,130,140)subTitle.Font=Enum.Font.Gotham subTitle.TextSize=10

-- Counter Địch / Bot kiểu ảnh
local function counter(x,label,col)
local f=Instance.new("Frame",right)
f.Position=UDim2.new(1,x,0,12)f.Size=UDim2.new(0,42,0,58)
f.BackgroundTransparency=1
local ic=Instance.new("TextLabel",f)
ic.Size=UDim2.new(1,0,0,28)ic.BackgroundTransparency=1
ic.Text=label ic.TextColor3=col ic.Font=Enum.Font.GothamBlack ic.TextSize=16
local val=Instance.new("TextLabel",f)
val.Position=UDim2.new(0,0,0,26)val.Size=UDim2.new(1,0,0,26)
val.BackgroundTransparency=1 val.Text="0"val.TextColor3=col
val.Font=Enum.Font.GothamBlack val.TextSize=18
return val end
local cntE=counter(-120,"😠",Color3.fromRGB(240,70,70))
local cntB=counter(-70,"🤖",Color3.fromRGB(110,215,140))

-- Nút thu nhỏ / đóng
local minB=Instance.new("TextButton",right)
minB.Position=UDim2.new(1,-52,0,10)minB.Size=UDim2.new(0,22,0,22)
minB.BackgroundTransparency=1 minB.Text="—"
minB.TextColor3=Color3.fromRGB(190,190,190)minB.Font=Enum.Font.GothamBold minB.TextSize=14
minB.AutoButtonColor=false
local closeB=Instance.new("TextButton",right)
closeB.Position=UDim2.new(1,-26,0,10)closeB.Size=UDim2.new(0,22,0,22)
closeB.BackgroundTransparency=1 closeB.Text="✕"
closeB.TextColor3=Color3.fromRGB(220,110,110)closeB.Font=Enum.Font.GothamBold closeB.TextSize=13
closeB.AutoButtonColor=false

-- Tabs
local tabsF=Instance.new("Frame",right)
tabsF.Position=UDim2.new(0,10,0,72)
tabsF.Size=UDim2.new(1,-20,0,24)tabsF.BackgroundColor3=Color3.fromRGB(26,28,33)
tabsF.BorderSizePixel=0
Instance.new("UICorner",tabsF).CornerRadius=UDim.new(0,8)

local tabBtns={}
local function addTab(name,x,w)
local b=Instance.new("TextButton",tabsF)
b.Position=UDim2.new(0,x,0,2)b.Size=UDim2.new(0,w,0,20)
b.BackgroundColor3=Color3.fromRGB(45,52,48) b.BorderSizePixel=0
b.Text=name b.TextColor3=Color3.fromRGB(190,230,200)
b.Font=Enum.Font.GothamMedium b.TextSize=10 b.AutoButtonColor=false
Instance.new("UICorner",b).CornerRadius=UDim.new(0,6)
table.insert(tabBtns,b)end
addTab("ESP & Aim",4,86)
addTab("Tốc độ",94,60)
addTab("Nâng cao",158,76)

-- Grid Toggle 2 cột
local grid=Instance.new("Frame",right)
grid.Position=UDim2.new(0,10,0,102)
grid.Size=UDim2.new(1,-20,0,146)
grid.BackgroundTransparency=1

local function makeSwitch(parent,x,y,txt,get,set)
local card=Instance.new("TextButton",parent)
card.Position=UDim2.new(0.5,x,0,y)
card.Size=UDim2.new(0,206,0,24)
card.BackgroundColor3=Color3.fromRGB(30,32,38)
card.BorderSizePixel=0 card.Text=""
card.AutoButtonColor=false
Instance.new("UICorner",card).CornerRadius=UDim.new(0,6)
local lb=Instance.new("TextLabel",card)
lb.Position=UDim2.new(0,8,0,0)lb.Size=UDim2.new(1,-46,1,0)
lb.BackgroundTransparency=1 lb.Text=txt
lb.TextXAlignment=Enum.TextXAlignment.Left
lb.TextColor3=Color3.fromRGB(220,222,228)lb.Font=Enum.Font.GothamMedium lb.TextSize=10
local sw=Instance.new("Frame",card)
sw.AnchorPoint=Vector2.new(1,0.5)sw.Position=UDim2.new(1,-6,0.5,0)
sw.Size=UDim2.new(0,34,0,16)sw.BackgroundColor3=Color3.fromRGB(48,52,60)
sw.BorderSizePixel=0
Instance.new("UICorner",sw).CornerRadius=UDim.new(1,0)
local kn=Instance.new("Frame",sw)
kn.Size=UDim2.new(0,12,0,12)kn.Position=UDim2.new(0,2,0.5,-6)
kn.BackgroundColor3=Color3.fromRGB(210,215,220)kn.BorderSizePixel=0
Instance.new("UICorner",kn).CornerRadius=UDim.new(1,0)
local function rf()
local v=get()
TweenService:Create(sw,TweenInfo.new(.15),{BackgroundColor3=v and Color3.fromRGB(95,165,125)or Color3.fromRGB(48,52,60)}):Play()
TweenService:Create(kn,TweenInfo.new(.15),{Position=v and UDim2.new(1,-14,0.5,-6)or UDim2.new(0,2,0.5,-6)}):Play()
end
card.Activated:Connect(function()set(not get())rf()end)
rf()end

makeSwitch(grid,0,0,"ESP Địch",function()return CFG.ESP end,function(v)CFG.ESP=v end)
makeSwitch(grid,0,26,"ESP Bot",function()return CFG.BOT end,function(v)CFG.BOT=v end)
makeSwitch(grid,0,52,"Khung xương",function()return CFG.SKEL end,function(v)CFG.SKEL=v end)
makeSwitch(grid,0,78,"Vòng đầu",function()return CFG.HEAD_CIRCLE end,function(v)CFG.HEAD_CIRCLE=v end)
makeSwitch(grid,0,104,"Đường chỉ",function()return CFG.SNAP end,function(v)CFG.SNAP=v end)

makeSwitch(grid,216,0,"Thanh máu",function()return CFG.HPBAR end,function(v)CFG.HPBAR=v end)
makeSwitch(grid,216,26,"Aimbot",function()return CFG.AIM end,function(v)CFG.AIM=v updFov()end)
makeSwitch(grid,216,52,"Bắn là ghim",function()return CFG.FIRE_AIM end,function(v)CFG.FIRE_AIM=v end)
makeSwitch(grid,216,78,"Chống tường",function()return CFG.WALL end,function(v)CFG.WALL=v end)
makeSwitch(grid,216,104,"Chống giật",function()return CFG.NO_REC end,function(v)CFG.NO_REC=v if v then applyNoRec()else restoreR()end end)

-- Dòng phụ: Mục tiêu + Tốc độ + Giữ ngắm
local extra=Instance.new("Frame",right)
extra.Position=UDim2.new(0,10,0,254)
extra.Size=UDim2.new(1,-20,0,24)
extra.BackgroundTransparency=1

local aimHead=Instance.new("TextButton",extra)
aimHead.Size=UDim2.new(0,88,0,22)aimHead.Position=UDim2.new(0,0,0,0)
aimHead.BackgroundColor3=Color3.fromRGB(42,48,58)aimHead.BorderSizePixel=0
aimHead.Text="Mục tiêu: Đầu"aimHead.TextColor3=Color3.fromRGB(220,225,235)
aimHead.Font=Enum.Font.GothamMedium aimHead.TextSize=10 aimHead.AutoButtonColor=false
Instance.new("UICorner",aimHead).CornerRadius=UDim.new(0,6)
aimHead.Activated:Connect(function()
CFG.HEAD=not CFG.HEAD
aimHead.Text="Mục tiêu: "..(CFG.HEAD and"Đầu"or"Thân")end)

local holdAim=Instance.new("TextButton",extra)
holdAim.Size=UDim2.new(0,98,0,22)holdAim.Position=UDim2.new(0,94,0,0)
holdAim.BackgroundColor3=Color3.fromRGB(44,62,88)holdAim.BorderSizePixel=0
holdAim.Text="GIỮ ĐỂ NGẮM"holdAim.TextColor3=Color3.fromRGB(225,235,245)
holdAim.Font=Enum.Font.GothamBold holdAim.TextSize=10 holdAim.AutoButtonColor=false
Instance.new("UICorner",holdAim).CornerRadius=UDim.new(0,6)
holdAim.InputBegan:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then aiming=true end end)
holdAim.InputEnded:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then aiming=false end end)

local spdBtn=Instance.new("TextButton",extra)
spdBtn.Size=UDim2.new(0,86,0,22)spdBtn.Position=UDim2.new(1,-86,0,0)
spdBtn.BackgroundColor3=Color3.fromRGB(38,42,48)spdBtn.BorderSizePixel=0
spdBtn.Text="Tốc độ: Tắt"spdBtn.TextColor3=Color3.fromRGB(220,225,235)
spdBtn.Font=Enum.Font.GothamMedium spdBtn.TextSize=10 spdBtn.AutoButtonColor=false
Instance.new("UICorner",spdBtn).CornerRadius=UDim.new(0,6)
spdBtn.Activated:Connect(function()
CFG.SPEED=not CFG.SPEED
spdBtn.Text="Tốc độ: "..(CFG.SPEED and"Bật"or"Tắt")
spdBtn.BackgroundColor3=CFG.SPEED and Color3.fromRGB(60,110,80)or Color3.fromRGB(38,42,48)end)

-- Thanh trượt
local function makeSlider(parent,x,y,w,txt,min,max,init,fmt,set)
local holder=Instance.new("Frame",parent)
holder.Position=UDim2.new(0,x,0,y)holder.Size=UDim2.new(0,w,0,30)
holder.BackgroundTransparency=1
local lbl=Instance.new("TextLabel",holder)
lbl.Size=UDim2.new(1,-46,0,14)lbl.BackgroundTransparency=1
lbl.Text=txt lbl.TextColor3=Color3.fromRGB(170,175,185)
lbl.Font=Enum.Font.Gotham lbl.TextSize=9 lbl.TextXAlignment=Enum.TextXAlignment.Left
local val=Instance.new("TextLabel",holder)
val.Position=UDim2.new(1,-42,0,0)val.Size=UDim2.new(0,42,0,14)
val.BackgroundColor3=Color3.fromRGB(28,30,36)val.TextColor3=Color3.fromRGB(230,230,230)
val.Font=Enum.Font.GothamMedium val.TextSize=9 val.Text=fmt(init)
Instance.new("UICorner",val).CornerRadius=UDim.new(0,4)
local tr=Instance.new("Frame",holder)
tr.Position=UDim2.new(0,0,0,22)tr.Size=UDim2.new(1,0,0,3)
tr.BackgroundColor3=Color3.fromRGB(48,52,60)tr.BorderSizePixel=0
Instance.new("UICorner",tr).CornerRadius=UDim.new(1,0)
local fill=Instance.new("Frame",tr)
fill.Size=UDim2.new((init-min)/(max-min),0,1,0)
fill.BackgroundColor3=Color3.fromRGB(130,195,155)fill.BorderSizePixel=0
Instance.new("UICorner",fill).CornerRadius=UDim.new(1,0)
local kn=Instance.new("Frame",tr)
kn.AnchorPoint=Vector2.new(.5,.5)kn.Position=UDim2.new((init-min)/(max-min),0,.5,0)
kn.Size=UDim2.new(0,10,0,10)kn.BackgroundColor3=Color3.fromRGB(130,195,155)
kn.BorderSizePixel=0
Instance.new("UICorner",kn).CornerRadius=UDim.new(1,0)

local dragS=false
local function apply(px)
local p=math.clamp((px-tr.AbsolutePosition.X)/tr.AbsoluteSize.X,0,1)
local v=min+(max-min)*p
fill.Size=UDim2.new(p,0,1,0)
kn.Position=UDim2.new(p,0,.5,0)
val.Text=fmt(v)
set(v)end
tr.InputBegan:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
dragS=true apply(i.Position.X)end end)
U.InputChanged:Connect(function(i)
if dragS and(i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch)then
apply(i.Position.X)end end)
U.InputEnded:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragS=false end end)
end

makeSlider(right,10,282,200,"Tầm FOV",20,500,CFG.FOV,function(v)return tostring(math.floor(v))end,function(v)
CFG.FOV=math.floor(v)updFov()end)

makeSlider(right,220,282,200,"Tầm ESP",100,1500,CFG.MAXD,function(v)return tostring(math.floor(v))end,function(v)
CFG.MAXD=math.floor(v)end)

makeSlider(right,10,318,200,"Độ mượt Aim",0.05,0.50,CFG.SMOOTH,function(v)return string.format("%.2f",v)end,function(v)
CFG.SMOOTH=v end)

makeSlider(right,220,318,200,"Tốc độ chạy",16,150,CFG.SPD_VAL,function(v)return tostring(math.floor(v))end,function(v)
CFG.SPD_VAL=math.floor(v)end)

-- Bottom bar
local bot=Instance.new("Frame",right)
bot.Position=UDim2.new(0,10,1,-34)
bot.Size=UDim2.new(1,-20,0,26)
bot.BackgroundTransparency=1

local resetB=Instance.new("TextButton",bot)
resetB.Size=UDim2.new(0,92,0,24)resetB.Position=UDim2.new(0,0,0,0)
resetB.BackgroundColor3=Color3.fromRGB(32,34,40)resetB.BorderSizePixel=0
resetB.Text="Khôi phục mặc định"resetB.TextColor3=Color3.fromRGB(170,175,185)
resetB.Font=Enum.Font.Gotham resetB.TextSize=9 resetB.AutoButtonColor=false
Instance.new("UICorner",resetB).CornerRadius=UDim.new(0,6)
resetB.Activated:Connect(function()
CFG.FOV=150 CFG.MAXD=900 CFG.SMOOTH=0.20 CFG.SPD_VAL=45
updFov() print("[NT] Đã đặt lại mặc định")end)

local note=Instance.new("TextLabel",bot)
note.Position=UDim2.new(0,100,0,0)note.Size=UDim2.new(1,-200,0,24)
note.BackgroundTransparency=1 note.Text="Cấu hình lưu trong phiên"
note.TextColor3=Color3.fromRGB(115,120,130)note.Font=Enum.Font.Gotham note.TextSize=9

local saveB=Instance.new("TextButton",bot)
saveB.AnchorPoint=Vector2.new(1,0)saveB.Position=UDim2.new(1,0,0,0)
saveB.Size=UDim2.new(0,92,0,24)saveB.BackgroundColor3=Color3.fromRGB(160,205,175)
saveB.BorderSizePixel=0 saveB.Text="Lưu cấu hình"
saveB.TextColor3=Color3.fromRGB(20,24,22)saveB.Font=Enum.Font.GothamBold saveB.TextSize=10
saveB.AutoButtonColor=false
Instance.new("UICorner",saveB).CornerRadius=UDim.new(0,6)
saveB.Activated:Connect(function()
_G.DZ_CFG=CFG print("[NT] Đã lưu cấu hình")end)

-- Nút nổi NT
local flt=Instance.new("TextButton",gui)
flt.Name="OpenNT"flt.Size=UDim2.new(0,46,0,46)
flt.Position=UDim2.new(1,-70,.42,0)
flt.BackgroundColor3=Color3.fromRGB(24,26,31)flt.BorderSizePixel=0
flt.Text="NT"flt.TextColor3=Color3.fromRGB(170,220,185)
flt.Font=Enum.Font.GothamBlack flt.TextSize=15 flt.AutoButtonColor=false
flt.Visible=false flt.ZIndex=30
Instance.new("UICorner",flt).CornerRadius=UDim.new(1,0)
local fSt=Instance.new("UIStroke",flt)
fSt.Color=Color3.fromRGB(120,170,140)fSt.Thickness=1.5

drag(flt,function()
flt.Visible=false main.Visible=true end)

minB.Activated:Connect(function()
main.Visible=false flt.Visible=true end)
closeB.Activated:Connect(function()
main.Visible=false flt.Visible=true end)

-- Cập nhật bộ đếm + trạng thái
task.spawn(function()while true do task.wait(.5)
cntE.Text=tostring(counts.enemy)
cntB.Text=tostring(counts.bot)
statTxt.Text="Đã kết nối · Team "..tostring(myTeam())
end end)

-- Phím tắt
U.InputBegan:Connect(function(i,pr)if pr then return end
if i.KeyCode==Enum.KeyCode.E then aiming=true end
if i.KeyCode==Enum.KeyCode.RightShift then
main.Visible=not main.Visible
if main.Visible then flt.Visible=false end end end)
U.InputEnded:Connect(function(i)
if i.KeyCode==Enum.KeyCode.E then aiming=false end end)

task.spawn(function() task.wait(2) applyNoRec() end)
print("[NT MENU] Loaded | TeamId="..tostring(myTeam()))
