local P=game:GetService("Players")
local R=game:GetService("RunService")
local U=game:GetService("UserInputService")
local RS=game:GetService("ReplicatedStorage")
local W=workspace
local LP=P.LocalPlayer

local CFG={ESP=true,BOT=true,OFFSCREEN=true,SKEL=false,HEAD_CIRCLE=false,SNAP=false,HPBAR=true,
AIM_BOT=true,AIM=false,FIRE_AIM=false,AUTO_AIM=false,LOCK=true,LIVE_TRACK=true,
WALL=false,NO_REC=false,IGNORE_MOVING=true,BODY_IDX=1,FOV=450,MAXD=1500,SMOOTH=0.35}

local BODY={
{name="Đầu",names={"Head"}},
{name="Ngực",names={"UpperTorso","Torso"}},
{name="Chân",names={"LowerTorso","HumanoidRootPart"}}
}

local aiming=false
local snapUntil=0
local burstPos=nil
local targetLock=nil
local lockTime=0

local D=Drawing
local useTri=false
if D and D.new then
local ok,t=pcall(function() return D.new("Triangle") end)
if ok and t then pcall(function() t:Remove() end) useTri=true end
end

local function DN(t,props)
if not D then return nil end
local ok,d=pcall(D.new,t)
if not ok or not d then return nil end
if props then for k,v in pairs(props) do pcall(function() d[k]=v end) end end
return d
end

local function getTeamId(p)
if not p then return nil end
local c=p.Character
if c then local t=c:GetAttribute("TeamId") if t~=nil then return t end end
local t=p:GetAttribute("TeamId") if t~=nil then return t end
return nil
end
local function myTeam() return getTeamId(LP) end
local function isEnemy(p)
if not p or p==LP then return false end
local a,b=myTeam(),getTeamId(p)
if a==nil or b==nil then return false end
return tostring(a)~=tostring(b)
end
local function hum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function alive(c) local h=hum(c) return h and h.Health>0 end
local function playerOf(ch)
for _,p in ipairs(P:GetPlayers()) do if p.Character==ch then return p end end
return nil
end
local function isPlayerModel(ch) return playerOf(ch)~=nil end

local FT=Enum.RaycastFilterType.Exclude
pcall(function() if not FT then FT=Enum.RaycastFilterType.Blacklist end end)
local function rayC(f,t,ch)
local q=RaycastParams.new() q.FilterType=FT
local fi={ch} if LP.Character then table.insert(fi,LP.Character) end
q.FilterDescendantsInstances=fi
pcall(function() q.RespectCanCollide=true end)
local r=W:Raycast(f,t-f,q)
return (not r) or (r.Instance and r.Instance.Transparency>=0.9)
end
local function isVis(ch,pt)
if not pt then return false end
local cam=W.CurrentCamera if not cam then return false end
if rayC(cam.CFrame.Position,pt.Position,ch) then return true end
local lh=LP.Character and LP.Character:FindFirstChild("Head")
if lh then return rayC(lh.Position,pt.Position,ch) end
return false
end
local function partByNames(ch,names,wall)
for _,n in ipairs(names) do
local p=ch:FindFirstChild(n)
if p and p:IsA("BasePart") and (not wall or isVis(ch,p)) then return p end
end
end
local function getPart(ch,wall)
local bp=BODY[CFG.BODY_IDX]
if bp then local p=partByNames(ch,bp.names,wall) if p then return p end end
for _,bp2 in ipairs(BODY) do local p=partByNames(ch,bp2.names,wall) if p then return p end end
end

for _,n in ipairs({"DZ_FOV","KAIZO_GUI"}) do
local o=LP.PlayerGui:FindFirstChild(n) if o then o:Destroy() end
end

local fg=Instance.new("ScreenGui")
fg.Name="DZ_FOV" fg.IgnoreGuiInset=true fg.ResetOnSpawn=false fg.DisplayOrder=5
fg.Parent=LP:WaitForChild("PlayerGui")
local ring=Instance.new("Frame",fg)
ring.BackgroundTransparency=1 ring.AnchorPoint=Vector2.new(.5,.5)
ring.Position=UDim2.fromScale(.5,.5) ring.Size=UDim2.new(0,CFG.FOV,0,CFG.FOV) ring.Visible=false
Instance.new("UICorner",ring).CornerRadius=UDim.new(1,0)
local stk=Instance.new("UIStroke",ring)
stk.Color=Color3.fromRGB(255,255,255) stk.Thickness=1.5 stk.Transparency=.35
local function updFov() ring.Size=UDim2.new(0,CFG.FOV,0,CFG.FOV) ring.Visible=CFG.AIM end
updFov()

local bots={}
local function scanBots()
local list={} local pc={}
for _,p in ipairs(P:GetPlayers()) do if p.Character then pc[p.Character]=true end end
for _,o in ipairs(W:GetDescendants()) do
if o:IsA("Model") and not pc[o] then
local h=o:FindFirstChildOfClass("Humanoid")
if h and h.Health>0 then table.insert(list,o) end
end
end
bots=list
end
scanBots()
task.spawn(function()
while true do
task.wait(5)
if (CFG.ESP and CFG.BOT) or CFG.AIM_BOT then pcall(scanBots) end
end
end)

local function stripNative(ch)
for _,x in ipairs(ch:GetDescendants()) do
if x:IsA("Highlight") and x.Name~="EH" and x.Name~="BEH" then x:Destroy() end
end
end
task.spawn(function()
while true do
task.wait(.3)
if CFG.ESP then
for _,p in ipairs(P:GetPlayers()) do if p~=LP and p.Character then pcall(stripNative,p.Character) end end
end
end
end)

local E={}

local function ToScreen(pos)
local cam=W.CurrentCamera
if not cam then return Vector2.new(0,0),false end
local v,on=cam:WorldToViewportPoint(pos)
return Vector2.new(v.X,v.Y),(v.Z>0 and on)
end

local function GetHead(ch)
for _,n in ipairs({"Head","head","UpperTorso","Torso"}) do
local p=ch:FindFirstChild(n)
if p and p:IsA("BasePart") then return p end
end
local best,bestY=nil,-math.huge
for _,v in ipairs(ch:GetDescendants()) do
if v:IsA("BasePart") and v.Name~="HumanoidRootPart" and v.Position.Y>bestY then bestY=v.Position.Y best=v end
end
return best
end
local function GetRoot(ch)
return ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("LowerTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChildWhichIsA("BasePart")
end
local function GetBones(ch)
local B={} local h=ch:FindFirstChild("Head")
local ut=ch:FindFirstChild("UpperTorso") local lt=ch:FindFirstChild("LowerTorso")
if ut and lt then
if h then table.insert(B,{h,ut}) end
table.insert(B,{ut,lt})
local lul,rul=ch:FindFirstChild("LeftUpperLeg"),ch:FindFirstChild("RightUpperLeg")
local lua,rua=ch:FindFirstChild("LeftUpperArm"),ch:FindFirstChild("RightUpperArm")
if lul then table.insert(B,{lt,lul}) end
if rul then table.insert(B,{lt,rul}) end
if lua then table.insert(B,{ut,lua}) end
if rua then table.insert(B,{ut,rua}) end
else
local t=ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
if h and t then table.insert(B,{h,t}) end
for _,n in ipairs({"Left Arm","Right Arm","Left Leg","Right Leg"}) do
local x=ch:FindFirstChild(n)
if x and t then table.insert(B,{t,x}) end
end
end
return B
end

local function BoxBounds(ch)
local head=GetHead(ch) local root=GetRoot(ch)
if not head or not root then return nil end
local tVP,tOn=ToScreen(head.Position+Vector3.new(0,1,0))
local off=root.Name=="HumanoidRootPart" and 3 or 2.5
local bVP,bOn=ToScreen(root.Position-Vector3.new(0,off,0))
if not tOn and not bOn then return nil end
local h=math.abs(tVP.Y-bVP.Y)
if h<5 then return nil end
local w=h*0.55
return tVP.X-w/2,math.min(tVP.Y,bVP.Y),w,h
end
local function HPCol(pct)
if pct>0.6 then return Color3.fromRGB(50,255,50)
elseif pct>0.3 then return Color3.fromRGB(255,180,0)
else return Color3.fromRGB(255,50,50) end
end
local function GetHPChar(ch)
local h=hum(ch) if h then return h.Health,h.MaxHealth end
return 100,100
end
local function GetDistChar(ch)
local my=LP.Character
if not ch or not my then return math.huge end
local r=GetRoot(ch) local mr=GetRoot(my)
if r and mr then return (r.Position-mr.Position).Magnitude end
return math.huge
end
local function calcArrow(cam,worldPos,vp)
local center=Vector2.new(vp.X/2,vp.Y/2)
local rel=cam.CFrame:PointToObjectSpace(worldPos)
local dir=Vector2.new(rel.X,-rel.Y)
if dir.Magnitude<0.5 then
if rel.Z>0 then dir=Vector2.new(0,1) else dir=Vector2.new(0,-1) end
end
dir=dir.Unit
local radius=math.min(vp.X,vp.Y)/2-80
return center+dir*radius,dir
end

local function mkESP(ch,col,isBot)
local o={bot=isBot,bones=GetBones(ch)}
o.boxOut=DN("Square",{Visible=false,Color=Color3.fromRGB(0,0,0),Thickness=3,Filled=false})
o.box=DN("Square",{Visible=false,Color=col,Thickness=1.5,Filled=false})
o.name=DN("Text",{Visible=false,Color=col,Size=13,Center=true,Outline=true,OutlineColor=Color3.fromRGB(0,0,0),Text=ch.Name})
o.dist=DN("Text",{Visible=false,Color=Color3.fromRGB(180,180,180),Size=11,Center=true,Outline=true,OutlineColor=Color3.fromRGB(0,0,0)})
o.hpbg=DN("Square",{Visible=false,Color=Color3.fromRGB(0,0,0),Thickness=1,Filled=true})
o.hpfill=DN("Square",{Visible=false,Color=Color3.fromRGB(50,255,50),Thickness=1,Filled=true})
o.hptxt=DN("Text",{Visible=false,Color=Color3.fromRGB(255,255,255),Size=10,Center=true,Outline=true,OutlineColor=Color3.fromRGB(0,0,0)})
return o
end

local function ensureSkel(o)
if o.skel then return end
o.skel={}
for i=1,6 do o.skel[i]=DN("Line",{Visible=false,Thickness=1.5,Transparency=.15}) end
end
local function ensureHead(o)
if not o.head then o.head=DN("Circle",{Visible=false,Thickness=2,Filled=false}) end
end
local function ensureSnap(o)
if not o.snap then o.snap=DN("Line",{Visible=false,Thickness=1}) end
end
local function ensureArrow(o)
if not o.tail then o.tail=DN("Line",{Visible=false,Thickness=3}) end
if not o.arrowDist then o.arrowDist=DN("Text",{Visible=false,Size=12,Center=true,Outline=true,OutlineColor=Color3.fromRGB(0,0,0)}) end
if not o.arrow then
if useTri then o.arrow=DN("Triangle",{Visible=false,Filled=true})
else o.arrow=DN("Line",{Visible=false,Thickness=3}) end
end
end
local function hideCore(o)
for _,k in ipairs({"boxOut","box","name","dist","hpbg","hpfill","hptxt"}) do
local d=o[k] if d then d.Visible=false end
end
if o.skel then for _,l in ipairs(o.skel) do if l then l.Visible=false end end end
if o.head then o.head.Visible=false end
if o.snap then o.snap.Visible=false end
end
local function hideArrow(o)
if o.tail then o.tail.Visible=false end
if o.arrow then o.arrow.Visible=false end
if o.arrowDist then o.arrowDist.Visible=false end
end
local function HideAll(o)
if not o then return end
hideCore(o) hideArrow(o)
end
local function delESP(o)
if not o then return end
for _,k in ipairs({"boxOut","box","name","dist","hpbg","hpfill","hptxt","head","snap","tail","arrow","arrowDist"}) do
local d=o[k] if d then pcall(function() d:Remove() end) end
end
if o.skel then for _,l in ipairs(o.skel) do if l then pcall(function() l:Remove() end) end end end
end

local function updESP(ch,o,col,isBot,cam,mp)
if not D or not o or not o.box then return end
if not alive(ch) then HideAll(o) return end
local root=GetRoot(ch) local head=GetHead(ch)
if not root or not head then HideAll(o) return end
local d=(root.Position-mp).Magnitude
if d>CFG.MAXD then HideAll(o) return end
local vp=cam.ViewportSize
local hs,hon=ToScreen(head.Position)
local margin=40
local inside=hon and hs.X>margin and hs.X<vp.X-margin and hs.Y>margin and hs.Y<vp.Y-margin

if not inside then
hideCore(o)
if CFG.OFFSCREEN then
ensureArrow(o)
local pos,dir=calcArrow(cam,head.Position,vp)
local perp=Vector2.new(-dir.Y,dir.X)
o.tail.Color=col o.tail.From=pos-dir*18 o.tail.To=pos o.tail.Visible=true
o.arrow.Color=col
if useTri then
o.arrow.PointA=pos+dir*12 o.arrow.PointB=pos-dir*4+perp*7 o.arrow.PointC=pos-dir*4-perp*7
else
o.arrow.From=pos-dir*4 o.arrow.To=pos+dir*10
end
o.arrow.Visible=true
o.arrowDist.Color=col o.arrowDist.Position=pos+Vector2.new(0,14)
o.arrowDist.Text=math.floor(d/3.14).."m" o.arrowDist.Visible=true
else hideArrow(o) end
return
end
hideArrow(o)

local x,y,w,h=BoxBounds(ch)
if not x then hideCore(o) return end
local tcol=(targetLock==ch) and Color3.fromRGB(255,50,50) or col
o.boxOut.Position=Vector2.new(x-1,y-1) o.boxOut.Size=Vector2.new(w+2,h+2) o.boxOut.Visible=true
o.box.Color=tcol o.box.Position=Vector2.new(x,y) o.box.Size=Vector2.new(w,h) o.box.Visible=true

if CFG.HPBAR then
local cur,max=GetHPChar(ch) local pct=math.clamp(cur/math.max(max,1),0,1)
local bW=4 local bX=x-7 local fH=math.max(1,math.floor(h*pct))
o.hpbg.Position=Vector2.new(bX,y) o.hpbg.Size=Vector2.new(bW,h) o.hpbg.Visible=true
o.hpfill.Position=Vector2.new(bX,y+(h-fH)) o.hpfill.Size=Vector2.new(bW,fH)
o.hpfill.Color=HPCol(pct) o.hpfill.Visible=true
o.hptxt.Text=math.floor(cur).."hp" o.hptxt.Position=Vector2.new(bX+bW/2,y-14) o.hptxt.Visible=true
else
o.hpbg.Visible=false o.hpfill.Visible=false o.hptxt.Visible=false
end

o.name.Text=(isBot and "[BOT] " or "")..ch.Name
o.name.Color=col o.name.Position=Vector2.new(x+w/2,y-15) o.name.Visible=true
o.dist.Text="["..math.floor(d/3.14).."m]"
o.dist.Position=Vector2.new(x+w/2,y+h+2) o.dist.Visible=true

if CFG.SKEL then
ensureSkel(o)
if not o.bones or #o.bones==0 then o.bones=GetBones(ch) end
for i=1,6 do
local l=o.skel[i] local pair=o.bones[i]
if l and pair and pair[1] and pair[2] and pair[1].Parent and pair[2].Parent then
local ap,aon=ToScreen(pair[1].Position) local bp,bon=ToScreen(pair[2].Position)
if aon and bon then l.Color=col l.From=ap l.To=bp l.Visible=true else l.Visible=false end
elseif l then l.Visible=false end
end
elseif o.skel then for _,l in ipairs(o.skel) do l.Visible=false end end

if CFG.HEAD_CIRCLE then
ensureHead(o)
local hp2,hon2=ToScreen(head.Position)
if hon2 then o.head.Color=col o.head.Position=hp2 o.head.Radius=math.clamp(h*.11,6,26) o.head.Visible=true
else o.head.Visible=false end
elseif o.head then o.head.Visible=false end

if CFG.SNAP then
ensureSnap(o)
o.snap.Color=col o.snap.From=Vector2.new(vp.X/2,vp.Y)
o.snap.To=Vector2.new(x+w/2,y+h) o.snap.Visible=true
elseif o.snap then o.snap.Visible=false end
end

R:BindToRenderStep("DZ_ESP",Enum.RenderPriority.Last.Value+3,function()
if not D then return end
local cam=W.CurrentCamera if not cam then return end
local mc=LP.Character local mr=mc and GetRoot(mc)
local mp=mr and mr.Position or cam.CFrame.Position
for ch,o in pairs(E) do
if not ch.Parent or not alive(ch) then delESP(o) E[ch]=nil end
end
if not CFG.ESP then
for _,o in pairs(E) do HideAll(o) end
return
end
local mt=myTeam()
if mt==nil then
for _,o in pairs(E) do HideAll(o) end
return
end
local seen={}
for _,p in ipairs(P:GetPlayers()) do
if p~=LP and p.Character then
local ch=p.Character
if alive(ch) and isEnemy(p) then
seen[ch]=true
if not E[ch] then E[ch]=mkESP(ch,Color3.fromRGB(255,60,60),false) end
updESP(ch,E[ch],Color3.fromRGB(255,60,60),false,cam,mp)
elseif E[ch] then HideAll(E[ch]) end
end
end
if CFG.BOT then
for _,b in ipairs(bots) do
if b.Parent and alive(b) then
seen[b]=true
if not E[b] then E[b]=mkESP(b,Color3.fromRGB(255,180,0),true) end
updESP(b,E[b],Color3.fromRGB(255,180,0),true,cam,mp)
end
end
end
for ch,o in pairs(E) do if not seen[ch] then HideAll(o) end end
end)
local function botAllowed(b)
if not CFG.AIM_BOT then return false end
if CFG.IGNORE_MOVING then
local nm=b.Name:lower()
if nm:find("runner") then return false end
local rt=GetRoot(b)
if rt then local v=rt.AssemblyLinearVelocity if v and v.Magnitude>2.5 then return false end end
end
return true
end

local function validateLock()
if not targetLock then return false end
if not targetLock.Parent or not alive(targetLock) then targetLock=nil return false end
local plr=playerOf(targetLock)
if plr then
if not isEnemy(plr) then targetLock=nil return false end
else
if not botAllowed(targetLock) then targetLock=nil return false end
end
local mc=LP.Character
if mc then
local mr=GetRoot(mc) local tr=GetRoot(targetLock)
if mr and tr and (tr.Position-mr.Position).Magnitude>CFG.MAXD then targetLock=nil return false end
end
return true
end

local function findTarget()
local cam=W.CurrentCamera if not cam then return nil end
local sc=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2)
local rad=CFG.FOV/2
local best,bd=nil,nil
local function cc(ch)
if not alive(ch) then return end
local pt=getPart(ch,CFG.WALL) if not pt then return end
local v,on=cam:WorldToViewportPoint(pt.Position)
if not on or v.Z<=0 then return end
local dx,dy=v.X-sc.X,v.Y-sc.Y
local dd=math.sqrt(dx*dx+dy*dy)
if dd<=rad and (not bd or dd<bd) then best,bd=ch,dd end
end
for _,p in ipairs(P:GetPlayers()) do
if p~=LP and isEnemy(p) and p.Character then cc(p.Character) end
end
if CFG.AIM_BOT then
for _,b in ipairs(bots) do if b.Parent and botAllowed(b) then cc(b) end end
end
return best
end

local function lockPart(ch) return getPart(ch,CFG.WALL) or getPart(ch,false) end
local function setCam(pos,alpha)
if not pos then return end
local cam=W.CurrentCamera if not cam then return end
local want=CFrame.lookAt(cam.CFrame.Position,pos)
if alpha>=1 then cam.CFrame=want
else cam.CFrame=cam.CFrame:Lerp(want,math.clamp(alpha,.05,1)) end
end

local function triggerFire()
if not CFG.AIM or not CFG.FIRE_AIM then return end
snapUntil=tick()+.35
pcall(function()
if CFG.LOCK and validateLock() then
local pt=lockPart(targetLock)
if pt then burstPos=pt.Position setCam(burstPos,.9) end
return
end
local t=findTarget()
if not t then burstPos=nil return end
local pt=lockPart(t)
if not pt then burstPos=nil return end
targetLock=t lockTime=tick() burstPos=pt.Position setCam(burstPos,.9)
end)
end

local wf=RS:FindFirstChild("WeaponFire",true)
local hooked=false
if wf and wf:IsA("RemoteEvent") and hookfunction then
pcall(function()
local old
old=hookfunction(wf.FireServer,function(self,...)
pcall(triggerFire)
return old(self,...)
end)
hooked=true
end)
end
if not hooked and getrawmetatable and setreadonly and newcclosure then
pcall(function()
local mt=getrawmetatable(game)
local old=mt.__namecall
setreadonly(mt,false)
mt.__namecall=newcclosure(function(self,...)
local m=getnamecallmethod()
if m=="FireServer" and typeof(self)=="Instance" and self.Name=="WeaponFire" then pcall(triggerFire) end
return old(self,...)
end)
setreadonly(mt,true)
end)
end

U.InputBegan:Connect(function(i,pr)
if pr then return end
if i.UserInputType==Enum.UserInputType.MouseButton1 then triggerFire() end
end)

pcall(function() R:UnbindFromRenderStep("DZ_CAM") end)
R:BindToRenderStep("DZ_CAM",Enum.RenderPriority.Last.Value+2,function()
local cam=W.CurrentCamera local mc=LP.Character
if not cam or not mc or not alive(mc) then return end
if CFG.AIM and CFG.FIRE_AIM and tick()<snapUntil and burstPos then
if CFG.LIVE_TRACK and targetLock and alive(targetLock) then
local pt=lockPart(targetLock)
if pt then burstPos=pt.Position setCam(burstPos,.6) return end
end
setCam(burstPos,1) return
end
if tick()>=snapUntil then burstPos=nil end
if not CFG.AIM then targetLock=nil return end
if not (aiming or CFG.AUTO_AIM) then
if tick()-lockTime>.5 then targetLock=nil end
return
end
if CFG.LOCK then
if validateLock() then
local pt=lockPart(targetLock)
if pt then setCam(pt.Position,CFG.SMOOTH) end
return
end
targetLock=findTarget() lockTime=tick()
if not targetLock then return end
local pt=lockPart(targetLock)
if pt then setCam(pt.Position,CFG.SMOOTH) end
return
end
local t=findTarget()
if not t then return end
targetLock=t lockTime=tick()
local pt=lockPart(t)
if pt then setCam(pt.Position,CFG.SMOOTH) end
end)

local orig={}
local function zeroR(t,seen,force)
if type(t)~="table" or seen[t] then return end
seen[t]=true orig[t]=orig[t] or {}
local st=orig[t]
for k,v in pairs(t) do
local kl=tostring(k):lower()
local rk=kl:find("recoil") or kl:find("kick") or kl:find("spread") or kl:find("climb") or kl:find("shake") or kl:find("sway") or kl:find("pattern")
local z=force or rk
if type(v)=="number" and z then st[k]=st[k] or v t[k]=0
elseif typeof(v)=="Vector2" and z then st[k]=st[k] or v t[k]=Vector2.zero
elseif typeof(v)=="Vector3" and z then st[k]=st[k] or v t[k]=Vector3.zero
elseif type(v)=="table" then zeroR(v,seen,z) end
end
end
local function restoreR()
for t,st in pairs(orig) do
for k,v in pairs(st) do pcall(function() t[k]=v end) end
end
end
local function applyNoRec()
if not CFG.NO_REC then return end
for _,n in ipairs({"RecoilPatterns","WeaponStats","WeaponConfig","CameraConfig","CameraClientService","WeaponClientService"}) do
local d=RS:FindFirstChild(n,true)
if d and d:IsA("ModuleScript") then
pcall(function()
local m=require(d)
if type(m)=="table" then zeroR(m,{},false) end
end)
end
end
end
task.spawn(function()
while true do task.wait(3) if CFG.NO_REC then pcall(applyNoRec) end end
end)

local function tap(btn,fn)
local last=0
btn.Activated:Connect(function()
if tick()-last<.2 then return end
last=tick() pcall(fn)
end)
end
local function dragOnly(handle,obj,onClick)
local dn,mv=false,false local ds,sp
handle.InputBegan:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
dn=true mv=false ds=i.Position sp=obj.Position
end
end)
U.InputChanged:Connect(function(i)
if dn and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
local d=i.Position-ds
if math.abs(d.X)>6 or math.abs(d.Y)>6 then mv=true end
if mv then obj.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end
end
end)
U.InputEnded:Connect(function(i)
if dn and (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) then
dn=false
if not mv and onClick then pcall(onClick) end
end
end)
end

local gui=Instance.new("ScreenGui")
gui.Name="KAIZO_GUI" gui.ResetOnSpawn=false gui.IgnoreGuiInset=true
gui.DisplayOrder=20 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=LP:WaitForChild("PlayerGui")

local main=Instance.new("Frame",gui) main.Name="Main"
main.AnchorPoint=Vector2.new(.5,.5) main.Position=UDim2.fromScale(.5,.5)
main.Size=UDim2.new(0,480,0,404) main.BackgroundColor3=Color3.fromRGB(20,21,25)
main.BorderSizePixel=0 main.Active=false
Instance.new("UICorner",main).CornerRadius=UDim.new(0,12)
local mSt=Instance.new("UIStroke",main) mSt.Color=Color3.fromRGB(55,58,66) mSt.Thickness=1

local top=Instance.new("Frame",main) top.Size=UDim2.new(1,0,0,38)
top.BackgroundColor3=Color3.fromRGB(16,17,21) top.BorderSizePixel=0 top.Active=true
Instance.new("UICorner",top).CornerRadius=UDim.new(0,12)

local logo=Instance.new("Frame",top) logo.Position=UDim2.new(0,12,0,7)
logo.Size=UDim2.new(0,24,0,24) logo.BackgroundColor3=Color3.fromRGB(160,205,175)
logo.BorderSizePixel=0 logo.Active=false
Instance.new("UICorner",logo).CornerRadius=UDim.new(0,7)
local lgt=Instance.new("TextLabel",logo) lgt.Size=UDim2.new(1,0,1,0) lgt.BackgroundTransparency=1
lgt.Text="K" lgt.TextColor3=Color3.fromRGB(20,22,25) lgt.Font=Enum.Font.GothamBold lgt.TextSize=14

local title=Instance.new("TextLabel",top) title.Position=UDim2.new(0,44,0,5)
title.Size=UDim2.new(0,200,0,16) title.BackgroundTransparency=1 title.Text="Kaizo Hub"
title.TextXAlignment=Enum.TextXAlignment.Left title.TextColor3=Color3.fromRGB(240,240,240)
title.Font=Enum.Font.GothamBold title.TextSize=13
local sub=Instance.new("TextLabel",top) sub.Position=UDim2.new(0,44,0,20)
sub.Size=UDim2.new(0,240,0,12) sub.BackgroundTransparency=1 sub.Text="DROPZONE · ESP + AIM"
sub.TextXAlignment=Enum.TextXAlignment.Left sub.TextColor3=Color3.fromRGB(120,125,135)
sub.Font=Enum.Font.Gotham sub.TextSize=9

local minB=Instance.new("TextButton",top) minB.AnchorPoint=Vector2.new(1,0)
minB.Position=UDim2.new(1,-36,0,7) minB.Size=UDim2.new(0,24,0,24)
minB.BackgroundColor3=Color3.fromRGB(36,38,44) minB.BorderSizePixel=0 minB.Text="-"
minB.TextColor3=Color3.fromRGB(220,220,220) minB.Font=Enum.Font.GothamBold minB.TextSize=16
minB.AutoButtonColor=false minB.Active=true
Instance.new("UICorner",minB).CornerRadius=UDim.new(0,6)
local closeB=Instance.new("TextButton",top) closeB.AnchorPoint=Vector2.new(1,0)
closeB.Position=UDim2.new(1,-8,0,7) closeB.Size=UDim2.new(0,24,0,24)
closeB.BackgroundColor3=Color3.fromRGB(70,36,36) closeB.BorderSizePixel=0 closeB.Text="X"
closeB.TextColor3=Color3.fromRGB(240,210,210) closeB.Font=Enum.Font.GothamBold closeB.TextSize=12
closeB.AutoButtonColor=false closeB.Active=true
Instance.new("UICorner",closeB).CornerRadius=UDim.new(0,6)

dragOnly(top,main)
tap(minB,function() main.Visible=false end)
tap(closeB,function() main.Visible=false end)

local hud=Instance.new("Frame",main) hud.Position=UDim2.new(0,12,0,46)
hud.Size=UDim2.new(1,-24,0,24) hud.BackgroundColor3=Color3.fromRGB(26,28,34)
hud.BorderSizePixel=0 hud.Active=false
Instance.new("UICorner",hud).CornerRadius=UDim.new(0,7)
local hudText=Instance.new("TextLabel",hud) hudText.Size=UDim2.new(1,0,1,0)
hudText.BackgroundTransparency=1 hudText.Font=Enum.Font.GothamBold hudText.TextSize=11
hudText.TextColor3=Color3.fromRGB(225,228,235) hudText.Text="Người: 0 | Địch: 0 | Bot: 0"

local grid=Instance.new("Frame",main) grid.Position=UDim2.new(0,12,0,76)
grid.Size=UDim2.new(1,-24,0,208) grid.BackgroundTransparency=1

local function swCard(x,y,txt,get,set)
local card=Instance.new("TextButton",grid) card.Position=UDim2.new(0,x,0,y)
card.Size=UDim2.new(0,214,0,24) card.BackgroundColor3=Color3.fromRGB(30,32,38)
card.BorderSizePixel=0 card.Text="" card.AutoButtonColor=false card.Active=true
Instance.new("UICorner",card).CornerRadius=UDim.new(0,6)
local lb=Instance.new("TextLabel",card) lb.Position=UDim2.new(0,8,0,0)
lb.Size=UDim2.new(1,-46,1,0) lb.BackgroundTransparency=1 lb.Text=txt
lb.TextXAlignment=Enum.TextXAlignment.Left lb.TextColor3=Color3.fromRGB(220,222,228)
lb.Font=Enum.Font.GothamMedium lb.TextSize=10 lb.Active=false
local sw=Instance.new("Frame",card) sw.AnchorPoint=Vector2.new(1,.5)
sw.Position=UDim2.new(1,-6,.5,0) sw.Size=UDim2.new(0,34,0,16)
sw.BackgroundColor3=Color3.fromRGB(48,52,60) sw.BorderSizePixel=0 sw.Active=false
Instance.new("UICorner",sw).CornerRadius=UDim.new(1,0)
local kn=Instance.new("Frame",sw) kn.Size=UDim2.new(0,12,0,12)
kn.Position=UDim2.new(0,2,.5,-6) kn.BackgroundColor3=Color3.fromRGB(210,215,220)
kn.BorderSizePixel=0 kn.Active=false
Instance.new("UICorner",kn).CornerRadius=UDim.new(1,0)
local function refresh()
local v=get()
sw.BackgroundColor3=v and Color3.fromRGB(95,165,125) or Color3.fromRGB(48,52,60)
kn.Position=v and UDim2.new(1,-14,.5,-6) or UDim2.new(0,2,.5,-6)
end
tap(card,function() set(not get()) refresh() end)
refresh()
end

swCard(0,0,"ESP Địch",function() return CFG.ESP end,function(v) CFG.ESP=v end)
swCard(0,26,"ESP Bot",function() return CFG.BOT end,function(v) CFG.BOT=v end)
swCard(0,52,"Mũi tên ngoài MH",function() return CFG.OFFSCREEN end,function(v) CFG.OFFSCREEN=v end)
swCard(0,78,"Khung xương",function() return CFG.SKEL end,function(v) CFG.SKEL=v end)
swCard(0,104,"Vòng đầu",function() return CFG.HEAD_CIRCLE end,function(v) CFG.HEAD_CIRCLE=v end)
swCard(0,130,"Đường chỉ",function() return CFG.SNAP end,function(v) CFG.SNAP=v end)
swCard(0,156,"Thanh máu",function() return CFG.HPBAR end,function(v) CFG.HPBAR=v end)
swCard(0,182,"Aim Bot",function() return CFG.AIM_BOT end,function(v) CFG.AIM_BOT=v end)

swCard(220,0,"Aimbot",function() return CFG.AIM end,function(v) CFG.AIM=v updFov() if not v then targetLock=nil end end)
swCard(220,26,"Bắn là ghim",function() return CFG.FIRE_AIM end,function(v) CFG.FIRE_AIM=v end)
swCard(220,52,"Tự động ngắm",function() return CFG.AUTO_AIM end,function(v) CFG.AUTO_AIM=v end)
swCard(220,78,"Khóa mục tiêu",function() return CFG.LOCK end,function(v) CFG.LOCK=v if not v then targetLock=nil end end)
swCard(220,104,"Bám sống",function() return CFG.LIVE_TRACK end,function(v) CFG.LIVE_TRACK=v end)
swCard(220,130,"Chống tường",function() return CFG.WALL end,function(v) CFG.WALL=v end)
swCard(220,156,"Chống giật",function() return CFG.NO_REC end,function(v) CFG.NO_REC=v if v then pcall(applyNoRec) else restoreR() end end)
swCard(220,182,"Bỏ bot chạy",function() return CFG.IGNORE_MOVING end,function(v) CFG.IGNORE_MOVING=v end)

local extra=Instance.new("Frame",main) extra.Position=UDim2.new(0,12,0,290)
extra.Size=UDim2.new(1,-24,0,24) extra.BackgroundTransparency=1

local function extraBtn(txt,x,cb)
local b=Instance.new("TextButton",extra)
b.Size=UDim2.new(0,108,0,22) b.Position=UDim2.new(0,x,0,0)
b.BackgroundColor3=Color3.fromRGB(42,48,58) b.BorderSizePixel=0
b.Text=txt b.TextColor3=Color3.fromRGB(225,230,240)
b.Font=Enum.Font.GothamMedium b.TextSize=9 b.AutoButtonColor=false b.Active=true
Instance.new("UICorner",b).CornerRadius=UDim.new(0,6)
if cb then tap(b,cb) end
return b
end

local bpBtn
bpBtn=extraBtn("Mục tiêu: "..BODY[CFG.BODY_IDX].name,0,function()
CFG.BODY_IDX=CFG.BODY_IDX%#BODY+1
bpBtn.Text="Mục tiêu: "..BODY[CFG.BODY_IDX].name
end)

local holdB=Instance.new("TextButton",extra)
holdB.Size=UDim2.new(0,108,0,22) holdB.Position=UDim2.new(0,114,0,0)
holdB.BackgroundColor3=Color3.fromRGB(44,62,88) holdB.BorderSizePixel=0
holdB.Text="GIỮ ĐỂ NGẮM" holdB.TextColor3=Color3.fromRGB(225,235,245)
holdB.Font=Enum.Font.GothamBold holdB.TextSize=9 holdB.AutoButtonColor=false holdB.Active=true
Instance.new("UICorner",holdB).CornerRadius=UDim.new(0,6)
holdB.InputBegan:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then aiming=true end
end)
holdB.InputEnded:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then aiming=false end
end)

extraBtn("GHIM 1 PHÁT",228,function() triggerFire() end)
extraBtn("BỎ KHÓA",342,function() targetLock=nil burstPos=nil snapUntil=0 end)

local function slider(x,y,w,txt,min,max,init,fmt,set)
local holder=Instance.new("Frame",main) holder.Position=UDim2.new(0,x,0,y)
holder.Size=UDim2.new(0,w,0,34) holder.BackgroundTransparency=1
local lbl=Instance.new("TextLabel",holder) lbl.Size=UDim2.new(1,-46,0,14)
lbl.BackgroundTransparency=1 lbl.Text=txt lbl.TextColor3=Color3.fromRGB(170,175,185)
lbl.Font=Enum.Font.Gotham lbl.TextSize=9 lbl.TextXAlignment=Enum.TextXAlignment.Left
local val=Instance.new("TextLabel",holder) val.Position=UDim2.new(1,-42,0,0)
val.Size=UDim2.new(0,42,0,14) val.BackgroundColor3=Color3.fromRGB(28,30,36)
val.TextColor3=Color3.fromRGB(230,230,230) val.Font=Enum.Font.GothamBold val.TextSize=9 val.Text=fmt(init)
Instance.new("UICorner",val).CornerRadius=UDim.new(0,4)
local bar=Instance.new("TextButton",holder) bar.Position=UDim2.new(0,0,0,24)
bar.Size=UDim2.new(1,0,0,10) bar.BackgroundColor3=Color3.fromRGB(48,52,60)
bar.BorderSizePixel=0 bar.Text="" bar.AutoButtonColor=false bar.Active=true
local fill=Instance.new("Frame",bar) fill.Size=UDim2.new((init-min)/(max-min),0,0,3)
fill.Position=UDim2.new(0,0,0,3) fill.BackgroundColor3=Color3.fromRGB(130,195,155) fill.BorderSizePixel=0
Instance.new("UICorner",fill).CornerRadius=UDim.new(1,0)
local kn=Instance.new("Frame",bar) kn.AnchorPoint=Vector2.new(.5,.5)
kn.Position=UDim2.new((init-min)/(max-min),0,.5,0) kn.Size=UDim2.new(0,10,0,10)
kn.BackgroundColor3=Color3.fromRGB(130,195,155) kn.BorderSizePixel=0
Instance.new("UICorner",kn).CornerRadius=UDim.new(1,0)
local dragging=false
local function apply(px)
local p=math.clamp((px-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
local v=min+(max-min)*p
fill.Size=UDim2.new(p,0,0,3) kn.Position=UDim2.new(p,0,.5,0)
val.Text=fmt(v) set(v)
end
bar.InputBegan:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=true apply(i.Position.X) end
end)
U.InputChanged:Connect(function(i)
if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then apply(i.Position.X) end
end)
U.InputEnded:Connect(function(i)
if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end
end)
end

slider(12,322,210,"Tầm FOV",50,900,CFG.FOV,function(v) return tostring(math.floor(v)) end,function(v) CFG.FOV=math.floor(v) updFov() end)
slider(248,322,210,"Tầm ESP",100,1500,CFG.MAXD,function(v) return tostring(math.floor(v)) end,function(v) CFG.MAXD=math.floor(v) end)
slider(12,358,210,"Độ mượt Aim",0.05,1.00,CFG.SMOOTH,function(v) return string.format("%.2f",v) end,function(v) CFG.SMOOTH=v end)

local tip=Instance.new("TextLabel",main) tip.Position=UDim2.new(0,248,0,358)
tip.Size=UDim2.new(0,210,0,32) tip.BackgroundTransparency=1
tip.TextColor3=Color3.fromRGB(130,135,145) tip.Font=Enum.Font.Gotham tip.TextSize=9
tip.TextXAlignment=Enum.TextXAlignment.Left tip.Text="RightShift: menu\nK: bật/tắt menu"

local kBtn=Instance.new("TextButton",gui) kBtn.Name="K_Toggle"
kBtn.Size=UDim2.new(0,44,0,44) kBtn.Position=UDim2.new(1,-64,.42,0)
kBtn.BackgroundColor3=Color3.fromRGB(24,26,31) kBtn.BorderSizePixel=0 kBtn.Text="K"
kBtn.TextColor3=Color3.fromRGB(170,220,185) kBtn.Font=Enum.Font.GothamBold kBtn.TextSize=18
kBtn.AutoButtonColor=false kBtn.Active=true kBtn.ZIndex=30
Instance.new("UICorner",kBtn).CornerRadius=UDim.new(1,0)
local kSt=Instance.new("UIStroke",kBtn) kSt.Color=Color3.fromRGB(120,170,140) kSt.Thickness=1.5
dragOnly(kBtn,kBtn,function() main.Visible=not main.Visible end)

task.spawn(function()
while true do
task.wait(.4)
local total,en=0,0
for _,p in ipairs(P:GetPlayers()) do
if p~=LP and p.Character and alive(p.Character) then
total=total+1
if isEnemy(p) then en=en+1 end
end
end
local bc=0
for _,b in ipairs(bots) do if b.Parent and alive(b) then bc=bc+1 end end
local tm=myTeam()
local tmTxt=tm~=nil and tostring(tm) or "Chưa vào trận"
hudText.Text="Người: "..total.." | Địch: "..en.." | Bot: "..bc.." | Team: "..tmTxt
end
end)

U.InputBegan:Connect(function(i,pr)
if pr then return end
if i.KeyCode==Enum.KeyCode.RightShift then main.Visible=not main.Visible end
if i.KeyCode==Enum.KeyCode.E then aiming=true end
end)
U.InputEnded:Connect(function(i)
if i.KeyCode==Enum.KeyCode.E then aiming=false end
end)

task.spawn(function()
task.wait(2)
if CFG.NO_REC then pcall(applyNoRec) end
end)
print("[Kaizo Hub v7] Giữ đủ chức năng, bỏ Speed | ESP Kaizo Prime | Team="..tostring(myTeam()))
