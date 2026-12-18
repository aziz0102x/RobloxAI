-- Inxv Hub v15.10 Beta | Mobile-first module launcher
-- Only use game modules in experiences that permit their functionality.
-- No purchase, trading or external AI services. Optional verified training click event.
local Players=game:GetService("Players")
local TS=game:GetService("TweenService")
local PF=game:GetService("PathfindingService")
local GS=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local WS=game:GetService("Workspace")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local ROOT="InxvHub"
for _,name in ipairs({ROOT,"OfflineLernKI_v2"}) do
    local old=pg:FindFirstChild(name)
    if old then
        local unload=old:FindFirstChild("UnloadSignal")
        if unload and unload:IsA("BindableEvent") then
            unload:Fire()
            task.wait(0.25)
        end
        if old.Parent then warn("Inxv Hub: Bitte alte Instanz zuerst entladen."); return end
    end
end
if pg:FindFirstChild("OfflineLernKI") then
    warn("Inxv Hub: Alte Lern-KI v1 zuerst stoppen und Spiel neu betreten."); return
end

local C={
    bg=Color3.fromRGB(20,21,24), panel=Color3.fromRGB(29,30,34),
    card=Color3.fromRGB(44,45,50), hover=Color3.fromRGB(58,59,64),
    border=Color3.fromRGB(72,73,80), white=Color3.fromRGB(248,248,250),
    muted=Color3.fromRGB(161,162,171), purple=Color3.fromRGB(157,153,252),
    cyan=Color3.fromRGB(97,170,255), green=Color3.fromRGB(72,218,122),
    red=Color3.fromRGB(255,99,105)
}
local dead=false
local rootConnections, pageConnections={},{}
local activeCleanup
local transition=0
local page="hub"
local minimized=true
local layoutPage
local function make(class,parent,props)
    local o=Instance.new(class)
    for k,v in pairs(props or {}) do o[k]=v end
    o.Parent=parent
    return o
end
local function bind(sig,fn,scope)
    local c=sig:Connect(fn)
    local list=scope or rootConnections
    list[#list+1]=c
    return c
end
local function disconnect(list)
    for _,c in ipairs(list) do c:Disconnect() end
    table.clear(list)
end
local function corner(o,r) make("UICorner",o,{CornerRadius=UDim.new(0,r or 10)}) end
local function stroke(o,c,t)
    return make("UIStroke",o,{Color=c or C.border,Thickness=t or 1,Transparency=0.48})
end
local function tw(o,d,props)
    local a=TS:Create(o,TweenInfo.new(d,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),props)
    a:Play(); return a
end
local function label(parent,t,x,y,w,h,size,color,font)
    return make("TextLabel",parent,{
        BackgroundTransparency=1,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        Text=t,TextSize=size or 14,TextColor3=color or C.white,Font=font or Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,
        TextTruncate=Enum.TextTruncate.AtEnd
    })
end
local function button(parent,t,x,y,w,h,fn,scope,bg,fg)
    local b=make("TextButton",parent,{
        Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=bg or C.card,
        BorderSizePixel=0,AutoButtonColor=false,Text=t,TextColor3=fg or C.white,
        Font=Enum.Font.GothamBold,TextSize=14
    })
    corner(b,11)
    local press=make("UIScale",b,{Scale=1})
    bind(b.InputBegan,function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then tw(press,0.12,{Scale=0.93}) end
    end,scope)
    bind(b.InputEnded,function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then tw(press,0.2,{Scale=1}) end
    end,scope)
    local normal=bg or C.card
    local hovered=false
    local function paint()
        if not b.Parent then return end
        local active=b.Text:find(": AN",1,true)~=nil
        local color=active and Color3.fromRGB(30,83,55) or normal
        b.BackgroundColor3=hovered and color:Lerp(C.white,0.07) or color
    end
    bind(b:GetPropertyChangedSignal("Text"),paint,scope)
    bind(b.MouseEnter,function() hovered=true; paint() end,scope)
    bind(b.MouseLeave,function() hovered=false; paint() end,scope)
    bind(b.Activated,function()
        if not dead then fn() end
    end,scope)
    return b
end

local gui=make("ScreenGui",pg,{Name=ROOT,ResetOnSpawn=false,DisplayOrder=80,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local signal=make("BindableEvent",gui,{Name="UnloadSignal"})
-- ScreenGui itself provides AbsoluteSize/AbsolutePosition; no full-screen GuiObject.
local safe=gui
local staleTest=pg:FindFirstChild("InxvClickballInputTest")
if staleTest and staleTest:IsA("ScreenGui") then staleTest:Destroy() end
local shell=make("CanvasGroup",safe,{
    Name="Window",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
    Size=UDim2.fromOffset(620,288),BackgroundColor3=C.bg,BackgroundTransparency=0.06,
    BorderSizePixel=0,GroupTransparency=1,ClipsDescendants=true,Visible=false
})
corner(shell,25); stroke(shell,Color3.fromRGB(124,125,133),1)
local scale=make("UIScale",shell,{Scale=1})
make("UIGradient",shell,{Rotation=90,Color=ColorSequence.new(Color3.fromRGB(255,255,255),Color3.fromRGB(210,210,215))})
local head=make("Frame",shell,{Size=UDim2.new(1,0,0,48),BackgroundTransparency=1,Active=true})
local logo=make("Frame",head,{Position=UDim2.fromOffset(12,9),Size=UDim2.fromOffset(30,30),BackgroundColor3=C.card,BorderSizePixel=0})
corner(logo,10); stroke(logo,C.muted,1)
local logoText=label(logo,"X",0,0,30,30,17,C.white,Enum.Font.GothamBlack)
logoText.TextXAlignment=Enum.TextXAlignment.Center
local title=label(head,"Inxv",52,6,250,20,16,C.white,Enum.Font.GothamBold)
local subtitle=label(head,"V 1 5 . 8 BETA",53,26,250,14,9,C.muted,Enum.Font.GothamMedium)
local body=make("CanvasGroup",shell,{Position=UDim2.fromOffset(12,50),Size=UDim2.fromOffset(596,224),BackgroundTransparency=1})
local footer=label(shell,"",0,0,1,1,10,C.muted)
footer.Visible=false
local homeIndicator=make("Frame",shell,{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-5),Size=UDim2.fromOffset(64,3),BackgroundColor3=C.muted,BackgroundTransparency=0.35,BorderSizePixel=0})
corner(homeIndicator,4)
local launcher=make("TextButton",safe,{
    Name="InxvFloatingLogo",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.1),
    Size=UDim2.fromOffset(40,40),BackgroundColor3=Color3.fromRGB(28,29,33),BackgroundTransparency=0.13,
    BorderSizePixel=0,AutoButtonColor=false,Text="X",TextColor3=C.white,TextSize=21,
    Font=Enum.Font.GothamBlack,Visible=true,ZIndex=40
})
corner(launcher,15); stroke(launcher,Color3.fromRGB(178,179,187),1)
local launcherScale=make("UIScale",launcher,{Scale=1})
local unloadHub,renderHub,openModule
local minBtn,closeBtn,consoleBtn
local function rect(o,x,y,w,h)
    o.Position=UDim2.fromOffset(x,y); o.Size=UDim2.fromOffset(w,h)
end
local function section(parent)
    local f=make("Frame",parent,{BackgroundColor3=C.panel,BorderSizePixel=0})
    corner(f,17); stroke(f); return f
end
local function viewport()
    local size=safe.AbsoluteSize
    if size.X>0 and size.Y>0 then return size end
    local camera=WS.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(800,450)
end
local function fit()
    local v=viewport()
    local wide=v.X>=v.Y*1.25
    local width,height=wide and 620 or 360,wide and 288 or 494
    local bw,bh=width-24,height-64
    scale.Scale=math.clamp(math.min(1,(v.X-16)/width,(v.Y-16)/height),0.1,1)
    shell.Size=UDim2.fromOffset(width,height)
    rect(body,12,50,bw,bh)
    rect(title,52,6,math.max(44,width-190),20)
    rect(subtitle,53,26,math.max(44,width-190),14)
    if consoleBtn then rect(consoleBtn,width-126,8,44,32) end
    if minBtn then rect(minBtn,width-77,8,32,32) end
    if closeBtn then rect(closeBtn,width-40,8,32,32) end
    if layoutPage then layoutPage(wide,bw,bh) end
end
local function dock()
    local v=viewport()
    local p=launcher.AbsolutePosition-safe.AbsolutePosition+launcher.AbsoluteSize/2
    if launcher.AbsoluteSize.X>0 then
        launcher.Position=UDim2.fromOffset(math.clamp(p.X,22,math.max(22,v.X-22)),math.clamp(p.Y,22,math.max(22,v.Y-22)))
    end
    shell.Position=UDim2.fromScale(0.5,0.5)
end
fit()
local cameraConnection
local function watchCamera()
    if cameraConnection then cameraConnection:Disconnect(); cameraConnection=nil end
    local camera=WS.CurrentCamera
    if camera then cameraConnection=camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        fit(); dock()
    end) end
    fit()
end
bind(WS:GetPropertyChangedSignal("CurrentCamera"),watchCamera)
bind(safe:GetPropertyChangedSignal("AbsoluteSize"),function()
    fit(); dock()
end)
watchCamera()
local drag,origin,startPos,dragTarget
local moved=false
local function beginDrag(i,target)
    if i.UserInputType~=Enum.UserInputType.Touch and i.UserInputType~=Enum.UserInputType.MouseButton1 then return end
    if drag then return end
    drag=i; origin=i.Position; dragTarget=target; moved=false
    startPos=target.AbsolutePosition-safe.AbsolutePosition+target.AbsoluteSize/2
end
bind(head.InputBegan,function(i)
    if i.Position.X>head.AbsolutePosition.X+head.AbsoluteSize.X-132*scale.Scale then return end
    beginDrag(i,shell)
end)
bind(launcher.InputBegan,function(i) beginDrag(i,launcher); tw(launcherScale,0.1,{Scale=0.92}) end)
bind(UIS.InputChanged,function(i)
    if not drag or not dragTarget then return end
    if i~=drag and not (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then return end
    local d=i.Position-origin
    if d.Magnitude>7 then moved=true end
    if not moved then return end
    local v=viewport(); local half=dragTarget.AbsoluteSize/2
    dragTarget.Position=UDim2.fromOffset(math.clamp(startPos.X+d.X,math.min(half.X,v.X/2),math.max(v.X-half.X,v.X/2)),
        math.clamp(startPos.Y+d.Y,math.min(half.Y,v.Y/2),math.max(v.Y-half.Y,v.Y/2)))
end)
local function toggleMin()
    minimized=not minimized
    body.Visible=not minimized
    shell.Visible=not minimized
    launcher.Visible=minimized
    fit()
    if minimized then
        launcherScale.Scale=0.85; tw(launcherScale,0.22,{Scale=1})
    else
        local target=scale.Scale
        scale.Scale=target*0.94; shell.GroupTransparency=0.24
        tw(scale,0.22,{Scale=target}); tw(shell,0.22,{GroupTransparency=0})
    end
end
bind(UIS.InputEnded,function(i)
    if i~=drag then return end
    local target=dragTarget; local didMove=moved
    drag=nil; dragTarget=nil
    if target==launcher then
        tw(launcherScale,0.15,{Scale=1})
        if not didMove and minimized and not dead then toggleMin() end
    end
end)
bind(UIS.WindowFocusReleased,function() drag=nil; dragTarget=nil; launcherScale.Scale=1 end)
local consoleOpening=false
consoleBtn=button(head,"Log",292,8,56,44,function()
    if consoleOpening or dead then return end
    consoleOpening=true
    task.spawn(function()
        local starter=game:GetService("StarterGui")
        local opened=false
        for _=1,5 do
            if dead then break end
            local ok=pcall(function() starter:SetCore("DevConsoleVisible",true) end)
            if ok then opened=true; break end
            task.wait(0.2)
        end
        if not opened and not dead then
            consoleBtn.Text="/console"
            warn("[Inxv] Developer console unavailable; use /console in chat.")
            task.wait(2)
            if not dead and consoleBtn.Parent then consoleBtn.Text="Log" end
        end
        consoleOpening=false
    end)
end,rootConnections,C.card)
consoleBtn.TextSize=11
minBtn=button(head,"−",365,8,36,44,toggleMin,rootConnections,C.card)
closeBtn=button(head,"×",410,8,32,44,function() unloadHub(false) end,rootConnections,Color3.fromRGB(49,32,30),C.red)
minBtn.TextSize=17; closeBtn.TextSize=17
fit()
local function clearPage()
    layoutPage=nil
    if activeCleanup then pcall(activeCleanup); activeCleanup=nil end
    disconnect(pageConnections)
    for _,o in ipairs(body:GetChildren()) do o:Destroy() end
end
unloadHub=function(external)
    if dead then return end
    dead=true; transition=transition+1
    clearPage(); disconnect(rootConnections)
    if cameraConnection then cameraConnection:Disconnect(); cameraConnection=nil end
    if not external and gui.Parent then gui:Destroy() end
end
bind(signal.Event,function() unloadHub(false) end)
bind(gui.Destroying,function() unloadHub(true) end)

-- Register each future game here. Its build function receives the shared UI
-- helpers and can return a cleanup function. No game-specific module is installed yet.
-- Example fields: id, title, description, places (set of numeric PlaceIds), build.
local modules={}
local function supported(m)
    return m.demo==true or (m.places and m.places[game.PlaceId]==true) or (m.universe~=nil and game.GameId==m.universe)
end
-- Titan Evolution: game-specific read-only dashboard, no simulated inputs or purchases.
local titan={
    id="titan-evolution",title="+1 Titan Evolution!",description="Training / Route / Progress",icon="T",
    places={[86483978642092]=true},universe=10769541317,
    build=function(ctx)
        local body=ctx.body
        local features={
            {key="power",title="Power",names={"power","strength","kraft"},hint="Trainiere durch die Spielsteuerung."},
            {key="wins",title="Wins",names={"wins","victories","siege"},hint="Durchbrich Wände."},
            {key="rebirth",title="Rebirth",names={"rebirth","rebirths","wiedergeburt"},hint="Prüfe die kostenlose Rebirth-Option."},
            {key="evolution",title="Evolution",names={"evolution","titan","titans","transformation"},hint="Prüfe freigeschaltete Titanen."},
            {key="pets",title="Pets",names={"pets","pet","egg","eggs","hatch","haustiere","eier"},hint="Prüfe verfügbare kostenlose Optionen."},
            {key="rewards",title="Rewards",names={"rewards","reward","daily","gift","gifts","playtime","geschenk","geschenkfertig","spielzeitbelohnungen","playtimerewards"},hint="Prüfe fällige Geschenke."},
            {key="quests",title="Quests",names={"quest","quests","mission","missions","missionen"},hint="Prüfe aktive Aufgaben."},
            {key="world",title="World",names={"world","worlds","liberia","ocean"},hint="Prüfe die nächste Welt."},
            {key="titles",title="Titles",names={"title","titles"},hint="Prüfe verfügbare Titel."},
            {key="equipment",title="Equipment",names={"equipment","equip","items","inventory","upgrade","upgrades","inventar","verbesserungen","gegenstaende"},hint="Vergleiche verfügbare Ausrüstung."}
        }
        local function normalize(t) return string.lower(tostring(t or "")):gsub("[%s_%-%p]","") end
        local function exact(f,k)
            k=normalize(k)
            for _,n in ipairs(f.names) do if k==n then return true end end
            return false
        end
        local function valid(v)
            return type(v)=="number" and v==v and math.abs(v)<math.huge
        end
        local function format(v)
            if not valid(v) then return "—" end
            local a=math.abs(v)
            for _,p in ipairs({{1e12,"T"},{1e9,"B"},{1e6,"M"},{1e3,"K"}}) do
                if a>=p[1] then return string.format("%.2f%s",v/p[1],p[2]) end
            end
            return tostring(v)
        end
        local function localValues()
            local found={}
            local function put(k,v)
                if not valid(v) then return end
                for _,f in ipairs(features) do if found[f.key]==nil and exact(f,k) then found[f.key]=v end end
            end
            local ls=player:FindFirstChild("leaderstats")
            if ls then
                for _,o in ipairs(ls:GetChildren()) do
                    if o:IsA("IntValue") or o:IsA("NumberValue") then put(o.Name,o.Value) end
                end
            end
            for k,v in pairs(player:GetAttributes()) do put(k,v) end
            return found
        end
        local forbidden={"robux","gamepass","purchase","checkout","buy","shop","store","premium","trade","kauf","zahlung","price"}
        local function blocked(t)
            t=string.lower(t or "")
            for _,w in ipairs(forbidden) do if t:find(w,1,true) then return true end end
            return utf8.len(t)~=nil and (t:find("r$",1,true)~=nil or t:find("",1,true)~=nil)
        end
        local function visible(o)
            local p=o
            while p and p~=pg do
                if p:IsA("GuiObject") and not p.Visible then return false end
                if p:IsA("ScreenGui") and not p.Enabled then return false end
                if p.Name=="ExperienceChat" or p.Name=="Chat" or p.Name=="BubbleChat" then return false end
                p=p.Parent
            end
            return p==pg
        end
        local fields={}
        local main=make("Frame",body,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
        local statsPanel=section(main)
        local statsTitle=label(statsPanel,"LIVE / TITAN",12,5,170,22,11,C.purple,Enum.Font.GothamBold)
        local statTiles={}
        for i,k in ipairs({"power","wins","rebirth"}) do
            local tile=make("Frame",statsPanel,{BackgroundColor3=C.card,BorderSizePixel=0})
            corner(tile,11); statTiles[k]=tile
            label(tile,string.upper(k),9,3,95,16,10,C.muted,Enum.Font.GothamBold)
            fields[k]=label(tile,"—",9,18,140,26,19,k=="power" and C.green or C.white,Enum.Font.GothamBold)
        end
        local rateLabel=label(statsPanel,"POWER/S  —",12,0,170,20,12,C.cyan,Enum.Font.GothamBold)
        local bagLabel=label(statsPanel,"TRAINING  —",12,0,170,20,11,C.muted,Enum.Font.GothamMedium)
        local state=label(main,"Bereit",0,0,100,20,11,C.muted)
        local actionsPanel=section(main)
        local actionsTitle=label(actionsPanel,"STEUERUNG",12,4,220,19,11,C.purple,Enum.Font.GothamBold)
        local alive=true
        local farmWorker, farmMode=nil,nil
        local farmToken=0
        local controls=nil
        local controlLocked=false
        local trainingSpot=nil
        local trainingReport=""
        local route={}
        local activePath=nil
        -- Optional local navigation speed; never force a server correction.
        local speedEnabled=false
        local speedBtn
        local clickBtn
        local clickEnabled=false
        local clickCount=0
        local clickRemote
        local clickEpoch=0
        local rebirthBtn
        local rebirthEnabled=false
        local rebirthEpoch=0
        local rebirthBusy=false
        local rebirthCount=0
        local auraEnabled=false
        local auraBtn
        local speedRecord=nil
        local function restoreSpeed()
            local rec=speedRecord; speedRecord=nil
            if rec and rec.h.Parent then
                pcall(function()
                    if math.abs(rec.h.WalkSpeed-rec.target)<0.01 then rec.h.WalkSpeed=rec.normal end
                end)
            end
        end
        local function applySpeed(h)
            restoreSpeed()
            if not speedEnabled or not h or not h.Parent then return end
            local base=h.WalkSpeed
            if base<=0 or base~=base or base==math.huge then return end
            local target=base*3
            local ok=pcall(function() h.WalkSpeed=target end)
            if ok then speedRecord={h=h,base=base,normal=base,target=target,paused=false} end
        end
        local function character()
            local c=player.Character
            if not c then return end
            local h=c:FindFirstChildOfClass("Humanoid")
            local r=c:FindFirstChild("HumanoidRootPart")
            if h and r and h.Health>0 then return c,h,r end
        end
        local function halt()
            local _,h,r=character()
            if h then pcall(function() h:MoveTo(r.Position); h:Move(Vector3.zero,false) end) end
            if controlLocked and controls then pcall(function() controls:Enable() end) end
            controlLocked=false; controls=nil
        end
        local function acquire()
            if controlLocked then return end
            local ok,c=pcall(function()
                local ps=player:FindFirstChild("PlayerScripts")
                local m=ps and ps:FindFirstChild("PlayerModule")
                return m and require(m):GetControls()
            end)
            if ok and c then controls=c; controlLocked=pcall(function() c:Disable() end) end
        end
        local farmStatus=state
        local routeStatus
        local function message(t)
            if farmStatus and farmStatus.Parent then farmStatus.Text=t end
            if routeStatus and routeStatus.Parent then routeStatus.Text=t end
        end
        local function setClick(v)
            clickEnabled=v
            clickEpoch=clickEpoch+1
            clickRemote=nil
            if clickBtn and clickBtn.Parent then
                clickBtn.Text=v and "SERVERCLICK: AN" or "SERVERCLICK: AUS"
                clickBtn.TextColor3=v and C.green or C.white
            end
        end
        local function setRebirth(v)
            rebirthBusy=false
            rebirthEnabled=v
            rebirthEpoch=rebirthEpoch+1
            rebirthCount=0
            if rebirthBtn and rebirthBtn.Parent then
                rebirthBtn.Text=v and "REBIRTH: AN" or "REBIRTH: AUS"
                rebirthBtn.TextColor3=v and C.green or C.white
            end
        end
        local function setAura(v)
            auraEnabled=v
            if auraBtn and auraBtn.Parent then
                auraBtn.Text=v and "KILLAURA: AN" or "KILLAURA: AUS"
                auraBtn.TextColor3=v and C.green or C.white
            end
        end
        local function stopFarm(t,keepSpeed)
            if not keepSpeed then
                setClick(false)
                setRebirth(false)
                setAura(false)
                speedEnabled=false; restoreSpeed()
                if speedBtn and speedBtn.Parent then speedBtn.Text="SPEED x3: AUS"; speedBtn.TextColor3=C.white end
            end
            farmToken=farmToken+1; farmMode=nil
            if farmWorker then pcall(task.cancel,farmWorker); farmWorker=nil end
            if activePath then pcall(function() activePath:Destroy() end); activePath=nil end
            halt(); message(t or "Gestoppt")
        end
        local function modal()
            local ok,v=pcall(function() return GS.MenuIsOpen end)
            return ok and v==true
        end
        local function walk(target,token)
            local c,h,r=character()
            if not c then return false,"Kein Charakter" end
            if (r.Position-target).Magnitude>350 then return false,"Ziel zu weit entfernt" end
            if (r.Position-target).Magnitude<4 then return true end
            local path=PF:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=4})
            activePath=path
            local ok=pcall(function() path:ComputeAsync(r.Position,target) end)
            local success=ok and path.Status==Enum.PathStatus.Success
            local points=success and path:GetWaypoints() or {}
            path:Destroy(); activePath=nil
            if not success then return false,"Kein Pfad zum Lernpunkt" end
            for _,w in ipairs(points) do
                if token~=farmToken or not alive then return false,"Gestoppt" end
                if modal() then return false,"Spielmenü geöffnet" end
                if player.Character~=c or h.Health<=0 then return false,"Charakter gewechselt" end
                local deadline=os.clock()+8
                if w.Action==Enum.PathWaypointAction.Jump then h.Jump=true end
                h:MoveTo(w.Position)
                while (Vector3.new(r.Position.X,0,r.Position.Z)-Vector3.new(w.Position.X,0,w.Position.Z)).Magnitude>2.6 or math.abs(r.Position.Y-w.Position.Y)>6 do
                    if not alive or token~=farmToken then return false,"Gestoppt" end
                    if modal() or player.Character~=c or h.Health<=0 then return false,"Menü oder Respawn" end
                    if os.clock()>deadline then return false,"Weg blockiert" end
                    task.wait(speedEnabled and 0.05 or 0.12)
                end
            end
            return true
        end
        -- Read-only discovery of streamed training labels and their local zone metadata.
        -- Unknown entitlement is never treated as free. No prompts or purchases.
        local function trainingText(o)
            local t=tostring(o.Text or "")
            local ok,v=pcall(function() return o.ContentText end)
            if ok and type(v)=="string" and v~="" then t=v end
            return t:gsub("<[^>]*>","")
        end
        local function multiplier(t)
            t=string.lower(tostring(t or "")):gsub("<[^>]*>",""):gsub("×","x"):gsub(",",".")
            if not (t:find("kraft",1,true) or t:find("power",1,true) or t:find("strength",1,true) or t:find("training",1,true)) then return nil end
            local raw=t:match("x%s*(%d+%.?%d*)") or t:match("(%d+%.?%d*)%s*x")
            local v=tonumber(raw)
            if v and v>0 and v<=1e9 then return v end
        end
        local paidTerms={"robux","gamepass","game pass","premium","purchase","paid","buy","kaufen","kauf","shop","vip","golden","goldene","goldentasche","skip"}
        local bagRequirements={[75]=15,[100]=18,[150]=20}
        local function unlockedText(t)
            local n=normalize(tostring(t or ""):gsub("<[^>]*>",""))
            n=n:gsub("✓",""):gsub("✔",""):gsub("✅",""):gsub("️",""):gsub("☑","")
            return n=="free" or n=="kostenlos" or n=="gratis" or n=="unlocked" or n=="entsperrt" or n=="freigeschaltet"
        end
        local function includes(t,terms)
            t=string.lower(tostring(t or ""))
            for _,word in ipairs(terms) do if t:find(word,1,true) then return true end end
            return false
        end
        local function zoneState(node)
            local free,paid=false,false
            local obj=node
            -- Local context only: avoid inheriting a different platform's access flags.
            for depth=1,3 do
                if not obj or obj==WS then break end
                if includes(obj.Name,paidTerms) then paid=true end
                for k,v in pairs(obj:GetAttributes()) do
                    local key=normalize(k)
                    if (key=="free" or key=="isfree" or key=="unlocked" or key=="isunlocked") and v==true then free=true end
                    if key=="cost" or key=="price" or key=="robuxprice" or key=="robuxcost" then
                        if type(v)=="number" then
                            if v>0 then paid=true elseif v==0 and (key=="cost" or key=="price") then free=true end
                        end
                    end
                    if (key=="requiresgamepass" or key=="paid" or key=="locked" or key=="islocked" or key=="premiumonly" or key=="viponly") and v==true then paid=true end
                    if (key=="gamepassid" or key=="productid" or key=="requiredgamepass") and type(v)=="number" and v>0 then paid=true end
                end
                local checked=0
                for _,ch in ipairs(obj:GetChildren()) do
                    checked=checked+1; if checked>60 then break end
                    if ch:IsA("TextLabel") or ch:IsA("TextButton") then
                        local t=string.lower(ch.Text)
                        if includes(t,paidTerms) or t:find("",1,true) then paid=true end
                        if unlockedText(t) then free=true end
                    end
                end
                obj=obj.Parent
            end
            return free and not paid,paid
        end
        local function worldAnchor(obj)
            local g=obj:FindFirstAncestorWhichIsA("BillboardGui") or obj:FindFirstAncestorWhichIsA("SurfaceGui")
            if not g or not g.Enabled then return nil end
            local a=g.Adornee or g.Parent
            if a and a:IsA("Attachment") then return a.WorldPosition,a.Parent end
            if a and a:IsA("BasePart") then return a.Position,a end
            if a and a:IsA("Model") then return a:GetPivot().Position,a end
            local p=g:FindFirstAncestorWhichIsA("BasePart")
            if p then return p.Position,p end
            local m=g:FindFirstAncestorWhichIsA("Model")
            if m then return m:GetPivot().Position,m end
            return nil
        end
        local function discoverTraining(scanRadius)
            local c,h,r=character()
            if not c then return {},0,0 end
            local candidates={}; local checked=0
            local all=WS:GetDescendants()
            for _,o in ipairs(pg:GetDescendants()) do
                if not o:IsDescendantOf(gui) then all[#all+1]=o end
            end
            local rebirths=localValues().rebirth
            local rp=RaycastParams.new(); rp.FilterType=Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances={c}; rp.RespectCanCollide=true
            for _,o in ipairs(all) do
                checked=checked+1
                if checked%600==0 then task.wait() end
                if not alive then return {},0,0 end
                if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Visible then
                    local mult=multiplier(trainingText(o)) or multiplier(o.Text)
                    if mult then
                        local pos,anchor=worldAnchor(o)
                        if pos and anchor and (pos-r.Position).Magnitude<=(scanRadius or 500) then
                            local free,paid=zoneState(o)
                            local af,ap=zoneState(anchor)
                            paid=paid or ap; free=(free or af) and not paid
                            -- Inspect only this bag's own world label, not nearby bags.
                            local billboard=o:FindFirstAncestorWhichIsA("BillboardGui") or o:FindFirstAncestorWhichIsA("SurfaceGui")
                            if billboard then
                                local multiCount=0
                                for _,d in ipairs(billboard:GetDescendants()) do
                                    if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and (multiplier(trainingText(d)) or multiplier(d.Text)) then multiCount=multiCount+1 end
                                end
                                if multiCount==1 then
                                    for _,d in ipairs(billboard:GetDescendants()) do
                                        if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible then
                                            local t=trainingText(d)
                                            if unlockedText(t) or unlockedText(d.Text) then free=true end
                                            if includes(t,paidTerms) or t:find("",1,true) then paid=true end
                                        end
                                    end
                                end
                            end
                            local required=bagRequirements[mult]
                            if mult==300 then paid=true end
                            -- The user confirmed x40 is a regular unlocked bag; retain all paid exclusions.
                            if mult==40 then free=true end
                            if required then
                                if rebirths~=nil then free=rebirths>=required end
                            elseif mult~=40 and mult>=50 then
                                -- Unknown high-tier bags still require explicit confirmation.
                                free=false
                            end
                            free=free and not paid
                            local ground=WS:Raycast(pos+Vector3.new(0,2,0),Vector3.new(0,-45,0),rp)
                            local target=nil
                            if ground and ground.Material~=Enum.Material.Water then
                                local gf,gp=zoneState(ground.Instance)
                                if gp then paid=true; free=false end
                                target=ground.Position+Vector3.new(0,math.clamp(h.HipHeight+r.Size.Y/2,2,6),0)
                            end
                            local duplicate=false
                            for _,q in ipairs(candidates) do
                                if q.mult==mult and (q.anchor-pos).Magnitude<8 then
                                    q.paid=q.paid or paid; q.free=(q.free or free) and not q.paid
                                    duplicate=true; break
                                end
                            end
                            if not duplicate and #candidates<80 then candidates[#candidates+1]={anchor=pos,pos=target,mult=mult,free=free,paid=paid,required=required,object=anchor} end
                        end
                    end
                end
            end
            table.sort(candidates,function(a,b) return a.mult>b.mult end)
            local safeCount=0; local unknown=0
            for _,q in ipairs(candidates) do
                if q.free and q.pos and not q.paid then safeCount=safeCount+1
                elseif not q.paid then unknown=unknown+1 end
            end
            return candidates,safeCount,unknown
        end
        local function beginFarm(mode)
            stopFarm(nil,true)
            if mode=="wins" and #route==0 then message("Erst Wandroute markieren."); return end
            farmMode=mode
            local token=farmToken
            farmWorker=task.spawn(function()
                local ok,err=pcall(function()
                    acquire()
                    if mode=="power" then
                        message("Scanne Trainingsplätze ...")
                        local candidates,safeCount,unknown=discoverTraining()
                        if not alive or token~=farmToken then return end
                        trainingReport=string.format("%d erkannt | %d frei | %d unklar",#candidates,safeCount,unknown)
                        message(trainingReport)
                        local selected=nil
                        for _,q in ipairs(candidates) do
                            if q.free and not q.paid and q.pos then
                                if not alive or token~=farmToken or modal() then return end
                                message("Prüfe freien Platz x"..tostring(q.mult))
                                acquire()
                                local reached=walk(q.pos,token)
                                halt()
                                if reached then
                                    local b=localValues().power
                                    task.wait(4)
                                    if not alive or token~=farmToken then return end
                                    local a=localValues().power
                                    if b and a and a>b and not modal() then
                                        selected=q; trainingSpot=q.pos
                                        break
                                    end
                                end
                            end
                        end
                        if not selected then
                            if not trainingSpot then message(trainingReport.." | Kein bestätigter Platz"); return end
                            message("Auto-Suche ohne Treffer | nutze manuell geprüften Platz")
                            acquire()
                            local reached,why=walk(trainingSpot,token)
                            halt()
                            if not reached then message(why); return end
                        end
                        halt()
                        local before=localValues().power
                        local chosenMult=selected and selected.mult or 0
                        local chosenName=selected and ("x"..tostring(selected.mult)) or "manueller Platz"
                        local lastScan=os.clock()
                        message("Training "..chosenName)
                        while alive and token==farmToken do
                            task.wait(3)
                            if not alive or token~=farmToken then return end
                            local _,_,r=character()
                            if modal() then message("Training unterbrochen."); return end
                            if rebirthBusy or not r then
                                continue
                            end
                            if os.clock()-lastScan>=12 then
                                lastScan=os.clock()
                                local upgrades=discoverTraining()
                                if not alive or token~=farmToken then return end
                                for _,q in ipairs(upgrades) do
                                    if q.free and not q.paid and q.pos and q.mult>chosenMult then
                                        message("Wechsle auf x"..q.mult)
                                        acquire()
                                        local reached=walk(q.pos,token)
                                        halt()
                                        if not alive or token~=farmToken then return end
                                        if reached then
                                            trainingSpot=q.pos; chosenMult=q.mult; chosenName="x"..q.mult
                                            before=localValues().power
                                            break
                                        end
                                    end
                                end
                            end
                            if (r.Position-trainingSpot).Magnitude>8 then
                                acquire()
                                local yes,reason=walk(trainingSpot,token)
                                halt()
                                if not yes then message(reason); return end
                            end
                            local now=localValues().power
                            if before and now then message("Training "..chosenName.." | Δ "..format(now-before)) end
                        end
                    else
                        local before=localValues().wins
                        for i,p in ipairs(route) do
                            message("Wandroute "..i.."/"..#route)
                            local reached,why=walk(p,token)
                            if not reached then message(why); return end
                            local deadline=os.clock()+8
                            while alive and token==farmToken and os.clock()<deadline do
                                if modal() then message("Spielmenü geöffnet."); return end
                                task.wait(0.25)
                            end
                            if token~=farmToken or not alive then return end
                        end
                        local now=localValues().wins
                        message(before and now and ("Route beendet | Δ Wins "..format(now-before)) or "Route beendet")
                    end
                end)
                if token==farmToken then
                    farmMode=nil; farmWorker=nil; halt()
                    if not ok then message("Navigation: "..tostring(err):sub(1,80)) end
                end
            end)
        end
        local routePage=make("Frame",body,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false})
        local function setRoute(v)
            main.Visible=not v; routePage.Visible=v
        end
        
        clickBtn=ctx.button(actionsPanel,"SERVERCLICK: AUS",8,130,138,36,function()
            setClick(not clickEnabled)
            clickCount=0
            message(clickEnabled and "Prüfe Click-Event ..." or "ServerClick aus.")
        end,pageConnections,C.card)
        rebirthBtn=ctx.button(actionsPanel,"REBIRTH: AUS",154,130,136,36,function()
            setRebirth(not rebirthEnabled)
            message(rebirthEnabled and "Warte auf 100% Wiedergeburt." or "Auto Rebirth aus.")
        end,pageConnections,C.card)
        clickBtn.TextSize=13
        rebirthBtn.TextSize=13
        auraBtn=ctx.button(actionsPanel,"KILLAURA: AUS",298,130,138,36,function()
            setAura(not auraEnabled)
            message(auraEnabled and "PvE-Aura: Gegner suchen. Hub minimieren." or "KillAura aus.")
        end,pageConnections,C.card)
        auraBtn.TextSize=13
        speedBtn=ctx.button(actionsPanel,"SPEED x3: AUS",8,172,208,36,function()
            speedEnabled=not speedEnabled
            if speedEnabled then
                local _,h=character()
                applySpeed(h)
                if speedRecord then message("Speed x3 aktiv.")
                else speedEnabled=false; restoreSpeed(); message("Tempo nicht verfügbar.") end
            else restoreSpeed(); message("Normales Lauftempo.") end
            speedBtn.Text=speedEnabled and "SPEED x3: AN" or "SPEED x3: AUS"
            speedBtn.TextColor3=speedEnabled and C.green or C.white
        end,pageConnections,C.card)
        local autoBtn=ctx.button(actionsPanel,"AUTO POWER",228,172,208,36,function()
            if farmMode=="power" then stopFarm("Auto Power gestoppt.",true)
            else beginFarm("power") end
        end,pageConnections,C.card)
        local stopBtn=ctx.button(actionsPanel,"STOP",8,217,138,32,function() stopFarm() end,pageConnections,Color3.fromRGB(70,38,43),C.red)
        local routesBtn=ctx.button(main,"Wandroute",154,217,136,32,function() setRoute(true) end,pageConnections,C.card)
        local libraryBtn=ctx.button(main,"Bibliothek",298,217,138,32,function() renderHub() end,pageConnections,C.card)
        local routeTitle=label(routePage,"Wandroute",9,4,420,24,19,C.white,Enum.Font.GothamBold)
        local pointsLabel=label(routePage,"0 Wegpunkte",9,34,426,23,13,C.green,Enum.Font.GothamBold)
        routeStatus=label(routePage,"Markiere die gewünschten Wandpositionen.",9,65,426,25,12,C.muted)
        local function updatePoints()
            pointsLabel.Text=tostring(#route).." Wegpunkte"
        end
        local addPointBtn=ctx.button(routePage,"Wandpunkt hinzufügen",8,103,208,42,function()
            if farmMode then return end
            local _,_,r=character()
            if r and #route<32 then
                if #route==0 or (r.Position-route[#route]).Magnitude>=5 then
                    route[#route+1]=r.Position; updatePoints(); message("Wandpunkt gespeichert.")
                else message("Mindestens 5 Studs Abstand.") end
            end
        end,pageConnections,C.card)
        local routeBtn=ctx.button(routePage,"Route starten",228,103,208,42,function()
            if farmMode=="wins" then stopFarm("Route gestoppt.",true)
            else beginFarm("wins") end
        end,pageConnections,C.green,C.bg)
        local clearRouteBtn=ctx.button(routePage,"Route löschen",8,153,208,42,function()
            stopFarm(nil,true); table.clear(route); updatePoints(); message("Wandroute gelöscht.")
        end,pageConnections,C.card)
        local stopRouteBtn=ctx.button(routePage,"STOP",228,153,208,42,function() stopFarm() end,pageConnections,Color3.fromRGB(70,38,43),C.red)
        local overviewBtn=ctx.button(routePage,"Zur Übersicht",8,217,428,32,function() setRoute(false) end,pageConnections,C.card)
        layoutPage=function(wide,w,h)
            local sw=wide and 206 or w
            local sy=0
            local statsH=wide and 180 or 148
            local ax=wide and sw+10 or 0
            local ay=wide and 0 or statsH+8
            local aw=wide and w-ax or w
            local ah=wide and 180 or 190
            rect(statsPanel,0,sy,sw,statsH)
            rect(actionsPanel,ax,ay,aw,ah)
            if wide then
                rect(statTiles.power,10,27,sw-20,48)
                local half=(sw-26)/2
                rect(statTiles.wins,10,81,half,48); rect(statTiles.rebirth,16+half,81,half,48)
                rect(fields.power,9,18,sw-38,26)
                rect(fields.wins,9,18,half-18,26); rect(fields.rebirth,9,18,half-18,26)
                rect(rateLabel,12,134,sw-24,20); rect(bagLabel,12,154,sw-24,20)
            else
                local half=(sw-26)/2
                rect(statTiles.power,10,27,sw-20,48)
                rect(statTiles.wins,10,81,half,42); rect(statTiles.rebirth,16+half,81,half,42)
                rect(fields.power,9,18,sw-38,26)
                rect(fields.wins,9,16,half-18,24); rect(fields.rebirth,9,16,half-18,24)
                rect(rateLabel,10,125,(sw-20)/2,19); rect(bagLabel,sw/2,125,sw/2-10,19)
            end
            local buttons={clickBtn,rebirthBtn,auraBtn,speedBtn,autoBtn,stopBtn}
            local half=(aw-28)/2
            for i,b in ipairs(buttons) do
                local row=math.floor((i-1)/2); local col=(i-1)%2
                rect(b,10+col*(half+8),26+row*50,half,46)
            end
            local bottom=wide and 184 or ay+ah+5
            rect(state,4,bottom,w-8,20)
            local navY=wide and 204 or h-48
            rect(routesBtn,0,navY,(w-8)/2,wide and 20 or 46)
            rect(libraryBtn,(w+8)/2,navY,(w-8)/2,wide and 20 or 46)
            if wide then
                -- Keep navigation full-size in landscape by using the lower strip.
                rect(state,4,182,sw-8,36)
                state.TextWrapped=true
                rect(routesBtn,sw+10,184,(aw-8)/2,40)
                rect(libraryBtn,sw+10+(aw+8)/2,184,(aw-8)/2,40)
            else state.TextWrapped=true; rect(state,4,bottom,w-8,26) end
            rect(routeTitle,8,3,w-16,26)
            rect(pointsLabel,8,34,w-16,22)
            rect(routeStatus,8,60,w-16,30)
            local rw=(w-8)/2
            rect(addPointBtn,0,94,rw,48); rect(routeBtn,rw+8,94,rw,48)
            rect(clearRouteBtn,0,148,rw,48); rect(stopRouteBtn,rw+8,148,rw,48)
            if wide then
                rect(routeTitle,8,0,w-16,24); rect(pointsLabel,8,24,w-16,20)
                rect(routeStatus,8,44,w-16,22)
                rect(addPointBtn,0,70,rw,48); rect(routeBtn,rw+8,70,rw,48)
                rect(clearRouteBtn,0,124,rw,48); rect(stopRouteBtn,rw+8,124,rw,48)
            end
            rect(overviewBtn,0,h-46,w,46)
        end
        fit()
        local previousPower,previousTime
        local function refresh()
            local stats=localValues()
            for k,field in pairs(fields) do field.Text=format(stats[k]) end
            local now=os.clock()
            if previousPower~=nil and stats.power~=nil and previousTime and now>previousTime then
                if stats.power>=previousPower then rateLabel.Text="POWER/S  "..format((stats.power-previousPower)/(now-previousTime))
                else rateLabel.Text="POWER/S  —" end
            end
            previousPower=stats.power; previousTime=now
            local bag=player:GetAttribute("TrainingBag")
            bagLabel.Text="TRAINING  "..(type(bag)=="string" and bag~="" and bag or "—")
            autoBtn.Text=farmMode=="power" and "AUTO POWER: AN" or "AUTO POWER: AUS"
            autoBtn.TextColor3=farmMode=="power" and C.green or C.white
            routeBtn.Text=farmMode=="wins" and "Route stoppen" or "Route starten"
        end
        local ok=pcall(refresh)
        if not ok then state.Text="Spielwerte derzeit nicht lesbar." end
        local worker=task.spawn(function()
            while alive and not dead do
                task.wait(2)
                if not alive or dead or not state.Parent then break end
                local success=pcall(refresh)
                if not success then state.Text="Spielwerte derzeit nicht lesbar." end
            end
        end)
        local speedWorker=task.spawn(function()
            while alive and not dead do
                task.wait(0.1)
                if not alive or dead then break end
                if speedEnabled then
                    local _,h=character()
                    local rec=speedRecord
                    if not h then
                        if rec then restoreSpeed() end
                    elseif not rec or h~=rec.h then
                        applySpeed(h)
                    else
                        local current=h.WalkSpeed
                        if current<=0 then
                            if not rec.paused then
                                rec.paused=true
                                if not farmMode then message("Speed pausiert: Bewegung gesperrt.") end
                            end
                        elseif current==current and current<math.huge then
                            if rec.paused then
                                rec.paused=false
                                if not farmMode then message("Speed x3 wieder aktiv.") end
                            end
                            -- Fixed target from activation: no accumulating multiplication.
                            -- Only change the local Humanoid property, not server state.
                            if math.abs(current-rec.target)>=0.01 then
                                rec.normal=current
                                pcall(function() h.WalkSpeed=rec.target end)
                            end
                        end
                    end
                end
            end
        end)
        local RS=game:GetService("ReplicatedStorage")
        local clickNames={
            click=true,clickevent=true,clickremote=true,clickrequest=true,
            tap=true,tapevent=true,tapremote=true,
            powerclick=true,clickpower=true,trainclick=true,trainingclick=true,
            strengthclick=true,clickstrength=true,tapstrength=true,
            addpowerclick=true,clicktraining=true,taptraining=true
        }
        local function discoverClick()
            local candidates={}
            for _,o in ipairs(RS:GetDescendants()) do
                if o:IsA("RemoteEvent") then
                    local name=normalize(o.Name)
                    local full=o:GetFullName()
                    local lower=string.lower(full)
                    local excluded=blocked(full)
                    for _,word in ipairs({"reward","rebirth","hatch","pet","upgrade","quest","equip","trade","gift","teleport","spin","attack","damage","weapon","pvp","admin"}) do
                        if lower:find(word,1,true) then excluded=true; break end
                    end
                    if clickNames[name] and not excluded then candidates[#candidates+1]=o end
                    if name:find("click",1,true) or name:find("tap",1,true) or name:find("train",1,true) then
                        print("[Inxv] Click candidate (read only): "..full)
                    end
                end
            end
            if #candidates~=1 then return nil,#candidates end
            return candidates[1],1
        end
        local function stopClick(reason)
            setClick(false); message(reason); print("[Inxv] "..reason)
        end
        local clickWorker=task.spawn(function()
            local last=os.clock()
            local sent=0
            while alive and not dead do
                task.wait(clickEnabled and 1/60 or 0.15)
                if not alive or dead then break end
                if clickEnabled and not rebirthBusy and not modal() and character() then
                    if not clickRemote then
                        local epoch=clickEpoch
                        if farmMode then
                            stopClick("ServerClick: erst ohne Auto Power testen.")
                        else
                            local ok,event,count=pcall(discoverClick)
                            if not ok or not event then
                                stopClick("Click-Event nicht eindeutig ("..tostring(ok and count or "Fehler").."). Log prüfen.")
                            else
                                local before=localValues().power
                                task.wait(0.6)
                                if alive and clickEnabled and epoch==clickEpoch then
                                    local baseline=localValues().power
                                    if before==nil or baseline~=before then
                                        stopClick("Power nicht stabil lesbar. Test am Spawn.")
                                    elseif event.Parent and event:IsDescendantOf(RS) then
                                        local fired=pcall(function() event:FireServer() end)
                                        if fired then
                                            local deadline=os.clock()+1.5
                                            local verified=false
                                            repeat
                                                task.wait(0.1)
                                                local current=localValues().power
                                                verified=current~=nil and current>baseline
                                            until verified or os.clock()>=deadline or not alive or not clickEnabled or epoch~=clickEpoch
                                            if alive and clickEnabled and epoch==clickEpoch then
                                                if verified then
                                                    clickRemote=event; clickCount=1
                                                    message("ServerClick: Power-Anstieg erkannt.")
                                                    print("[Inxv] Test event: "..event:GetFullName())
                                                else stopClick("Click-Test ohne Power-Anstieg. Log prüfen.") end
                                            end
                                        else stopClick("Click-Event nicht aufrufbar.") end
                                    else stopClick("Click-Event nicht mehr verfügbar.") end
                                end
                            end
                        end
                    elseif clickRemote:IsDescendantOf(RS) then
                        for i=1,2 do
                            if not alive or dead or not clickEnabled or not clickRemote then break end
                            local fired=pcall(function() clickRemote:FireServer() end)
                            if fired then clickCount=clickCount+1; sent=sent+1
                            else stopClick("ServerClick: Aufruf fehlgeschlagen."); break end
                        end
                    else stopClick("ServerClick: Event entfernt.") end
                end
                if os.clock()-last>=1 then
                    if clickEnabled and clickRemote and not farmMode then
                        message(string.format("ServerClick: %.0f/s | %d gesendet",sent/(os.clock()-last),clickCount))
                    end
                    last=os.clock(); sent=0
                end
            end
        end)
        -- Use only the ordinary free rebirth UI, not the paid auto-rebirth remote.
        local function uiText(o)
            if not (o:IsA("TextLabel") or o:IsA("TextButton")) then return "" end
            return tostring(o.Text or ""):gsub("<[^>]*>",""):match("^%s*(.-)%s*$") or ""
        end
        local function rebirthText(t)
            local n=normalize(t)
            return n=="rebirth" or n=="wiedergeburt"
        end
        local function skipText(t)
            local n=normalize(t)
            return n=="skiprebirth" or n=="rebirthskip" or n=="wiedergeburtüberspringen" or n=="wiedergeburtuberspringen" or n=="wiedergeburtueberspringen"
        end
        local function closeText(t)
            local n=normalize(t)
            return n=="verlassen" or n=="close" or n=="exit" or n=="leave"
        end
        local function safeButton(o)
            if not o:IsA("GuiButton") or not visible(o) or o:IsDescendantOf(gui) or not o.Active then return false end
            local ok,interactable=pcall(function() return o.Interactable end)
            if ok and interactable==false then return false end
            local p=o
            while p and p~=pg do
                if blocked(p.Name) or normalize(p.Name):find("skip",1,true) then return false end
                p=p.Parent
            end
            for _,d in ipairs(o:GetDescendants()) do
                local t=uiText(d)
                if blocked(t) or skipText(t) then return false end
            end
            local t=uiText(o)
            return not blocked(t) and not skipText(t)
        end
        local function associatedButton(o,scope)
            local p=o
            while p and p~=scope do
                if safeButton(p) then return p end
                p=p.Parent
            end
            if scope and safeButton(scope) then return scope end
            return nil
        end
        local function uniqueButton(set)
            local result
            for o in pairs(set) do
                if result and result~=o then return nil end
                result=o
            end
            return result
        end
        local function descendantsWithSelf(o)
            local list=o:GetDescendants()
            table.insert(list,o)
            return list
        end
        local function menuInfo()
            local free,exit,ready,menuScope
            for _,marker in ipairs(pg:GetDescendants()) do
                if not marker:IsDescendantOf(gui) and visible(marker) and skipText(uiText(marker)) then
                    local scope=marker.Parent
                    for _=1,6 do
                        if not scope or scope==pg or scope:IsA("ScreenGui") then break end
                        local buttons,exits={},{}
                        local progress,full=false,false
                        for _,o in ipairs(descendantsWithSelf(scope)) do
                            if visible(o) and not o:IsDescendantOf(gui) then
                                local t=uiText(o)
                                local cur,goal=t:match("^%s*(%d+)%s*/%s*(%d+)%s*$")
                                if cur and tonumber(goal)>0 then
                                    progress=true
                                    if tonumber(cur)>=tonumber(goal) then full=true end
                                end
                                if rebirthText(t) then
                                    local btn=associatedButton(o,scope)
                                    if btn then buttons[btn]=true end
                                elseif closeText(t) then
                                    local btn=associatedButton(o,scope)
                                    if btn then exits[btn]=true end
                                end
                            end
                        end
                        local btn,close=uniqueButton(buttons),uniqueButton(exits)
                        if progress and btn and close and btn~=close then
                            if free and free~=btn then return nil,nil,false end
                            free,exit,ready,menuScope=btn,close,full,scope
                            break
                        end
                        scope=scope.Parent
                    end
                end
            end
            return free,exit,ready,menuScope
        end
        -- The free rebirth control can become inactive after success.
        -- Locate the exact exit control independently, only inside the known rebirth menu.
        local function findRebirthExit(scope)
            if not scope or not scope.Parent or scope:IsDescendantOf(gui) or not visible(scope) then return nil,false end
            local hasSkip=false
            local exits={}
            for _,o in ipairs(descendantsWithSelf(scope)) do
                if visible(o) and not o:IsDescendantOf(gui) then
                    local t=uiText(o)
                    if skipText(t) then hasSkip=true end
                    if closeText(t) then
                        local btn=associatedButton(o,scope)
                        if btn and not btn:IsDescendantOf(gui) then exits[btn]=true end
                    end
                end
            end
            return hasSkip and uniqueButton(exits) or nil,hasSkip
        end
        local function readyIcon()
            local candidates={}
            local cam=WS.CurrentCamera
            if not cam then return nil end
            local v=cam.ViewportSize
            for _,marker in ipairs(pg:GetDescendants()) do
                if not marker:IsDescendantOf(gui) and visible(marker) and uiText(marker):match("^100%s*%%$") then
                    local scope=marker
                    for _=1,4 do
                        if not scope or not scope:IsA("GuiObject") or scope:IsDescendantOf(gui) then break end
                        if scope.AbsoluteSize.X>v.X*.36 or scope.AbsoluteSize.Y>v.Y*.46 then break end
                        local found={}
                        local all={}
                        local title=false
                        for _,o in ipairs(descendantsWithSelf(scope)) do
                            if visible(o) then
                                if safeButton(o) then all[o]=true end
                                if rebirthText(uiText(o)) then
                                    title=true
                                    local btn=associatedButton(o,scope)
                                    if btn then found[btn]=true end
                                end
                            end
                        end
                        local btn=uniqueButton(found)
                        if not btn and title then btn=uniqueButton(all) end
                        if btn then candidates[btn]=true; break end
                        scope=scope.Parent
                    end
                end
            end
            return uniqueButton(candidates)
        end
        local function tapFreeButton(btn)
            if not btn or not safeButton(btn) then return false end
            local p=btn.AbsolutePosition+btn.AbsoluteSize/2
            if btn.AbsoluteSize.X<4 or btn.AbsoluteSize.Y<4 then return false end
            local ok,hits=pcall(function() return pg:GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not ok then return false end
            local reached=false
            for _,o in ipairs(hits) do
                if visible(o) then
                    if o==btn or o:IsDescendantOf(btn) then reached=true; break end
                    if o:IsA("GuiButton") or o:IsA("TextBox") or o:IsDescendantOf(shell) or (o.Active and not btn:IsDescendantOf(o)) then return false end
                end
            end
            if not reached then return false end
            local got,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            if not got or not vim then return false end
            -- AbsolutePosition uses CoreUISafeInsets coordinates. Convert to the
            -- full display rectangle, including the landscape device cutout.
            local areaOK,area=pcall(function() return GS:GetInsetArea(Enum.ScreenInsets.None) end)
            local insetOK,inset=pcall(function() return GS:GetGuiInset() end)
            if not insetOK or typeof(inset)~="Vector2" then return false end
            local origin=inset
            local camera=WS.CurrentCamera
            if not camera then return false end
            local bounds=camera.ViewportSize
            local conversion="GuiInset"
            if areaOK and typeof(area)=="Rect" and area.Width>0 and area.Height>0 then
                origin=-area.Min
                bounds=Vector2.new(area.Width,area.Height)
                conversion="FullScreen"
            elseif UIS.TouchEnabled then
                warn("[Inxv] Rebirth UI: FullScreen inset unavailable; no click.")
                return false
            end
            local screen=p+origin
            if screen.X<0 or screen.Y<0 or screen.X>=bounds.X or screen.Y>=bounds.Y then return false end
            local x,y=math.floor(screen.X+0.5),math.floor(screen.Y+0.5)
            print(string.format("[Inxv] Rebirth UI: %s | GUI %.0f,%.0f | GuiInset %.0f,%.0f | %s %.0f,%.0f | Touch %d,%d",btn.Name,p.X,p.Y,inset.X,inset.Y,conversion,origin.X,origin.Y,x,y))
            local sent=pcall(function()
                vim:SendMouseButtonEvent(x,y,0,true,game,0)
                vim:SendMouseButtonEvent(x,y,0,false,game,0)
            end)
            if not sent then pcall(function() vim:SendMouseButtonEvent(x,y,0,false,game,0) end) end
            return sent
        end
        local function rbStatus(t)
            if rebirthBtn and rebirthBtn.Parent then rebirthBtn.Text=t end
        end
        local function closeRebirthMenu(scope,active)
            -- Hide only the hub window temporarily. Never call unloadHub here.
            local wasVisible=shell.Visible
            shell.Visible=false
            local ok,closed=pcall(function()
                task.wait(0.1)
                for attempt=1,5 do
                    if not active() or modal() or UIS:GetFocusedTextBox() then return false end
                    local exit,menuVisible=findRebirthExit(scope)
                    if not menuVisible then return true end
                    if exit and exit:IsDescendantOf(scope) and not exit:IsDescendantOf(gui) then
                        tapFreeButton(exit)
                    end
                    task.wait(0.55)
                    local _,stillVisible=findRebirthExit(scope)
                    if not stillVisible then return true end
                end
                return false
            end)
            if shell.Parent and not dead then shell.Visible=wasVisible end
            if not ok then warn("[Inxv] Rebirth close: "..tostring(closed)) end
            return ok and closed==true
        end
        local rebirthWorker=task.spawn(function()
            local nextTry=0
            local epochSeen=-1
            while alive and not dead do
                task.wait(0.8)
                if not alive or dead then break end
                if epochSeen~=rebirthEpoch then epochSeen=rebirthEpoch; nextTry=0 end
                if rebirthEnabled and os.clock()>=nextTry and not modal() and not UIS:GetFocusedTextBox() and character() then
                    local epoch=rebirthEpoch
                    local function active() return alive and not dead and rebirthEnabled and epoch==rebirthEpoch end
                    local ok,err=pcall(function()
                        local free,close,ready=menuInfo()
                        if not free then
                            local icon=readyIcon()
                            if not icon then rbStatus("REBIRTH: WARTET"); return end
                            rebirthBusy=true
                            if not minimized then toggleMin(); task.wait(0.35) end
                            if not active() or modal() or not tapFreeButton(icon) then
                                rbStatus("REBIRTH: UI"); return
                            end
                            local deadline=os.clock()+2
                            repeat
                                task.wait(0.2)
                                if not active() or modal() then return end
                                free,close,ready=menuInfo()
                            until free or os.clock()>=deadline
                            if not free then rbStatus("REBIRTH: MENÜ"); return end
                        end
                        if not ready then
                            rbStatus("REBIRTH: WARTET")
                            return
                        end
                        rebirthBusy=true
                        if not minimized then toggleMin(); task.wait(0.35) end
                        if not active() or modal() then return end
                        local menuScope
                        free,close,ready,menuScope=menuInfo()
                        if not free or not ready or not menuScope then return end
                        local before=localValues().rebirth
                        if not tapFreeButton(free) then rbStatus("REBIRTH: UI"); return end
                        rbStatus("REBIRTH: PRÜFT")
                        local deadline=os.clock()+3
                        local success=false
                        repeat
                            task.wait(0.2)
                            if not active() then return end
                            local current=localValues().rebirth
                            local f,_,r=menuInfo()
                            if before~=nil and current~=nil then
                                success=current>before
                            else
                                success=f~=nil and not r
                            end
                        until success or os.clock()>=deadline
                        if success then
                            rebirthCount=rebirthCount+1
                            rbStatus("REBIRTH: "..rebirthCount)
                            print("[Inxv] Free rebirth: progress changed.")
                            if active() and not modal() then
                                local closed=closeRebirthMenu(menuScope,active)
                                if closed then
                                    print("[Inxv] Rebirth menu closed.")
                                elseif active() then
                                    setRebirth(false)
                                    rbStatus("REBIRTH: MENÜ")
                                    message("Rebirth bestätigt. Bitte Menü manuell schließen; Auto Rebirth aus.")
                                    warn("[Inxv] Rebirth confirmed but exit not verified.")
                                end
                            end
                        else
                            rbStatus("REBIRTH: PRÜFEN")
                            print("[Inxv] Free rebirth click not confirmed.")
                        end
                    end)
                    rebirthBusy=false
                    nextTry=os.clock()+3
                    if not ok then
                        warn("[Inxv] Rebirth UI: "..tostring(err))
                        if active() then rbStatus("REBIRTH: FEHLER") end
                    end
                end
            end
        end)
        -- Use ordinary combat input only; no unverified combat remotes or damage values.
        -- PvE targets only. Never select another player's character.
        local function activePveWave()
            local wave=false
            local count=nil
            for _,o in ipairs(pg:GetDescendants()) do
                if not o:IsDescendantOf(gui) and (o:IsA("TextLabel") or o:IsA("TextButton")) and visible(o) then
                    local t=string.lower(uiText(o))
                    if t:match("wave%s*%d+%s*/%s*%d+") or t:match("welle%s*%d+%s*/%s*%d+") then wave=true end
                    local n=t:match("(%d+)%s*enemies") or t:match("(%d+)%s*enemy") or t:match("(%d+)%s*gegner") or t:match("enemies%s*:%s*(%d+)") or t:match("gegner%s*:%s*(%d+)")
                    if n then count=tonumber(n) end
                end
            end
            return wave and (count==nil or count>0),count
        end
        local function pveEnemy(model,wave)
            if not model or not model:IsA("Model") or not model:IsDescendantOf(WS) or Players:GetPlayerFromCharacter(model) then return false end
            local h=model:FindFirstChildOfClass("Humanoid")
            local root=model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
            if not h or h.Health<=0 or not root or not root:IsA("BasePart") or model:FindFirstChildOfClass("ForceField") then return false end
            if model:GetAttribute("Friendly")==true or model:GetAttribute("IsFriendly")==true then return false end
            local name=string.lower(model.Name)
            -- Scout is confirmed as an enemy by the user, only in the observed fight hierarchy.
            local isScout=normalize(model.Name)=="scout"
            local node=model.Parent
            local enemyFolder=false
            local fightFolder=false
            while node and node~=WS do
                if node:IsA("Model") and Players:GetPlayerFromCharacter(node) then return false end
                local n=normalize(node.Name)
                if blocked(node.Name) or n=="friendly" or n=="allies" or n=="vendors" or n=="questnpcs" or n=="pets" then return false end
                if n=="enemies" or n=="mobs" or n=="bosses" or n=="monsters" or n=="pveenemies" or n=="enemytitans" or n=="hostiles" or n=="pve" or n=="pvearea" or n=="pvezone" then
                    enemyFolder=true
                end
                -- Actual observed hierarchy: Workspace.W2Client.Fight6.Titan_Smiling.
                -- Accept variable fight numbers, but only within the observed W2Client.
                if n:match("^fight%d+$") and node.Parent and node.Parent.Name=="W2Client" and node.Parent.Parent==WS then
                    fightFolder=true
                end
                node=node.Parent
            end
            if fightFolder and (isScout or name:match("^titan_")) then return true,h,root end
            if isScout then return false end
            if enemyFolder or model:GetAttribute("Hostile")==true or model:GetAttribute("IsEnemy")==true or model:GetAttribute("IsMob")==true then return true,h,root end
            return false
        end
        local function auraTargets(c,r,wave)
            local targets={}
            local seen={}
            local scanned,nearby=0,{}
            for _,o in ipairs(WS:GetDescendants()) do
                if o:IsA("Humanoid") and o.Health>0 then
                    scanned=scanned+1
                    local model=o.Parent
                    if model~=c and not seen[model] then
                        seen[model]=true
                        local enemy,h,root=pveEnemy(model,wave)
                        if model and model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
                            local part=model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
                            if part and part:IsA("BasePart") then
                                local delta=part.Position-r.Position
                                local distance=Vector2.new(delta.X,delta.Z).Magnitude
                                if distance<=250 then
                                    nearby[#nearby+1]={name=model:GetFullName(),distance=distance,accepted=enemy==true}
                                end
                            end
                        end
                        if enemy then
                            local delta=root.Position-r.Position
                            local d=Vector2.new(delta.X,delta.Z).Magnitude
                            if d<=250 then targets[#targets+1]={model=model,humanoid=h,root=root,distance=d} end
                        end
                    end
                end
            end
            table.sort(targets,function(a,b) return a.distance<b.distance end)
            table.sort(nearby,function(a,b) return a.distance<b.distance end)
            return targets,scanned,nearby
        end
        local function enemyStandPoint(c,r,entry)
            local er=entry.root
            local v=Vector3.new(r.Position.X-er.Position.X,0,r.Position.Z-er.Position.Z)
            if v.Magnitude<0.1 then v=Vector3.new(0,0,1) end
            local gap=math.clamp((math.max(r.Size.X,r.Size.Z)+math.max(er.Size.X,er.Size.Z))*0.5+2,6,40)
            local p=er.Position+v.Unit*gap
            local ray=RaycastParams.new()
            ray.FilterType=Enum.RaycastFilterType.Exclude
            ray.FilterDescendantsInstances={c,entry.model}
            ray.RespectCanCollide=true
            local floor=WS:Raycast(p+Vector3.new(0,60,0),Vector3.new(0,-150,0),ray)
            local myFloor=WS:Raycast(r.Position,Vector3.new(0,-150,0),ray)
            if not floor or floor.Material==Enum.Material.Water or not myFloor then return nil end
            local height=math.clamp(r.Position.Y-myFloor.Position.Y,r.Size.Y*0.5,100)
            return Vector3.new(p.X,floor.Position.Y+height,p.Z),gap
        end
        local function auraTap(p)
            if not p then return false,"Keine Zielposition" end
            local ok,hits=pcall(function() return pg:GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not ok then return false,"GUI-Abfrage fehlgeschlagen" end
            for _,o in ipairs(hits) do
                if visible(o) and (o:IsDescendantOf(gui) or o:IsA("GuiButton") or o:IsA("TextBox") or o.Active) then return false,"Spieloberfläche verdeckt Ziel" end
            end
            local got,area=pcall(function() return GS:GetInsetArea(Enum.ScreenInsets.None) end)
            if not got or typeof(area)~="Rect" or area.Width<=0 or area.Height<=0 then return false,"Bildschirmkoordinaten nicht verfügbar" end
            local pos=p-area.Min
            -- Avoid system bars and screen edges.
            if pos.X<area.Width*0.12 or pos.X>area.Width*0.88 or pos.Y<area.Height*0.18 or pos.Y>area.Height*0.85 then return false,"Ziel außerhalb sicherer Klickfläche" end
            local coreOK,coreHits=pcall(function() return game:GetService("CoreGui"):GetGuiObjectsAtPosition(p.X,p.Y) end)
            if coreOK then
                for _,o in ipairs(coreHits) do
                    if o:IsA("GuiButton") and o.Visible then return false,"Roblox-Schaltfläche verdeckt Ziel" end
                end
            else return false,"CoreGui-Prüfung nicht verfügbar" end
            local vimOK,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            if not vimOK or not vim then return false,"Virtuelle Eingabe nicht verfügbar" end
            local x,y=math.floor(pos.X+0.5),math.floor(pos.Y+0.5)
            local sent=pcall(function()
                vim:SendMouseButtonEvent(x,y,0,true,game,0)
                vim:SendMouseButtonEvent(x,y,0,false,game,0)
            end)
            if not sent then pcall(function() vim:SendMouseButtonEvent(x,y,0,false,game,0) end) end
            return sent,sent and "Klick gesendet" or "Klick fehlgeschlagen"
        end
        local auraWorker=task.spawn(function()
            local target,lastHealth,lastDamage=nil,nil,0
            local lastScan,nextNotice,lastMove=0,0,0
            local movedTo=nil
            local function notice(t)
                if os.clock()>=nextNotice then
                    message("PvE: "..t)
                    print("[Inxv] PvE: "..t)
                    nextNotice=os.clock()+3
                end
            end
            while alive and not dead do
                task.wait(0.25)
                if not alive or dead then break end
                if not auraEnabled then
                    target=nil; movedTo=nil; lastHealth=nil; lastScan=0; lastMove=0
                elseif rebirthBusy or modal() or UIS:GetFocusedTextBox() or farmMode then
                    notice("Pausiert: "..(rebirthBusy and "Rebirth" or farmMode and "Auto Power/Wandroute" or "Menü/Chat"))
                else
                    local ok,err=pcall(function()
                        local c,h,r=character()
                        if not c then notice("Titan-Charakter oder HumanoidRootPart nicht lesbar."); return end
                        if c:FindFirstChildOfClass("ForceField") then notice("Pausiert: Spawn-Schutz."); return end
                        local bag=player:GetAttribute("TrainingBag")
                        if bag~=nil and bag~=false and bag~="" then notice("Pausiert: Sandsack-Training."); return end
                        local wave,enemyCount=activePveWave()
                        if target then
                            local enemy,eh,er=pveEnemy(target.model,wave)
                            if not enemy then
                                if target.humanoid.Health<=0 then print("[Inxv] PvE: Gegner besiegt.") end
                                target=nil; movedTo=nil; lastHealth=nil; lastScan=0
                            else target.humanoid=eh; target.root=er end
                        end
                        if not target then
                            if os.clock()-lastScan<2 then return end
                            lastScan=os.clock()
                            local targets,scanned,nearby=auraTargets(c,r,wave)
                            if not auraEnabled or not alive or character()~=c then return end
                            target=targets[1]
                            if not target then
                                if os.clock()>=nextNotice then
                                    print("[Inxv] PvE Diagnose: Wave "..tostring(wave).." | Feinde "..tostring(enemyCount).." | Humanoids "..scanned.." | NPC-Kandidaten in 250 Studs "..#nearby.." | bestätigt "..#targets)
                                    for i=1,math.min(#nearby,5) do
                                        local q=nearby[i]
                                        print(string.format("[Inxv] PvE Kandidat: %s | %.1f Studs | %s",q.name,q.distance,q.accepted and "bestätigt" or "nicht bestätigt"))
                                    end
                                end
                                notice("Keine bestätigten PvE-NPCs in 250 Studs."); return
                            end
                            lastHealth=target.humanoid.Health
                            lastDamage=os.clock()
                            movedTo=nil
                            print("[Inxv] PvE Ziel: "..target.model:GetFullName())
                        end
                        local er=target.root
                        local destination,gap=enemyStandPoint(c,r,target)
                        if not destination then notice("Kein sicherer Boden am Ziel."); return end
                        local lateral=Vector2.new(r.Position.X-er.Position.X,r.Position.Z-er.Position.Z).Magnitude
                        if lateral>gap+8 then
                            if os.clock()-lastMove<1.5 then return end
                            if movedTo and (er.Position-movedTo).Magnitude<12 then
                                setAura(false)
                                message("PvE: Teleport nicht bestätigt. Aura aus.")
                                warn("[Inxv] PvE: Teleport nicht bestätigt; kein Laufweg.")
                                return
                            end
                            lastMove=os.clock()
                            local face=Vector3.new(er.Position.X,destination.Y,er.Position.Z)
                            local desired=CFrame.lookAt(destination,face)
                            c:PivotTo(desired*r.CFrame:Inverse()*c:GetPivot())
                            movedTo=er.Position
                            lastDamage=os.clock()
                            notice("Teleport zum Gegner: "..target.model.Name)
                            return
                        end
                        local hp=target.humanoid.Health
                        if lastHealth and hp<lastHealth then lastDamage=os.clock() end
                        lastHealth=hp
                        if os.clock()-lastDamage>12 then
                            setAura(false)
                            message("PvE: Kein bestätigter Schaden. Aura aus.")
                            warn("[Inxv] PvE: Kein HP-Verlust bei "..target.model.Name)
                            return
                        end
                        local tool=c:FindFirstChildOfClass("Tool")
                        local attacked,reason=false,"Hub minimieren"
                        if tool and tool.Enabled and not blocked(tool.Name) then
                            local n=normalize(tool.Name)
                            if n:find("sword",1,true) or n:find("punch",1,true) or n:find("combat",1,true) or n:find("weapon",1,true) then
                                attacked=pcall(function() tool:Activate() end)
                                reason=attacked and "Werkzeug aktiviert" or "Werkzeug fehlgeschlagen"
                            end
                        end
                        if not attacked and minimized then
                            local cam=WS.CurrentCamera
                            if cam then
                                local aim=target.model:FindFirstChild("Head") or er
                                local p,onScreen=cam:WorldToScreenPoint(aim.Position)
                                if onScreen and p.Z>0 then
                                    local ray=RaycastParams.new()
                                    ray.FilterType=Enum.RaycastFilterType.Exclude
                                    ray.FilterDescendantsInstances={c}
                                    local hit=WS:Raycast(cam.CFrame.Position,aim.Position-cam.CFrame.Position,ray)
                                    if not hit or hit.Instance:IsDescendantOf(target.model) then
                                        attacked,reason=auraTap(Vector2.new(p.X,p.Y))
                                    else reason="Ziel verdeckt" end
                                else reason="Gegner nicht im Sichtfeld" end
                            end
                        end
                        notice(target.model.Name.." | HP "..format(hp).." | "..reason)
                    end)
                    if not ok then
                        setAura(false)
                        warn("[Inxv] PvE-Aura: "..tostring(err))
                        message("PvE-Aura gestoppt. Console prüfen.")
                    end
                end
            end
        end)
        return function()
            alive=false; stopFarm()
            pcall(task.cancel,worker); pcall(task.cancel,speedWorker); pcall(task.cancel,clickWorker); pcall(task.cancel,rebirthWorker); pcall(task.cancel,auraWorker)
        end
    end
}
table.insert(modules,titan)
local water={
    id="drain-water",title="+1 Drain Water for Treasure",description="Wasser / Schätze / Upgrades",icon="W",
    places={[129172691103247]=true},universe=10772048283,
    build=function(ctx)
        local body=ctx.body
        local alive=true
        local waterColor=Color3.fromRGB(100,210,255)
        local aliases={
            water={water=true,waterpower=true,drainpower=true,wasser=true},
            money={money=true,cash=true,coins=true,geld=true},
            treasures={treasures=true,treasurecount=true,["schätze"]=true},
            capacity={capacity=true,backpackcapacity=true,maxcapacity=true,["rucksackkapazität"]=true}
        }
        local function normalizeStat(k)
            return string.lower(tostring(k)):gsub("[%s_%-%p]","")
        end
        local function fmt(v)
            if type(v)~="number" or v~=v or math.abs(v)==math.huge then return "—" end
            for _,p in ipairs({{1e15,"Qa"},{1e12,"T"},{1e9,"B"},{1e6,"M"},{1e3,"K"}}) do
                if math.abs(v)>=p[1] then return string.format("%.2f%s",v/p[1],p[2]) end
            end
            return tostring(v)
        end
        local tiles={}
        local tileFrames={}
        local statsPanel=section(body)
        local waterTitle=label(statsPanel,"LIVE / WATER",12,4,180,22,11,C.cyan,Enum.Font.GothamBold)
        for i,k in ipairs({"water","money","treasures","capacity"}) do
            local x=8+((i-1)%2)*220
            local y=4+math.floor((i-1)/2)*56
            local tile=make("Frame",statsPanel,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(208,50),BackgroundColor3=C.panel,BorderSizePixel=0})
            corner(tile,11); tileFrames[k]=tile
            local names={water="WASSER",money="GELD",treasures="SCHÄTZE",capacity="KAPAZITÄT"}
            label(tile,names[k],10,2,188,17,10,C.muted,Enum.Font.GothamBold)
            tiles[k]=label(tile,"—",10,19,188,28,21,k=="water" and waterColor or C.white,Enum.Font.GothamBold)
        end
        local rate=label(statsPanel,"WASSER/S  —",9,119,426,21,12,waterColor,Enum.Font.GothamBold)
        local panel=section(body)
        local pickTitle=label(panel,"AUTOMATIK / WATER",12,8,408,22,13,C.cyan,Enum.Font.GothamBold)
        local pickHint=label(panel,"Sammelt auftauchende Gegenstände.",12,34,408,22,12,C.white,Enum.Font.GothamMedium)
        local status=label(panel,"Live-Monitor | Nicht lesbare Werte: —",10,39,408,16,10,C.muted)
        local pickupEnabled=false
        local pickupEpoch=0
        local pickupCount=0
        local pickupBtn
        local pickupStatus=label(panel,"Pickup Aura aus",10,39,408,16,10,C.muted)
        status.Visible=false
        pickupBtn=ctx.button(panel,"PICKUP AURA: AUS",8,215,208,34,function()
            pickupEnabled=not pickupEnabled
            pickupEpoch=pickupEpoch+1
            pickupBtn.Text=pickupEnabled and "PICKUP AURA: AN" or "PICKUP AURA: AUS"
            pickupBtn.TextColor3=pickupEnabled and waterColor or C.white
            pickupStatus.Text=pickupEnabled and "Suche Sammelobjekte ..." or "Pickup Aura aus"
        end,pageConnections,C.card)
        local clickEnabled=false
        local clickEpoch=0
        local clickRemote=nil
        local clickCount=0
        local clickBtn
        local clickStatus=label(panel,"ServerClick aus",12,0,180,22,10,C.muted)
        local function setWaterClick(v,msg)
            clickEnabled=v
            clickEpoch=clickEpoch+1
            clickRemote=nil
            clickCount=0
            clickBtn.Text=v and "SERVERCLICK: AN" or "SERVERCLICK: AUS"
            clickBtn.TextColor3=v and C.green or C.white
            clickStatus.Text=msg or (v and "Prüfe Click-Event ..." or "ServerClick aus")
            print("[Inxv] Water ServerClick: "..clickStatus.Text)
        end
        clickBtn=ctx.button(panel,"SERVERCLICK: AUS",8,0,208,46,function()
            setWaterClick(not clickEnabled)
        end,pageConnections,C.card)
        local libraryBtn=ctx.button(body,"Bibliothek",228,215,208,34,function() renderHub() end,pageConnections,C.card)
        local diagEnabled=false
        local diagBtn
        local PPS=game:GetService("ProximityPromptService")
        local function logPrompt(kind,p)
            if not alive or dead or not diagEnabled or not p then return end
            print("[INXV "..kind.."] "..p:GetFullName())
            print(string.format("[INXV] Action: %s | Object: %s | Range: %s | Hold: %s",
                tostring(p.ActionText),tostring(p.ObjectText),tostring(p.MaxActivationDistance),tostring(p.HoldDuration)))
        end
        bind(PPS.PromptShown,function(p)
            logPrompt("SHOWN",p)
        end,pageConnections)
        bind(PPS.PromptTriggered,function(p,who)
            if who==nil or who==player then logPrompt("COLLECT",p) end
        end,pageConnections)
        diagBtn=ctx.button(body,"DIAGNOSE: AUS",8,215,208,34,function()
            diagEnabled=not diagEnabled
            diagBtn.Text=diagEnabled and "DIAGNOSE: AN" or "DIAGNOSE: AUS"
            diagBtn.TextColor3=diagEnabled and C.cyan or C.white
            if diagEnabled then
                print("[INXV] Treasure Diagnose bereit | Bitte Pickup Aura ausschalten und einen Schatz manuell einsammeln.")
            else
                print("[INXV] Treasure Diagnose beendet")
            end
        end,pageConnections,C.card)
        -- Third-party scripts are never fetched or executed automatically.
        local externalScripts={
            {name="XLunaHub",url="https://xlunahub.vercel.app/scripts/loader.lua"},
            {name="Alexandria Hub",url="https://flowauth.net/v1/ui/2e31bcde4daddac08f93224fc3e13f97.lua"},
            {name="MilkyWayz2",url="https://vault.pandauth.com/vss/d1622e53c5311bc4"}
        }
        local externalOpen=false
        local externalBusy=false
        local selectedExternal=nil
        local externalShade=make("Frame",safe,{
            Name="ExternalScriptsOverlay",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(0,0,0),
            BackgroundTransparency=0.42,BorderSizePixel=0,Active=true,Visible=false,ZIndex=30
        })
        local externalWindow=make("Frame",externalShade,{
            Name="ExternalScripts",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
            Size=UDim2.fromOffset(344,310),BackgroundColor3=C.bg,BorderSizePixel=0,Active=true,ZIndex=31
        })
        corner(externalWindow,20); stroke(externalWindow,C.border)
        local externalScale=make("UIScale",externalWindow,{Scale=1})
        local extTitle=label(externalWindow,"Externe Scripts",14,8,264,27,19,C.white,Enum.Font.GothamBold)
        local extWarning=label(externalWindow,"Fremdcode ungeprüft. Kann eigene Key-Systeme enthalten.",14,40,316,37,11,C.muted)
        extWarning.TextWrapped=true
        local extStatus=label(externalWindow,"Wähle einen Hub aus.",14,228,316,29,11,C.cyan)
        extStatus.TextWrapped=true
        local extRows={}
        local extStart
        local function setExternalOpen(v)
            externalOpen=v
            externalShade.Visible=v
            if v then
                local view=viewport()
                externalScale.Scale=math.clamp(math.min(1.08,(view.X-18)/344,(view.Y-18)/310),0.1,1.08)
            end
        end
        local function updateExternalSelection()
            for i,btn in ipairs(extRows) do
                local selected=selectedExternal==i
                btn.Text=(selected and "✓   " or "")..externalScripts[i].name
                btn.TextColor3=selected and C.cyan or C.white
            end
            extStart.Text=externalBusy and "Wird geladen ..." or "Ausgewählten Hub starten"
            extStatus.Text=selectedExternal and ("Gewählt: "..externalScripts[selectedExternal].name.." | Start auf eigene Verantwortung") or "Wähle einen Hub aus."
        end
        local extClose=ctx.button(externalWindow,"×",288,8,42,38,function()
            if not externalBusy then setExternalOpen(false) end
        end,pageConnections,C.card,C.red)
        extClose.TextSize=20
        for i,entry in ipairs(externalScripts) do
            local index=i
            extRows[i]=ctx.button(externalWindow,entry.name,14,82+(i-1)*48,316,42,function()
                if externalBusy then return end
                selectedExternal=index
                updateExternalSelection()
            end,pageConnections,C.card)
        end
        extStart=ctx.button(externalWindow,"Ausgewählten Hub starten",14,260,316,42,function()
            if externalBusy or not selectedExternal or not alive or dead then return end
            local entry=externalScripts[selectedExternal]
            externalBusy=true
            updateExternalSelection()
            -- Pause this module before handing control to independently running third-party code.
            if pickupEnabled then
                pickupEnabled=false; pickupEpoch=pickupEpoch+1
                pickupBtn.Text="PICKUP AURA: AUS"; pickupBtn.TextColor3=C.white
                pickupStatus.Text="Für externen Hub pausiert"
            end
            if clickEnabled then setWaterClick(false,"Für externen Hub pausiert") end
            task.spawn(function()
                local ok,fn=pcall(function()
                    local source=game:HttpGet(entry.url,true)
                    assert(type(source)=="string" and #source>0,"Leere Antwort")
                    local loaded,err=loadstring(source)
                    assert(loaded,err)
                    return loaded
                end)
                if not alive or dead then return end
                externalBusy=false
                if not ok then
                    updateExternalSelection()
                    extStatus.Text="Laden fehlgeschlagen. Log prüfen."
                    warn("[Inxv] External "..entry.name..": "..tostring(fn))
                    return
                end
                setExternalOpen(false)
                if not minimized then toggleMin() end
                print("[Inxv] User launched unverified external script: "..entry.name)
                local ran,err=pcall(fn)
                if not ran then warn("[Inxv] External "..entry.name..": "..tostring(err)) end
            end)
        end,pageConnections,C.purple,C.bg)
        extStart.TextSize=13
        -- All controls in the separate overlay must render above the main shell.
        for _,o in ipairs(externalWindow:GetDescendants()) do
            if o:IsA("GuiObject") then o.ZIndex=32 end
        end
        local scriptsBtn=ctx.button(body,"Scripts",8,215,100,46,function()
            if externalBusy then return end
            selectedExternal=nil
            updateExternalSelection()
            setExternalOpen(true)
        end,pageConnections,C.purple,C.bg)
        layoutPage=function(wide,bw,bh)
            local sw=wide and math.floor(bw*0.50) or bw
            local pw=wide and bw-sw-10 or bw
            local sh=wide and bh or 190
            rect(statsPanel,0,0,sw,sh)
            local half=(sw-28)/2
            for i,k in ipairs({"water","money","treasures","capacity"}) do
                local x=10+((i-1)%2)*(half+8)
                local y=28+math.floor((i-1)/2)*62
                rect(tileFrames[k],x,y,half,56)
                rect(tiles[k],10,19,half-20,30)
            end
            rect(rate,12,160,sw-24,25)
            local px=wide and sw+10 or 0
            local py=wide and 0 or 200
            rect(panel,px,py,pw,wide and 170 or 176)
            rect(pickTitle,12,5,pw-24,20)
            pickHint.Visible=false
            rect(pickupBtn,12,28,pw-24,46)
            rect(pickupStatus,12,75,pw-24,20); pickupStatus.TextWrapped=false
            rect(clickBtn,12,99,pw-24,46)
            rect(clickStatus,12,146,pw-24,21)
            local navW=(pw-12)/3
            rect(diagBtn,px,bh-46,navW,46)
            rect(libraryBtn,px+navW+6,bh-46,navW,46)
            rect(scriptsBtn,px+2*(navW+6),bh-46,navW,46)
            diagBtn.TextSize=10; libraryBtn.TextSize=11; scriptsBtn.TextSize=12
            local view=viewport()
            externalScale.Scale=math.clamp(math.min(1.08,(view.X-18)/344,(view.Y-18)/310),0.1,1.08)
        end
        fit()
        local previous,previousTime
        local function refresh()
            local values={}
            local function put(name,value)
                if type(value)~="number" or value~=value or math.abs(value)==math.huge then return end
                local n=normalizeStat(name)
                for key,set in pairs(aliases) do if values[key]==nil and set[n] then values[key]=value end end
            end
            local ls=player:FindFirstChild("leaderstats")
            if ls then
                for _,o in ipairs(ls:GetChildren()) do
                    if o:IsA("IntValue") or o:IsA("NumberValue") then put(o.Name,o.Value) end
                end
            end
            for k,v in pairs(player:GetAttributes()) do put(k,v) end
            local count=0
            for k,field in pairs(tiles) do
                field.Text=fmt(values[k])
                if values[k]~=nil then count=count+1 end
            end
            local now=os.clock()
            if previous~=nil and values.water~=nil and previousTime and now>previousTime and values.water>=previous then
                rate.Text="WASSER/S  "..fmt((values.water-previous)/(now-previousTime))
            else rate.Text="WASSER/S  —" end
            previous=values.water; previousTime=now
            status.Text="Live-Monitor | "..count.."/4 Werte erkannt"
        end
        local ok=pcall(refresh)
        if not ok then status.Text="Spielwerte derzeit nicht lesbar." end
        local worker=task.spawn(function()
            while alive and not dead do
                task.wait(1)
                if not alive or dead or not status.Parent then break end
                if not pcall(refresh) then status.Text="Spielwerte derzeit nicht lesbar." end
            end
        end)
        -- Use only ordinary, nearby pickup interactions, never purchase or unverified remotes.
        local pickupWords={pickup=true,collect=true,collecttreasure=true,pickuptreasure=true,collectitem=true,pickupitem=true,einsammeln=true,aufheben=true,schatzeinsammeln=true,schatzaufheben=true}
        local function forbiddenName(n)
            n=string.lower(tostring(n or ""))
            for _,word in ipairs({"shop","buy","purchase","robux","premium","gamepass","sell","upgrade","kaufen","verkaufen","trade","price","preis"}) do
                if n:find(word,1,true) then return true end
            end
            return n:find("",1,true)~=nil
        end
        local RS=game:GetService("ReplicatedStorage")
        local clickNames={
            click=true,clickevent=true,clickremote=true,clickrequest=true,tap=true,tapevent=true,tapremote=true,
            waterclick=true,clickwater=true,drainclick=true,clickdrain=true,suckclick=true,clicksuck=true,
            suctionclick=true,clicksuction=true,waterclickevent=true,drainclickevent=true,
            clickwaterpower=true,waterpowerclick=true
        }
        local function readWater()
            local ls=player:FindFirstChild("leaderstats")
            if ls then
                for _,o in ipairs(ls:GetChildren()) do
                    if (o:IsA("IntValue") or o:IsA("NumberValue")) and aliases.water[normalizeStat(o.Name)] then return o.Value end
                end
            end
            for k,v in pairs(player:GetAttributes()) do
                if type(v)=="number" and aliases.water[normalizeStat(k)] then return v end
            end
            return nil
        end
        local function discoverWaterClick()
            local candidates={}
            for _,o in ipairs(RS:GetDescendants()) do
                if o:IsA("RemoteEvent") then
                    local name=normalizeStat(o.Name)
                    local full=o:GetFullName()
                    local lower=string.lower(full)
                    local excluded=forbiddenName(full)
                    for _,word in ipairs({"reward","rebirth","hatch","pet","quest","equip","gift","teleport","spin","attack","damage","admin","treasure","pickup","collect","claim","loot","drop"}) do
                        if lower:find(word,1,true) then excluded=true; break end
                    end
                    if clickNames[name] and not excluded then candidates[#candidates+1]=o end
                    if name:find("click",1,true) or name:find("tap",1,true) or name:find("drain",1,true) or name:find("suck",1,true) then
                        print("[Inxv] Water event candidate (read only): "..full)
                    end
                end
            end
            if #candidates==1 then return candidates[1],1 end
            return nil,#candidates
        end
        local clickWorker=task.spawn(function()
            local lastValue,lastGain,lastReport=nil,0,0
            local reportCount=0
            local clickHz=60
            local clicksPerTick=2
            local function valid(epoch)
                return alive and not dead and clickEnabled and clickEpoch==epoch
            end
            while alive and not dead do
                task.wait(clickEnabled and 1/clickHz or 0.15)
                if not alive or dead then break end
                if clickEnabled and not GS.MenuIsOpen and not UIS:GetFocusedTextBox() and player.Character then
                    local epoch=clickEpoch
                    local ok,err=pcall(function()
                        if not clickRemote then
                            local event,count=discoverWaterClick()
                            if not event then setWaterClick(false,"Event nicht eindeutig ("..count.."). Log prüfen."); return end
                            local before=readWater()
                            task.wait(0.6)
                            if not valid(epoch) then return end
                            local baseline=readWater()
                            if before==nil or baseline~=before then
                                setWaterClick(false,"Wasserwert fehlt/ändert sich. Ohne manuelles Klicken testen."); return
                            end
                            if not event:IsDescendantOf(RS) then setWaterClick(false,"Event nicht verfügbar."); return end
                            event:FireServer()
                            local deadline=os.clock()+2
                            local current
                            repeat
                                task.wait(0.1)
                                if not valid(epoch) then return end
                                current=readWater()
                            until (current~=nil and current>baseline) or os.clock()>=deadline
                            if current and current>baseline then
                                clickRemote=event
                                clickCount=1
                                lastValue=current; lastGain=os.clock(); lastReport=os.clock(); reportCount=clickCount
                                clickStatus.Text="Wasser-Anstieg erkannt"
                                print("[Inxv] Water ServerClick test: "..event:GetFullName())
                            else
                                setWaterClick(false,"Kein Wasser-Anstieg. Log prüfen.")
                            end
                            return
                        end
                        if not clickRemote:IsDescendantOf(RS) then setWaterClick(false,"Event entfernt."); return end
                        local current=readWater()
                        if current==nil then setWaterClick(false,"Wasserwert nicht lesbar."); return end
                        if lastValue and current>lastValue then lastGain=os.clock() end
                        lastValue=current
                        if os.clock()-lastGain>5 then setWaterClick(false,"Kein Wasser-Anstieg mehr."); return end
                        for _=1,clicksPerTick do
                            if not valid(epoch) or not clickRemote or not clickRemote:IsDescendantOf(RS) then break end
                            clickRemote:FireServer()
                            clickCount=clickCount+1
                        end
                        if os.clock()-lastReport>=1 then
                            local now=os.clock()
                            local actual=(clickCount-reportCount)/(now-lastReport)
                            clickStatus.Text=string.format("%.0f/s | %d gesendet",actual,clickCount)
                            if math.floor(now/5)~=math.floor(lastReport/5) then
                                print(string.format("[Inxv] Water ServerClick: %.0f/s gesendet | Wasser %s",actual,fmt(current)))
                            end
                            reportCount=clickCount; lastReport=now
                        end
                    end)
                    if not ok and valid(epoch) then
                        warn("[Inxv] Water ServerClick: "..tostring(err))
                        setWaterClick(false,"Event-Aufruf fehlgeschlagen.")
                    end
                else
                    lastGain=os.clock()
                end
            end
        end)
        local function pickupName(n)
            n=normalizeStat(n)
            return pickupWords[n]==true
        end
        local lootWords={treasure=true,treasures=true,pickup=true,pickups=true,collectible=true,collectibles=true,loot=true,drop=true,drops=true,schatz=true,chest=true,chests=true}
        local function namedLoot(n)
            -- Split camel-case and separators; "WoodSled_Rope" is not a "drop".
            n=tostring(n or ""):gsub("(%l)(%u)","%1 %2"):lower()
            for word in n:gmatch("%a+") do
                if lootWords[word] then return true end
            end
            return false
        end
        local function safePath(o)
            local p=o
            while p and p~=WS and p~=pg do
                local n=normalizeStat(p.Name)
                if forbiddenName(p.Name) or n=="decor" or n=="decoration" or n=="decorations" or n=="gate" or n=="gates" then return false end
                p=p.Parent
            end
            return true
        end
        local function treasureContext(o)
            if not safePath(o) then return false end
            local p=o
            while p and p~=WS and p~=pg do
                if namedLoot(p.Name) then return true end
                p=p.Parent
            end
            return false
        end
        local function positionOf(o)
            local p=o.Parent
            if p and p:IsA("Attachment") then return p.WorldPosition,p.Parent end
            if p and p:IsA("BasePart") then return p.Position,p end
            if p and p:IsA("Model") then return p:GetPivot().Position,p end
            return nil
        end
        local function visibleUI(o)
            local p=o
            while p and p~=pg do
                if p:IsA("GuiObject") and not p.Visible then return false end
                if p:IsA("ScreenGui") and not p.Enabled then return false end
                if forbiddenName(p.Name) then return false end
                p=p.Parent
            end
            return p==pg
        end
        local function safeTap(p,expected)
            local ok,hits=pcall(function() return pg:GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not ok then return false end
            local reached=expected==nil
            for _,o in ipairs(hits) do
                if visibleUI(o) then
                    if expected and (o==expected or o:IsDescendantOf(expected)) then reached=true; break end
                    if o:IsA("GuiButton") or o:IsA("TextBox") or o:IsDescendantOf(gui) or (o.Active and (not expected or not expected:IsDescendantOf(o))) then return false end
                end
            end
            if not reached then return false end
            local areaOK,area=pcall(function() return GS:GetInsetArea(Enum.ScreenInsets.None) end)
            if not areaOK or typeof(area)~="Rect" then return false end
            local screen=p-area.Min
            if screen.X<area.Width*0.12 or screen.X>area.Width*0.88 or screen.Y<area.Height*0.18 or screen.Y>area.Height*0.85 then return false end
            local coreOK,coreHits=pcall(function() return game:GetService("CoreGui"):GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not coreOK then return false end
            for _,o in ipairs(coreHits) do
                if o:IsA("GuiButton") and o.Visible then return false end
            end
            local got,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            if not got or not vim then return false end
            local x,y=math.floor(screen.X+0.5),math.floor(screen.Y+0.5)
            local sent=pcall(function()
                vim:SendMouseButtonEvent(x,y,0,true,game,0)
                vim:SendMouseButtonEvent(x,y,0,false,game,0)
            end)
            if not sent then pcall(function() vim:SendMouseButtonEvent(x,y,0,false,game,0) end) end
            return sent
        end
        local tracked={}
        local lootModels={}
        local trackedUI={}
        local dirtyPickup=true
        local freshModels={}
        local function track(o,added)
            if added and o:IsA("Model") and safePath(o) then
                freshModels[o]=os.clock()
            end
            if o:IsA("ProximityPrompt") or o:IsA("ClickDetector") then
                tracked[o]=true; dirtyPickup=true
            elseif (o:IsA("Model") or o:IsA("BasePart")) and namedLoot(o.Name) and safePath(o) then
                lootModels[o]=true; dirtyPickup=true
            end
        end
        local function trackUI(o)
            if o:IsA("GuiButton") and not o:IsDescendantOf(gui) then trackedUI[o]=true end
        end
        for _,o in ipairs(WS:GetDescendants()) do track(o) end
        for _,o in ipairs(pg:GetDescendants()) do trackUI(o) end
        bind(WS.DescendantAdded,function(o) track(o,true) end,pageConnections)
        bind(WS.DescendantRemoving,function(o) tracked[o]=nil; lootModels[o]=nil; freshModels[o]=nil end,pageConnections)
        bind(pg.DescendantAdded,trackUI,pageConnections)
        bind(pg.DescendantRemoving,function(o) trackedUI[o]=nil end,pageConnections)
        local heldPrompt=nil
        local lastAttempt=setmetatable({},{__mode="k"})
        local pickupRadius=500
        -- Executor support is optional; normal game interactions remain the fallback.
        local directClick=type(fireclickdetector)=="function" and fireclickdetector or nil
        local directPrompt=type(fireproximityprompt)=="function" and fireproximityprompt or nil
        print("[Inxv] Pickup direct interaction: ClickDetector="..tostring(directClick~=nil).." | Prompt="..tostring(directPrompt~=nil))
        local function logLootModels(root)
            local hits={}
            for o in pairs(lootModels) do
                if o:IsDescendantOf(WS) and safePath(o) then
                    local p=o:IsA("BasePart") and o.Position or o:GetPivot().Position
                    local d=(p-root.Position).Magnitude
                    if d<=pickupRadius then hits[#hits+1]={o=o,d=d} end
                end
            end
            table.sort(hits,function(a,b) return a.d<b.d end)
            for i=1,math.min(5,#hits) do
                local q=hits[i]
                local interaction=q.o:FindFirstChildWhichIsA("ClickDetector",true) or q.o:FindFirstChildWhichIsA("ProximityPrompt",true)
                print(string.format("[Inxv] Loot model: %s | %.1f Studs | %s",q.o:GetFullName(),q.d,interaction and interaction.ClassName or "keine Standard-Interaktion"))
            end
            return #hits
        end
        local pickupWorker=task.spawn(function()
            local nextLog=0
            local nextScan=0
            local nextUI=0
            local loggedUI=setmetatable({},{__mode="k"})
            while alive and not dead do
                task.wait(pickupEnabled and 0.05 or 0.15)
                if not alive or dead then break end
                if pickupEnabled and not GS.MenuIsOpen and not UIS:GetFocusedTextBox() then
                    if not dirtyPickup and os.clock()<nextScan then continue end
                    dirtyPickup=false; nextScan=os.clock()+0.05
                    local epoch=pickupEpoch
                    local ok,err=pcall(function()
                        local c=player.Character
                        local r=c and c:FindFirstChild("HumanoidRootPart")
                        local cam=WS.CurrentCamera
                        if not r or not cam then return end
                        local chosen,best,part,pos=nil,math.huge,nil,nil
                        local candidates,nearby,inNativeRange=0,0,0
                        local detail={}
                        for o in pairs(tracked) do
                            if o:IsDescendantOf(WS) then
                                local at,owner=positionOf(o)
                                if at then
                                    local d=(at-r.Position).Magnitude
                                    if d<=pickupRadius then nearby=nearby+1 end
                                    local allowed=treasureContext(o) and safePath(o)
                                    if o:IsA("ProximityPrompt") then
                                        allowed=safePath(o) and o.Enabled and not forbiddenName(o.ActionText) and not forbiddenName(o.ObjectText) and (pickupName(o.ActionText) or (allowed and pickupName(o.Name)))
                                    end
                                    if allowed and d<=pickupRadius then
                                        candidates=candidates+1
                                        local native=d<=o.MaxActivationDistance
                                        if native then inNativeRange=inNativeRange+1 end
                                        if os.clock()>=nextLog then detail[#detail+1]={o=o,d=d,native=native} end
                                        -- Discovery is long-range; ordinary collection respects the game's interaction range.
                                        local eligible=o:IsA("ProximityPrompt") and o.HoldDuration<=2
                                        if o:IsA("ClickDetector") then
                                            if directClick then eligible=true
                                            elseif minimized then
                                                local screen,onScreen=cam:WorldToScreenPoint(at)
                                                eligible=onScreen and screen.Z>0
                                            end
                                        end
                                        local priority=d
                                        if native and eligible and priority<best and os.clock()-(lastAttempt[o] or -math.huge)>=0.5 then chosen,best,part,pos=o,priority,owner,at end
                                    end
                                end
                            end
                        end
                        local sent=false
                        if chosen then
                            lastAttempt[chosen]=os.clock()
                            if chosen:IsA("ProximityPrompt") and chosen.HoldDuration<=2 then
                                if directPrompt and chosen.HoldDuration==0 then
                                    sent=pcall(directPrompt,chosen)
                                else
                                    heldPrompt=chosen
                                    chosen:InputHoldBegin()
                                    task.wait(math.max(0.05,chosen.HoldDuration+0.04))
                                    chosen:InputHoldEnd()
                                    heldPrompt=nil
                                    sent=true
                                end
                            elseif chosen:IsA("ClickDetector") and directClick then
                                sent=pcall(directClick,chosen)
                            elseif chosen:IsA("ClickDetector") and minimized then
                                local point,onScreen=cam:WorldToScreenPoint(pos)
                                if onScreen and point.Z>0 then
                                    local rp=RaycastParams.new()
                                    rp.FilterType=Enum.RaycastFilterType.Exclude
                                    rp.FilterDescendantsInstances={c}
                                    local hit=WS:Raycast(cam.CFrame.Position,pos-cam.CFrame.Position,rp)
                                    if hit and (hit.Instance==part or hit.Instance:IsDescendantOf(part)) then
                                        sent=safeTap(Vector2.new(point.X,point.Y),nil)
                                    end
                                end
                            end
                        end
                        if not sent and minimized and os.clock()>=nextUI then
                            nextUI=os.clock()+0.15
                            for o in pairs(trackedUI) do
                                if o:IsDescendantOf(pg) and not o:IsDescendantOf(gui) and o.Active and visibleUI(o) and treasureContext(o) and (pickupName(o.Name) or (o:IsA("TextButton") and pickupName(o.Text))) and os.clock()-(lastAttempt[o] or -math.huge)>=0.5 then
                                    lastAttempt[o]=os.clock()
                                    local p=o.AbsolutePosition+o.AbsoluteSize/2
                                    sent=safeTap(p,o)
                                    if sent and not loggedUI[o] then
                                        loggedUI[o]=true
                                        print("[Inxv] Pickup GUI control: "..o:GetFullName())
                                    end
                                    break
                                end
                            end
                        end
                        if not alive or dead or epoch~=pickupEpoch then return end
                        if sent then pickupCount=pickupCount+1 end
                        pickupStatus.Text=string.format("%d erkannt | %d erreichbar | %d Vers.",candidates,inNativeRange,pickupCount)
                        if os.clock()>=nextLog then
                            print(string.format("[Inxv] Pickup Aura: %d Interaktionen in %d Studs | %d passend | %d in Spielreichweite | %d Versuche (nicht bestaetigte Abholungen)",nearby,pickupRadius,candidates,inNativeRange,pickupCount))
                            table.sort(detail,function(a,b) return a.d<b.d end)
                            for i=1,math.min(4,#detail) do
                                local q=detail[i]
                                print(string.format("[Inxv] Pickup candidate: %s | %s | %.1f/%s Studs",q.o:GetFullName(),q.o.ClassName,q.d,tostring(q.o.MaxActivationDistance)))
                            end
                            local models=logLootModels(r)
                            print("[Inxv] Loot models within radius: "..models)
                            local fresh={}
                            local now=os.clock()
                            for o,t in pairs(freshModels) do
                                if now-t>12 or not o:IsDescendantOf(WS) then
                                    freshModels[o]=nil
                                elseif safePath(o) then
                                    local d=(o:GetPivot().Position-r.Position).Magnitude
                                    if d<=pickupRadius then fresh[#fresh+1]={o=o,d=d} end
                                end
                            end
                            table.sort(fresh,function(a,b) return a.d<b.d end)
                            for i=1,math.min(4,#fresh) do
                                print(string.format("[Inxv] New world model (unconfirmed): %s | %.1f Studs",fresh[i].o:GetFullName(),fresh[i].d))
                            end
                            nextLog=os.clock()+3
                        end
                    end)
                    if not ok then
                        if heldPrompt then pcall(function() heldPrompt:InputHoldEnd() end); heldPrompt=nil end
                        pickupEnabled=false; pickupEpoch=pickupEpoch+1
                        pickupBtn.Text="PICKUP AURA: AUS"; pickupBtn.TextColor3=C.white
                        pickupStatus.Text="Pickup gestoppt. Console prüfen."
                        warn("[Inxv] Pickup Aura: "..tostring(err))
                    end
                end
            end
        end)
        print("[Inxv] Drain Water module loaded | Pickup Aura + ServerClick + Treasure Diagnose Beta")
        return function()
            alive=false; diagEnabled=false; pickupEnabled=false; pickupEpoch=pickupEpoch+1
            if externalShade.Parent then externalShade:Destroy() end
            clickEnabled=false; clickEpoch=clickEpoch+1; clickRemote=nil
            pcall(task.cancel,clickWorker)
            if heldPrompt then pcall(function() heldPrompt:InputHoldEnd() end); heldPrompt=nil end
            pcall(task.cancel,worker); pcall(task.cancel,pickupWorker)
        end
    end
}
table.insert(modules,water)
local zombie={
    id="anime-zombie-arena",title="Anime Zombie Arena",description="Externe Hubs / Survival",icon="Z",
    places={[71325865470589]=true},universe=10761799890,
    build=function(ctx)
        local body=ctx.body
        local alive=true
        local busy=false
        local selected=nil
        local entries={
            {name="Nevalium Hub",key="Laut Anbieter: ohne Key",hint="Auto Farm / Auto Skill / Auto Start",url=function() return "https://nevalium.discxnnect.workers.dev/?p="..tostring(game.PlaceId) end},
            {name="Ouroboros Hub",key="Key-System",hint="Auto Farm / Auto Summon / Auto Skills",url=function() return "https://flowauth.net/v1/ui/2e31bcde4daddac08f93224fc3e13f97.lua" end}
        }
        local panel=section(body)
        local heading=label(panel,"EXTERNE SCRIPTS",12,4,270,24,13,C.purple,Enum.Font.GothamBold)
        local warning=label(panel,"Ungeprüfter Fremdcode. Nutzung auf eigene Verantwortung.",12,27,270,32,11,C.muted)
        warning.TextWrapped=true
        local status=label(panel,"Wähle einen Hub aus.",12,0,270,28,11,C.cyan)
        status.TextWrapped=true
        local cards={}
        local start
        local function refresh()
            for i,q in ipairs(cards) do
                q.pick.Text=selected==i and "✓ Gewählt" or "Auswählen"
                q.pick.TextColor3=selected==i and C.cyan or C.white
            end
            start.Text=busy and "Wird geladen ..." or "Ausgewählten Hub starten"
            status.Text=selected and ("Gewählt: "..entries[selected].name.." | Start bestätigen") or "Wähle einen Hub aus."
        end
        for i,entry in ipairs(entries) do
            local index=i
            local card=section(panel)
            local name=label(card,entry.name,10,4,180,22,16,C.white,Enum.Font.GothamBold)
            local key=label(card,entry.key,10,28,180,18,11,i==1 and C.green or C.muted,Enum.Font.GothamMedium)
            local hint=label(card,entry.hint,10,47,180,25,11,C.muted)
            hint.TextWrapped=true
            local pick=ctx.button(card,"Auswählen",0,0,110,44,function()
                if not busy and alive then selected=index; refresh() end
            end,pageConnections,C.card)
            cards[i]={card=card,name=name,key=key,hint=hint,pick=pick}
        end
        start=ctx.button(panel,"Ausgewählten Hub starten",0,0,220,46,function()
            if busy or not selected or not alive or dead then return end
            if game.GameId~=10761799890 and game.PlaceId~=71325865470589 then
                status.Text="Falsches Spiel."; return
            end
            local entry=entries[selected]
            busy=true; refresh()
            task.spawn(function()
                local ok,fn=pcall(function()
                    local source=game:HttpGet(entry.url(),true)
                    assert(type(source)=="string" and #source>0,"Leere Antwort")
                    local loaded,err=loadstring(source)
                    assert(loaded,err)
                    return loaded
                end)
                if not alive or dead then return end
                busy=false
                if not ok then
                    refresh(); status.Text="Laden fehlgeschlagen. Log prüfen."
                    warn("[Inxv] External "..entry.name..": "..tostring(fn)); return
                end
                refresh()
                if not minimized then toggleMin() end
                print("[Inxv] User launched unverified external script: "..entry.name)
                local ran,err=pcall(fn)
                if not ran then
                    warn("[Inxv] External "..entry.name..": "..tostring(err))
                    if alive and not dead then status.Text="Start fehlgeschlagen. Log prüfen." end
                end
            end)
        end,pageConnections,C.purple,C.bg)
        local back=ctx.button(body,"Bibliothek",0,0,110,46,function()
            renderHub()
        end,pageConnections,C.card)
        layoutPage=function(wide,w,h)
            rect(panel,0,0,w,h)
            rect(heading,12,4,w-24,22)
            rect(warning,12,26,w-24,wide and 24 or 32)
            local cw=wide and (w-34)/2 or w-24
            local ch=wide and 110 or 130
            for i,q in ipairs(cards) do
                local x=wide and 12+(i-1)*(cw+10) or 12
                local y=wide and 54 or 66+(i-1)*(ch+8)
                rect(q.card,x,y,cw,ch)
                rect(q.name,10,4,cw-20,22); rect(q.key,10,27,cw-20,18)
                rect(q.hint,10,46,cw-20,wide and 20 or 28)
                rect(q.pick,10,ch-42,cw-20,36)
            end
            rect(status,12,h-55,w-24,18)
            local backW=wide and 112 or 95
            rect(start,12,h-37,w-30-backW,34)
            rect(back,w-12-backW,h-37,backW,34)
        end
        fit()
        return function() alive=false end
    end
}
table.insert(modules,zombie)
local desert={
    id="dig-empty-desert",title="Dig to Empty the Desert",description="Keyless noch nicht gefunden",icon="D",
    places={[82001143003150]=true},universe=10778417193,
    build=function(ctx)
        local body=ctx.body
        local alive=true
        local busy=false
        local selected=nil
        local entries={
            {name="RBXZ Hub (Alternative)",key="Key erforderlich | Kosten ungeklärt",hint="Auto Farm / Auto Train / Auto Eggs",url=function() return "https://rbxscriptz.fun/RBXZ-HUB" end}
        }
        local panel=section(body)
        local heading=label(panel,"EXTERNE SCRIPTS",12,4,270,24,13,C.purple,Enum.Font.GothamBold)
        local warning=label(panel,"Kein Keyless-Script gefunden. Alternative ungeprüft; keine Käufe.",12,27,270,32,11,C.muted)
        warning.TextWrapped=true
        local status=label(panel,"Wähle einen Hub aus.",12,0,270,28,11,C.cyan)
        status.TextWrapped=true
        local cards={}
        local start
        local function refresh()
            for i,q in ipairs(cards) do
                q.pick.Text=selected==i and "✓ Gewählt" or "Auswählen"
                q.pick.TextColor3=selected==i and C.cyan or C.white
            end
            start.Text=busy and "Wird geladen ..." or "Ausgewählten Hub starten"
            status.Text=selected and ("Gewählt: "..entries[selected].name.." | Start bestätigen") or "Wähle einen Hub aus."
        end
        for i,entry in ipairs(entries) do
            local index=i
            local card=section(panel)
            local name=label(card,entry.name,10,4,180,22,16,C.white,Enum.Font.GothamBold)
            local key=label(card,entry.key,10,28,180,18,11,C.muted,Enum.Font.GothamMedium)
            local hint=label(card,entry.hint,10,47,180,25,11,C.muted)
            hint.TextWrapped=true
            local pick=ctx.button(card,"Auswählen",0,0,110,44,function()
                if not busy and alive then selected=index; refresh() end
            end,pageConnections,C.card)
            cards[i]={card=card,name=name,key=key,hint=hint,pick=pick}
        end
        start=ctx.button(panel,"Ausgewählten Hub starten",0,0,220,46,function()
            if busy or not selected or not alive or dead then return end
            if game.GameId~=10778417193 and game.PlaceId~=82001143003150 then
                status.Text="Falsches Spiel."; return
            end
            local entry=entries[selected]
            busy=true; refresh()
            task.spawn(function()
                local ok,fn=pcall(function()
                    local source=game:HttpGet(entry.url(),true)
                    assert(type(source)=="string" and #source>0,"Leere Antwort")
                    local loaded,err=loadstring(source)
                    assert(loaded,err)
                    return loaded
                end)
                if not alive or dead then return end
                busy=false
                if not ok then
                    refresh(); status.Text="Laden fehlgeschlagen. Log prüfen."
                    warn("[Inxv] External "..entry.name..": "..tostring(fn)); return
                end
                refresh()
                if not minimized then toggleMin() end
                print("[Inxv] User launched unverified external script: "..entry.name)
                local ran,err=pcall(fn)
                if not ran then
                    warn("[Inxv] External "..entry.name..": "..tostring(err))
                    if alive and not dead then status.Text="Start fehlgeschlagen. Log prüfen." end
                end
            end)
        end,pageConnections,C.purple,C.bg)
        local back=ctx.button(body,"Bibliothek",0,0,110,46,function()
            renderHub()
        end,pageConnections,C.card)
        layoutPage=function(wide,w,h)
            rect(panel,0,0,w,h)
            rect(heading,12,4,w-24,22)
            rect(warning,12,26,w-24,wide and 24 or 32)
            local cw=w-24
            local ch=wide and 110 or 130
            for i,q in ipairs(cards) do
                local x=12
                local y=wide and 54 or 66+(i-1)*(ch+8)
                rect(q.card,x,y,cw,ch)
                rect(q.name,10,4,cw-20,22); rect(q.key,10,27,cw-20,18)
                rect(q.hint,10,46,cw-20,wide and 20 or 28)
                rect(q.pick,10,ch-42,cw-20,36)
            end
            rect(status,12,h-55,w-24,18)
            local backW=wide and 112 or 95
            rect(start,12,h-37,w-30-backW,34)
            rect(back,w-12-backW,h-37,backW,34)
        end
        fit()
        return function() alive=false end
    end
}
table.insert(modules,desert)
local criminal={
    id="criminal-simulator",title="Criminal Simulator",description="Loot TP / Inf Jump / ESP",icon="C",
    places={[83048653078891]=true},universe=10769851460,
    build=function(ctx)
        local panel=section(ctx.body)
        local PPS=game:GetService("ProximityPromptService")
        local alive=true
        local active=false
        local visible={}
        local stats={all=0,loot=0,sell=0}
        local heading=label(panel,"INXV / CRIMINAL",12,4,270,24,16,C.cyan,Enum.Font.GothamBold)
        local sub=label(panel,"Keyless | Eigener Code | Mobile",12,29,270,24,11,C.muted)
        sub.TextWrapped=true
        local status=label(panel,"Assistent aus",12,0,270,30,12,C.white)
        status.TextWrapped=true
        local count=label(panel,"Interaktionen: 0 | Loot: 0 | Sell: 0",12,0,270,26,11,C.muted)
        count.TextWrapped=true
        local overlay=make("Frame",safe,{
            Name="CriminalAssistant",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0.26,0),
            Size=UDim2.fromOffset(180,88),BackgroundColor3=C.bg,BackgroundTransparency=0.10,
            BorderSizePixel=0,Visible=false,Active=false,ZIndex=24
        })
        corner(overlay,10); stroke(overlay,C.border)
        local ot=label(overlay,"INXV | LOOT",8,3,164,18,11,C.cyan,Enum.Font.GothamBold)
        ot.ZIndex=25
        local target=label(overlay,"Keine sichtbare Interaktion",8,22,164,38,12,C.white)
        target.TextWrapped=true; target.ZIndex=25
        local detail=label(overlay,"Loot: 0 | Sell: 0",8,61,164,20,10,C.muted)
        detail.ZIndex=25
        local function plain(v)
            return string.lower(tostring(v or "")):gsub("[%p%c]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
        end
        local lootActions={["pick up"]=true,pickup=true,collect=true,take=true,loot=true,grab=true,steal=true,
            ["aufheben"]=true,["einsammeln"]=true,["nehmen"]=true,["stehlen"]=true}
        local sellActions={sell=true,["sell loot"]=true,["sell all"]=true,["verkaufen"]=true,["beute verkaufen"]=true}
        local function stoneName(v)
            if type(v)~="string" then return false end
            local raw=v:gsub("(%l)(%u)","%1 %2")
            local n=plain(raw)
            for word in n:gmatch("%S+") do
                if word=="rock" or word=="rocks" or word=="stone" or word=="stones"
                    or word=="pebble" or word=="pebbles" or word=="boulder" or word=="boulders"
                    or word=="stein" or word=="steine" or word=="kiesel" or word=="fels"
                    or word:match("^rock%d+$") or word:match("^stone%d+$")
                    or word:match("^smallrock%d*$") or word:match("^bigrock%d*$")
                    or word:match("^smallstone%d*$") or word:match("^bigstone%d*$") then return true end
            end
            return false
        end
        local function stoneObject(o)
            if not o then return false end
            if stoneName(o.Name) then return true end
            if o:IsA("ProximityPrompt") and stoneName(o.ObjectText) then return true end
            for _,key in ipairs({"ItemName","LootName","DisplayName","ItemType","LootType","Category","Type"}) do
                if stoneName(o:GetAttribute(key)) then return true end
            end
            return false
        end
        local function excludedLoot(obj,part,prompt)
            if stoneObject(prompt) then return true end
            local seen={}
            local function inspect(o)
                while o and o~=WS do
                    if seen[o] then break end
                    seen[o]=true
                    if stoneObject(o) then return true end
                    o=o.Parent
                end
                return false
            end
            if inspect(obj) or inspect(part) then return true end
            -- A generic Handle can still belong to a prompt named Rock / Stone.
            local function localPrompts(o)
                if not o then return false end
                for _,v in ipairs(o:GetChildren()) do
                    if v:IsA("ProximityPrompt") and stoneObject(v) then return true end
                    if v:IsA("Attachment") then
                        for _,p in ipairs(v:GetChildren()) do
                            if p:IsA("ProximityPrompt") and stoneObject(p) then return true end
                        end
                    end
                end
                return false
            end
            return localPrompts(obj) or localPrompts(part)
        end
        local function kind(p)
            if excludedLoot(p.Parent,nil,p) then return "OTHER" end
            local action=plain(p.ActionText)
            if lootActions[action] then return "LOOT" end
            if sellActions[action] then return "SELL" end
            return "OTHER"
        end
        local function position(p)
            local o=p.Parent
            if not o then return nil end
            if o:IsA("Attachment") then return o.WorldPosition end
            if o:IsA("BasePart") then return o.Position end
            if o:IsA("Model") then return o:GetPivot().Position end
            return nil
        end
        local function textOf(p)
            local obj=p.ObjectText
            if obj=="" and p.Parent then obj=p.Parent.Name end
            local action=p.ActionText
            if action=="" then action="Interaktion" end
            return action.." | "..obj
        end
        local toggle
        local function paint()
            toggle.Text=active and "LOOT ASSIST: AN" or "LOOT ASSIST: AUS"
            toggle.TextColor3=active and C.green or C.white
            overlay.Visible=active and minimized
            count.Text=string.format("Interaktionen: %d | Loot: %d | Sell: %d",stats.all,stats.loot,stats.sell)
            detail.Text=string.format("Loot: %d | Sell: %d",stats.loot,stats.sell)
        end
        local function refresh()
            paint()
            if not active then status.Text="Assistent aus"; return end
            local ch=player.Character
            local root=ch and ch:FindFirstChild("HumanoidRootPart")
            local nearest,dist=nil,math.huge
            for p in pairs(visible) do
                if not p.Parent or not p.Enabled or not p:IsDescendantOf(WS) then
                    visible[p]=nil
                elseif root then
                    local pos=position(p)
                    if pos then
                        local d=(root.Position-pos).Magnitude
                        if d<=p.MaxActivationDistance+0.5 and d<dist then nearest=p; dist=d end
                    end
                end
            end
            if nearest then
                local tag=kind(nearest)
                local text=textOf(nearest)
                target.Text=string.format("%s | %.1f Studs\n%s",tag,dist,text)
                status.Text=string.format("%s | %.1f Studs | %s",tag,dist,text)
            else
                target.Text="Keine sichtbare Interaktion"
                status.Text="Warte auf sichtbare Spielinteraktion. Bewege dich zum Loot."
            end
        end
        bind(PPS.PromptShown,function(p)
            if alive then visible[p]=true end
        end,pageConnections)
        bind(PPS.PromptHidden,function(p)
            visible[p]=nil
        end,pageConnections)
        bind(PPS.PromptTriggered,function(p,who)
            if not alive or not active or who~=player then return end
            local k=kind(p)
            stats.all=stats.all+1
            if k=="LOOT" then stats.loot=stats.loot+1 elseif k=="SELL" then stats.sell=stats.sell+1 end
            print(string.format("[INXV CRIMINAL] Interaktion: %s | %s | %s",k,textOf(p),p:GetFullName()))
            paint()
        end,pageConnections)
        toggle=ctx.button(panel,"LOOT ASSIST: AUS",12,0,270,44,function()
            if game.GameId~=10769851460 and game.PlaceId~=83048653078891 then
                status.Text="Falsches Spiel."; return
            end
            active=not active
            if active and not minimized then toggleMin() end
            refresh()
        end,pageConnections,C.card,C.cyan)
        local RS=game:GetService("RunService")
        local CS=game:GetService("CollectionService")
        local flags={fall=false,jump=false,npc=false,loot=false}
        local controls={}
        local candidates={}
        local marks={}
        local held={}
        local nextJump=0
        local scanned=false
        local espCount={npc=0,loot=0}
        local espFolder=make("Folder",gui,{Name="CriminalESP"})
        local npcColor=Color3.fromRGB(255,123,110)
        local lootColor=Color3.fromRGB(98,239,177)
        local function character()
            local ch=player.Character
            local h=ch and ch:FindFirstChildOfClass("Humanoid")
            local root=h and (h.RootPart or ch:FindFirstChild("HumanoidRootPart"))
            if not h or h.Health<=0 or h.SeatPart or not root or not root:IsA("BasePart") or root.Anchored then return nil end
            return ch,h,root
        end
        local function canControl()
            if not minimized or GS.MenuIsOpen or UIS:GetFocusedTextBox() then return false end
            local ok,open=pcall(function() return game:GetService("StarterGui"):GetCore("DevConsoleVisible") end)
            return not (ok and open)
        end
        local function doJump()
            if not alive or dead or not flags.jump or not canControl() then return end
            local now=os.clock()
            if now<nextJump then return end
            local ch,h,root=character()
            if not root then return end
            local state=h:GetState()
            if state==Enum.HumanoidStateType.Swimming or state==Enum.HumanoidStateType.Climbing or state==Enum.HumanoidStateType.Seated then return end
            nextJump=now+0.16
            local speed=h.UseJumpPower and h.JumpPower or math.sqrt(2*WS.Gravity*math.max(h.JumpHeight,0))
            speed=math.clamp(speed,40,65)
            h:ChangeState(Enum.HumanoidStateType.Jumping)
            local v=root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity=Vector3.new(v.X,math.max(v.Y,speed),v.Z)
        end
        local function clearHeld()
            table.clear(held)
        end
        bind(UIS.InputBegan,function(input,processed)
            if not flags.jump or not canControl() then return end
            if input.KeyCode==Enum.KeyCode.Space and not processed then held[input]=true; doJump(); return end
            if input.UserInputType~=Enum.UserInputType.Touch then return end
            local touchGui=pg:FindFirstChild("TouchGui")
            if not touchGui then return end
            local ok,objects=pcall(function() return pg:GetGuiObjectsAtPosition(input.Position.X,input.Position.Y) end)
            if not ok then return end
            for _,obj in ipairs(objects) do
                local item=obj
                while item and item~=touchGui do
                    if item.Name=="JumpButton" and item:IsDescendantOf(touchGui) and item:IsA("GuiObject") and item.Visible then
                        held[input]=true; doJump(); return
                    end
                    item=item.Parent
                end
            end
        end,pageConnections)
        bind(UIS.InputEnded,function(input) held[input]=nil end,pageConnections)
        bind(UIS.TouchEnded,function(input) held[input]=nil end,pageConnections)
        bind(UIS.JumpRequest,doJump,pageConnections)
        bind(UIS.WindowFocusReleased,clearHeld,pageConnections)
        bind(player.CharacterAdded,function() clearHeld(); nextJump=0 end,pageConnections)
        local function candidate(o)
            if o:IsA("Humanoid") or o:IsA("ProximityPrompt") or o:IsA("Tool") then candidates[o]=true end
        end
        local function seed()
            if scanned then return end
            scanned=true
            for _,o in ipairs(WS:GetDescendants()) do candidate(o) end
        end
        bind(WS.DescendantAdded,function(o)
            if scanned then candidate(o) end
        end,pageConnections)
        bind(WS.DescendantRemoving,function(o) candidates[o]=nil end,pageConnections)
        local function anchor(o)
            if not o then return nil end
            if o:IsA("BasePart") then return o end
            if o:IsA("Attachment") and o.Parent and o.Parent:IsA("BasePart") then return o.Parent end
            if o:IsA("Model") then
                return o:FindFirstChild("HumanoidRootPart") or o:FindFirstChild("Head") or o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart",true)
            end
            if o:IsA("Tool") then return o:FindFirstChild("Handle") or o:FindFirstChildWhichIsA("BasePart",true) end
            return nil
        end
        local function clearMarks(which)
            for o,v in pairs(marks) do
                if not which or v.kind==which then
                    v.highlight:Destroy(); v.billboard:Destroy(); marks[o]=nil
                end
            end
        end
        local valueKeys={"SellPrice","SellValue","LootValue","CashValue","MoneyValue","ItemValue","Worth","Price","Value"}
        local function currencyText(v)
            if type(v)~="string" then return nil end
            local raw=v:match("%$%s*([%d,%.]+)")
            if not raw then return nil end
            local amount=tonumber((raw:gsub(",","")))
            if amount and amount>0 and amount<math.huge then return amount end
        end
        local function amountOf(v)
            if type(v)=="number" and v>0 and v<math.huge then return v end
            if type(v)=="string" then
                local n=tonumber((v:gsub(",",""))) or currencyText(v)
                if n and n>0 and n<math.huge then return n end
            end
        end
        local function formatAmount(n)
            local t=math.abs(n-math.floor(n))<0.005 and string.format("%.0f",n) or string.format("%.2f",n)
            local whole,decimal=t:match("^(%d+)(.*)$")
            if not whole then return "" end
            whole=whole:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
            return "$"..whole..decimal
        end
        local function lootValue(o,part,prompt)
            local checked={}
            local function read(x)
                if not x or checked[x] then return nil end
                checked[x]=true
                for _,key in ipairs(valueKeys) do
                    local n=amountOf(x:GetAttribute(key))
                    if n then return n end
                    local child=x:FindFirstChild(key)
                    if child and (child:IsA("NumberValue") or child:IsA("IntValue") or child:IsA("StringValue")) then
                        n=amountOf(child.Value)
                        if n then return n end
                    end
                end
                if x:IsA("ProximityPrompt") then return currencyText(x.ObjectText) or currencyText(x.ActionText) end
            end
            local n=read(o) or read(part) or read(prompt)
            if not n and part and part.Parent and (part.Parent:IsA("Tool") or part.Parent:IsA("Model")) then
                n=read(part.Parent)
            end
            return n and formatAmount(n) or ""
        end
        local function addMark(o,e)
            local color=e.kind=="npc" and npcColor or lootColor
            local hi=make("Highlight",espFolder,{
                Adornee=o:IsA("Tool") and e.part or o,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop,
                FillColor=color,OutlineColor=color,FillTransparency=e.kind=="npc" and 0.78 or 0.68,OutlineTransparency=0.15
            })
            local bb=make("BillboardGui",espFolder,{
                Adornee=e.part,AlwaysOnTop=true,Size=UDim2.fromOffset(95,18),
                StudsOffsetWorldSpace=Vector3.new(0,e.part.Size.Y*0.5+0.35,0),MaxDistance=350,
                Enabled=e.kind=="loot" and e.value~=""
            })
            local text=make("TextLabel",bb,{
                Size=UDim2.fromScale(1,1),BackgroundTransparency=1,TextColor3=Color3.fromRGB(235,255,242),TextStrokeTransparency=0.15,
                TextSize=12,Font=Enum.Font.GothamMedium,TextWrapped=false
            })
            marks[o]={highlight=hi,billboard=bb,text=text,kind=e.kind}
            return marks[o]
        end
        local function espRefresh()
            if not flags.npc and not flags.loot then return end
            seed()
            local ch=player.Character
            local root=ch and ch:FindFirstChild("HumanoidRootPart")
            local camera=WS.CurrentCamera
            local origin=root and root.Position or (camera and camera.CFrame.Position)
            if not origin then clearMarks(); return end
            local found={}
            local function offer(o,part,category,name,prompt)
                if not o or not part or not part:IsA("BasePart") or not o:IsDescendantOf(WS) or (ch and o:IsDescendantOf(ch)) then return end
                if category=="loot" and excludedLoot(o,part,prompt) then return end
                local model=part:FindFirstAncestorOfClass("Model")
                if model and Players:GetPlayerFromCharacter(model) then return end
                if category=="loot" and model and model:FindFirstChildOfClass("Humanoid") then return end
                local d=(part.Position-origin).Magnitude
                if d>350 then return end
                local value=category=="loot" and lootValue(o,part,prompt) or ""
                local old=found[o]
                if not old or category=="npc" or (old.value=="" and value~="") then
                    found[o]={part=part,kind=category,value=value,d=d}
                end
            end
            for o in pairs(candidates) do
                if not o.Parent or not o:IsDescendantOf(WS) then candidates[o]=nil
                elseif flags.npc and o:IsA("Humanoid") and o.Health>0 then
                    local model=o.Parent
                    if model:IsA("Model") and model~=ch and not Players:GetPlayerFromCharacter(model) then
                        offer(model,anchor(model),"npc",model.Name)
                    end
                elseif flags.loot and o:IsA("ProximityPrompt") and o.Enabled and kind(o)=="LOOT" then
                    local host=o.Parent
                    local part=anchor(host)
                    if part then
                        local name=o.ObjectText~="" and o.ObjectText or part.Name
                        offer(host:IsA("Attachment") and part or host,part,"loot",name,o)
                    end
                elseif flags.loot and o:IsA("Tool") then
                    offer(o,anchor(o),"loot",o.Name)
                end
            end
            if flags.loot then
                for _,tag in ipairs({"Loot","Collectible","Pickup","LootItem"}) do
                    for _,o in ipairs(CS:GetTagged(tag)) do
                        if o:IsA("Model") or o:IsA("BasePart") or o:IsA("Tool") then offer(o,anchor(o),"loot",o.Name) end
                    end
                end
            end
            local list={}
            for o,e in pairs(found) do list[#list+1]={o=o,e=e} end
            table.sort(list,function(x,y) return x.e.d<y.e.d end)
            local keep={}
            espCount.npc=0; espCount.loot=0
            for i=1,math.min(60,#list) do
                local o,e=list[i].o,list[i].e
                keep[o]=true
                local v=marks[o]
                if v and v.kind~=e.kind then v.highlight:Destroy(); v.billboard:Destroy(); marks[o]=nil; v=nil end
                v=v or addMark(o,e)
                v.billboard.Adornee=e.part
                v.billboard.StudsOffsetWorldSpace=Vector3.new(0,e.part.Size.Y*0.5+0.35,0)
                v.billboard.Enabled=e.kind=="loot" and e.value~=""
                v.text.Text=e.value
                espCount[e.kind]=espCount[e.kind]+1
            end
            for o,v in pairs(marks) do
                if not keep[o] then v.highlight:Destroy(); v.billboard:Destroy(); marks[o]=nil end
            end
        end
        local lootBusy=false
        local pendingLoot={}
        local lootResult=nil
        local lootResultUntil=0
        local lootButton
        local lootIcon=make("TextButton",safe,{
            Name="CriminalLootIcon",AnchorPoint=Vector2.new(1,0.5),
            Position=UDim2.new(1,-14,0.49,0),Size=UDim2.fromOffset(48,48),
            BackgroundColor3=C.card,BackgroundTransparency=0.08,BorderSizePixel=0,
            Text="LOOT",TextColor3=lootColor,Font=Enum.Font.GothamBold,TextSize=11,
            AutoButtonColor=false,Visible=false,ZIndex=28
        })
        corner(lootIcon,24)
        local lootRing=stroke(lootIcon,lootColor,1.5)
        local lootToast=make("TextLabel",lootIcon,{
            AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(0,-6,0.5,0),
            Size=UDim2.fromOffset(155,38),BackgroundColor3=C.bg,BackgroundTransparency=0.15,
            BorderSizePixel=0,Text="",TextColor3=C.white,TextSize=10,
            Font=Enum.Font.GothamMedium,TextWrapped=true,Visible=false,ZIndex=29
        })
        corner(lootToast,7)
        local function paintLoot()
            lootIcon.Text=lootBusy and "..." or "LOOT"
            lootIcon.TextColor3=lootBusy and C.muted or lootColor
            lootRing.Color=lootBusy and C.muted or lootColor
            if lootButton then lootButton.Text=lootBusy and "LOOT TP: ..." or "LOOT TP" end
            lootIcon.Visible=alive and not dead and minimized
            lootToast.Visible=lootIcon.Visible and lootResult~=nil and os.clock()<lootResultUntil
            lootToast.Text=lootResult or ""
        end
        local function lootReport(msg)
            lootResult=msg; lootResultUntil=os.clock()+8
            status.Text=msg
            paintLoot()
            print("[INXV LOOT TP] "..msg)
        end
        local function ownsLoot(part)
            if not part or part.Anchored or part.AssemblyRootPart~=part then return false,"Nicht beweglich" end
            -- Optional read-only executor query; do not assume support or change ownership.
            if type(isnetworkowner)=="function" then
                local ok,owned=pcall(isnetworkowner,part)
                if ok and type(owned)=="boolean" then return owned,"Client-Abfrage" end
            end
            if RS:IsServer() then
                local ok,owner=pcall(function() return part:GetNetworkOwner() end)
                if ok then return owner==player,"Server-Abfrage" end
            end
            return false,"Abfrage nicht verfuegbar"
        end
        local function restoreLoot()
            local restored=0
            for part,item in pairs(pendingLoot) do
                pendingLoot[part]=nil
                if part.Parent==item.parent and part:IsDescendantOf(WS)
                    and (part.Position-item.dest).Magnitude<=8 and ownsLoot(part) then
                    local ok=pcall(function() part.CFrame=item.original end)
                    if ok then restored=restored+1 end
                end
            end
            return restored
        end
        local function bringLoot()
            if lootBusy or not alive or dead then return end
            if game.GameId~=10769851460 and game.PlaceId~=83048653078891 then lootReport("Falsches Spiel"); return end
            local ch,h,root=character()
            if not root then lootReport("Keine aktive Spielfigur"); return end
            seed()
            local found={}
            local skipped={}
            local unknown={}
            local function offer(obj,part,prompt)
                if not obj or not part or not part:IsA("BasePart") or not obj:IsDescendantOf(WS) or obj:IsDescendantOf(ch) then return end
                if excludedLoot(obj,part,prompt) then return end
                local assembly=part.AssemblyRootPart
                if not assembly or assembly.Anchored or not assembly:IsDescendantOf(WS) then return end
                if excludedLoot(obj,assembly,prompt) then return end
                if assembly~=obj and not assembly:IsDescendantOf(obj) then return end
                local ancestor=assembly
                while ancestor and ancestor~=WS do
                    if ancestor:IsA("Model") and (Players:GetPlayerFromCharacter(ancestor) or ancestor:FindFirstChildOfClass("Humanoid")) then return end
                    ancestor=ancestor.Parent
                end
                for _,p in ipairs(assembly:GetConnectedParts(true)) do
                    if p.Anchored or (p~=obj and not p:IsDescendantOf(obj)) or excludedLoot(obj,p,prompt) then return end
                end
                if assembly.Size.Magnitude>15 or assembly.AssemblyMass>150 then return end
                local d=(assembly.Position-root.Position).Magnitude
                if d>5 and d<=350 then
                    local owned,source=ownsLoot(assembly)
                    if owned then found[assembly]=d
                    elseif source=="Abfrage nicht verfuegbar" then unknown[assembly]=true
                    else skipped[assembly]=true end
                end
            end
            for obj in pairs(candidates) do
                if obj.Parent and obj:IsDescendantOf(WS) then
                    if obj:IsA("Tool") then
                        offer(obj,anchor(obj))
                    elseif obj:IsA("ProximityPrompt") and obj.Enabled and kind(obj)=="LOOT" then
                        local host=obj.Parent
                        if host then
                            local part=anchor(host)
                            local container=host:IsA("Attachment") and part or host
                            if container then offer(container,part,obj) end
                        end
                    end
                end
            end
            for _,tag in ipairs({"Loot","Collectible","Pickup","LootItem"}) do
                for _,obj in ipairs(CS:GetTagged(tag)) do
                    if obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Tool") then offer(obj,anchor(obj)) end
                end
            end
            local list={}
            for part,d in pairs(found) do list[#list+1]={part=part,d=d} end
            table.sort(list,function(x,y) return x.d<y.d end)
            local unavailable,notOwned=0,0
            for _ in pairs(unknown) do unavailable=unavailable+1 end
            for _ in pairs(skipped) do notOwned=notOwned+1 end
            print(string.format("[INXV LOOT TP] Eigene Kontrolle: %d | Fremd: %d | Unbekannt: %d",#list,notOwned,unavailable))
            if #list==0 then
                if unavailable>0 then lootReport("Client-Abfrage nicht verfuegbar")
                elseif notOwned>0 then lootReport("Keine eigene Physikkontrolle")
                else lootReport("Kein beweglicher Loot im Radius") end
                return
            end
            lootBusy=true
            paintLoot()
            local moved={}
            for i=1,math.min(8,#list) do
                local part=list[i].part
                local offset=Vector3.new(((i-1)%3-1)*2.5,0,-4-math.floor((i-1)/3)*2.5)
                local dest=root.CFrame:PointToWorldSpace(offset)
                if ownsLoot(part) and part.Parent then
                    local original=part.CFrame
                    local parent=part.Parent
                    local ok=pcall(function()
                        part.CFrame=CFrame.new(dest)*original.Rotation
                    end)
                    if ok then
                        pendingLoot[part]={original=original,parent=parent,dest=dest}
                        moved[#moved+1]={part=part,dest=dest}
                    end
                end
            end
            if #moved==0 then lootBusy=false; lootReport("Keine bestaetigte Physikkontrolle"); return end
            lootReport(string.format("TP: %d | 8s zum Aufheben",#moved))
            task.delay(8,function()
                if not alive or dead then return end
                local removed=0
                for _,item in ipairs(moved) do
                    if not item.part:IsDescendantOf(WS) then removed=removed+1 end
                end
                local restored=restoreLoot()
                lootBusy=false
                lootReport(string.format("Entfernt: %d | Zurueckgesetzt: %d",removed,restored))
            end)
        end
        local function requestLoot()
            if not alive or dead or lootBusy then return end
            local ok,err=pcall(bringLoot)
            if not ok then
                restoreLoot()
                lootBusy=false
                lootReport("TP Fehler | Log pruefen")
                warn("[INXV LOOT TP] "..tostring(err))
            end
        end
        lootButton=ctx.button(panel,"LOOT TP",12,0,120,34,requestLoot,pageConnections,C.card,C.cyan)
        bind(lootIcon.Activated,function()
            if minimized and canControl() then requestLoot() end
        end,pageConnections)
        paintLoot()
        local fallSample=nil
        local fallResult=nil
        local function descentStep()
            if not alive or dead or not flags.fall or not canControl() then return end
            local ch,h,root=character()
            if not root or h.FloorMaterial~=Enum.Material.Air then return end
            local state=h:GetState()
            if state~=Enum.HumanoidStateType.Freefall and state~=Enum.HumanoidStateType.FallingDown then return end
            local v=root.AssemblyLinearVelocity
            -- Brake downward motion only. Never lift, hover, move position, or create a persistent force.
            if v.Y< -24 then
                root.AssemblyLinearVelocity=Vector3.new(v.X,-24,v.Z)
            end
        end
        bind(RS.PreSimulation,function()
            local ok,err=pcall(descentStep)
            if not ok then
                flags.fall=false
                if controls.fall then controls.fall.Text="FALLBREMSE: AUS"; controls.fall.TextColor3=C.white end
                warn("[INXV FALL] Physikfehler: "..tostring(err))
            end
        end,pageConnections)
        bind(player.CharacterRemoving,function() fallSample=nil end,pageConnections)
        local function finishFall(reason)
            local f=fallSample
            fallSample=nil
            if not f then return end
            local elapsed=(f.landed or os.clock())-f.started
            local drop=math.max(0,f.peakY-f.lowY)
            if drop<2 or elapsed<0.15 then return end
            local loss=math.max(0,f.health-f.minHealth)
            fallResult=string.format("Fall %.1f Studs | HP-Verlust %.1f",drop,loss)
            print(string.format("[INXV FALL] %s | Fallhoehe %.1f | Dauer %.2fs | max. Abwaertstempo %.1f | letztes Lufttempo %.1f | HP-Verlust %.1f | HP-Verlust in Luft %.1f",
                reason,drop,elapsed,f.maxDown,f.lastAirDown,loss,f.airLoss))
            if loss>0 then
                warn("[INXV FALL] Fallbremse aktiv, HP-Verlust beobachtet. Schadensursache serverseitig nicht verifizierbar.")
            end
        end
        local function observeFall(now,h,root)
            if fallSample and (fallSample.h~=h or not root) then
                finishFall("Charakterwechsel / Ende")
            end
            if not h or not root then return end
            local v=root.AssemblyLinearVelocity
            local state=h:GetState()
            local air=h.FloorMaterial==Enum.Material.Air and state~=Enum.HumanoidStateType.Swimming
                and state~=Enum.HumanoidStateType.Climbing and state~=Enum.HumanoidStateType.Seated
            if air then
                if fallSample and fallSample.landed then finishFall("Erneut in Luft") end
                if not fallSample then
                    fallSample={h=h,started=now,peakY=root.Position.Y,lowY=root.Position.Y,health=h.Health,
                        minHealth=h.Health,maxDown=0,lastAirDown=0,airLoss=0}
                end
                local f=fallSample
                f.peakY=math.max(f.peakY,root.Position.Y)
                f.lowY=math.min(f.lowY,root.Position.Y)
                f.minHealth=math.min(f.minHealth,h.Health)
                f.airLoss=math.max(f.airLoss,f.health-h.Health)
                f.maxDown=math.max(f.maxDown,-v.Y)
                f.lastAirDown=math.max(0,-v.Y)
            elseif fallSample then
                local f=fallSample
                f.landed=f.landed or now
                f.lowY=math.min(f.lowY,root.Position.Y)
                f.minHealth=math.min(f.minHealth,h.Health)
                if now-f.landed>=1.5 then finishFall("Landung") end
            end
        end
        local names={fall="FALLBREMSE",jump="INF JUMP",npc="NPC ESP",loot="LOOT ESP"}
        local function paintFeature(k)
            local btn=controls[k]
            btn.Text=names[k]..": "..(flags[k] and "AN" or "AUS")
            btn.TextColor3=flags[k] and C.green or C.white
        end
        local function setFeature(k)
            flags[k]=not flags[k]
            if k=="fall" then fallSample=nil; fallResult=nil end
            if k=="jump" then clearHeld(); nextJump=0 end
            if k=="npc" or k=="loot" then
                if flags[k] then seed() else clearMarks(k); espCount[k]=0 end
            end
            paintFeature(k)
            print("[INXV CRIMINAL] "..names[k]..": "..(flags[k] and "AN" or "AUS"))
            -- Keep the menu open so several switches can be selected before minimizing.
        end
        for _,k in ipairs({"fall","jump","npc","loot"}) do
            local key=k
            controls[key]=ctx.button(panel,names[key]..": AUS",12,0,120,38,function() setFeature(key) end,pageConnections,C.card)
            controls[key].TextSize=12
        end
        local nextEsp=0
        bind(RS.Heartbeat,function()
            if not alive or dead then return end
            paintLoot()
            if not canControl() then clearHeld() end
            for input in pairs(held) do
                local state=input.UserInputState
                if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then held[input]=nil end
            end
            if flags.jump and next(held) and canControl() then doJump() end
            if flags.fall then
                local ch,h,root=character()
                if not root and fallSample then
                    if fallSample.h.Parent then fallSample.minHealth=math.min(fallSample.minHealth,fallSample.h.Health) end
                    finishFall("Charakter nicht steuerbar")
                end
                observeFall(os.clock(),h,root)
            end
        end,pageConnections)
        local back=ctx.button(panel,"Bibliothek",12,0,120,36,function() renderHub() end,pageConnections,C.card)
        back.TextSize=12
        layoutPage=function(wide,w,h)
            rect(panel,0,0,w,h)
            rect(heading,12,2,w-24,24)
            rect(sub,12,25,w-24,18)
            local half=(w-32)/2
            rect(controls.fall,12,45,half,29)
            rect(controls.jump,20+half,45,half,29)
            rect(controls.npc,12,79,half,29)
            rect(controls.loot,20+half,79,half,29)
            rect(lootButton,12,113,w-24,31)
            rect(toggle,12,149,half,28)
            toggle.TextSize=11
            rect(back,20+half,149,half,28)
            rect(status,12,179,w-24,22)
            rect(count,12,201,w-24,20)
        end
        fit()
        paint()
        local worker=task.spawn(function()
            while alive and not dead do
                if active then refresh() else
                    overlay.Visible=false
                    status.Text=flags.fall and (fallResult or "Nur Fallbremse | Kein NoFall-Schutz") or "Jump: lokale Physik | ESP: 350 Studs"
                end
                if flags.npc or flags.loot then
                    local now=os.clock()
                    if now>=nextEsp then
                        nextEsp=now+0.5
                        local ok,err=pcall(espRefresh)
                        if not ok then
                            flags.npc=false; flags.loot=false; clearMarks()
                            paintFeature("npc"); paintFeature("loot")
                            warn("[INXV CRIMINAL ESP] "..tostring(err))
                        end
                    end
                end
                if not active then count.Text=string.format("NPC: %d | Loot: %d",espCount.npc,espCount.loot) end
                if lootResult and os.clock()<lootResultUntil then status.Text=lootResult end
                task.wait(0.20)
            end
        end)
        return function()
            alive=false; active=false; table.clear(visible)
            for k in pairs(flags) do flags[k]=false end
            fallSample=nil
            restoreLoot()
            clearHeld(); clearMarks(); table.clear(candidates)
            pcall(task.cancel,worker)
            if espFolder.Parent then espFolder:Destroy() end
            if lootIcon.Parent then lootIcon:Destroy() end
            if overlay.Parent then overlay:Destroy() end
        end
    end
}
table.insert(modules,criminal)
local upgradeKill={
    id="upgrade-per-kill",title="+1 UPGRADE PER KILL",description="Adaptive Auto Play",icon="K",
    places={[111681148421900]=true},universe=10776896401,
    build=function(ctx)
        local panel=section(ctx.body)
        local alive=true
        local auto={active=false,pending=false,tries=0,changes=0,blocked={},range=1000,reach=7,lockRange=25,speedMultiplier=2,scanInterval=1/30,calibrationToken=0}
        local setAuto
        local aimBinding="InxvAutoPlayAim"
        local runService=game:GetService("RunService")
        local lockControl,lockOffset,touchView=nil,nil,nil
        local followOrigin,followView,followRadius=nil,nil,nil
        local followLearnInput,followLearnStart,followLearnMax=nil,nil,0
        local moveService,moveHeld,moveLast=nil,false,nil
        local moveTouchId=987655
        local modelCache={}
        local heading=label(panel,"INXV / AUTO PLAY",12,8,270,24,16,C.cyan,Enum.Font.GothamBold)
        local note=label(panel,"1000 Studs | 30 Scans/s | Kamera-Lock | 2x Tempo",12,42,270,45,12,C.white)
        note.TextWrapped=true
        local status=label(panel,"Auto Play aus",12,0,270,35,12,C.muted)
        status.TextWrapped=true
        local count=label(panel,"Zielwechsel: 0 | Geschwindigkeit: normal",12,0,270,22,11,C.muted)
        count.TextWrapped=true
        local function releaseMove()
            if moveHeld and moveService and moveLast then
                pcall(function() moveService:SendTouchEvent(moveTouchId,Enum.UserInputState.End.Value,moveLast.X,moveLast.Y) end)
            end
            moveHeld=false; moveLast=nil
        end
        local function norm(value)
            return string.lower(tostring(value or "")):gsub("[%s_%-%p]","")
        end
        local function currentView()
            local camera=WS.CurrentCamera
            return camera and camera.ViewportSize or viewport()
        end
        local function menuClear()
            if GS.MenuIsOpen or UIS:GetFocusedTextBox() then return false end
            local ok,console=pcall(function() return game:GetService("StarterGui"):GetCore("DevConsoleVisible") end)
            return not (ok and console)
        end
        local function lockAllowed(obj)
            if not obj or not obj.Parent or not obj:IsA("GuiObject") or obj:IsDescendantOf(gui) then return false end
            if not obj:IsA("GuiButton") and not obj.Active then return false end
            local view=currentView()
            local size=obj.AbsoluteSize
            if size.X<12 or size.Y<12 or size.X>view.X*0.40 or size.Y>view.Y*0.50 then return false end
            local function forbidden(value)
                local text=norm(value)
                for _,word in ipairs({"shop","purchase","gamepass","robux","premium","buy","kaufen","upgrade","rewards","claim","settings","jump","teleport","rebirth","autoattack","autofarm"}) do
                    if text:find(word,1,true) then return true end
                end
                return false
            end
            local item=obj
            while item and item~=pg do
                if forbidden(item.Name) then return false end
                if item:IsA("GuiObject") then
                    if not item.Visible then return false end
                    if item:IsA("TextButton") and forbidden(item.Text) then return false end
                elseif item:IsA("ScreenGui") and not item.Enabled then return false end
                item=item.Parent
            end
            if item~=pg then return false end
            for _,child in ipairs(obj:GetDescendants()) do
                if (child:IsA("TextLabel") or child:IsA("TextButton")) and forbidden(child.Text) then return false end
            end
            return true
        end
        local function effectiveGui(o)
            local item=o
            while item and item~=pg do
                if item:IsA("GuiObject") then
                    if not item.Visible then return false end
                elseif item:IsA("ScreenGui") and not item.Enabled then return false end
                item=item.Parent
            end
            return item==pg
        end
        local function lockAt(p)
            local view=currentView()
            if p.X<view.X*0.55 or p.Y<view.Y*0.50 or p.X>=view.X or p.Y>=view.Y or not menuClear() then return nil end
            local ok,objects=pcall(function() return pg:GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not ok then return nil end
            for _,obj in ipairs(objects) do
                if effectiveGui(obj) then
                    if obj:IsDescendantOf(gui) then
                        if obj:IsDescendantOf(shell) or obj:IsA("GuiButton") or obj:IsA("TextBox") or obj.Active then return nil end
                    else
                        local item=obj
                        while item and item~=pg do
                            if item:IsA("GuiButton") then
                                if not item.Interactable then break end
                                return lockAllowed(item) and item or nil
                            elseif item:IsA("TextBox") then return nil
                            end
                            item=item.Parent
                        end
                    end
                end
            end
            return nil
        end
        local function joystickPoint(p)
            local view=currentView()
            return p.X>=0 and p.X<=view.X*0.44 and p.Y>=view.Y*0.42 and p.Y<=view.Y and menuClear()
        end
        local function namedJoystick(item)
            local n=norm(item.Name)
            return n:find("thumbstick",1,true)~=nil or n:find("joystick",1,true)~=nil
        end
        local function joystickSafe(p)
            if not joystickPoint(p) then return false,"Bereich / Menü" end
            local ok,objects=pcall(function() return pg:GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not ok then return false,"GUI-Abfrage fehlgeschlagen" end
            -- Ignore invisible entries and inactive decorations. Check the first
            -- actual interactive surface rather than unrelated entries behind it.
            for _,obj in ipairs(objects) do
                if effectiveGui(obj) then
                    if obj:IsDescendantOf(gui) then
                        if obj:IsDescendantOf(shell) or obj:IsA("GuiButton") or obj:IsA("TextBox") or obj.Active then
                            return false,"Hub-Steuerung: "..obj.Name
                        end
                    else
                        local item=obj
                        while item and item~=pg do
                            if item:IsA("GuiObject") then
                                local n=norm(item.Name)
                                if namedJoystick(item) then return true,"Joystick: "..item.Name end
                                if item:IsA("GuiButton") or item:IsA("TextBox") then
                                    if not item.Interactable then break end
                                    return false,"Taste: "..item:GetFullName()
                                end
                                if item.Active then
                                    if n:find("shop",1,true) or n:find("purchase",1,true) or n:find("robux",1,true) or n:find("claim",1,true) or n:find("buy",1,true) then
                                        return false,"Menü: "..item:GetFullName()
                                    end
                                    break
                                end
                            end
                            item=item.Parent
                        end
                    end
                end
            end
            return true
        end
        local function locateJoystick()
            local touch=pg:FindFirstChild("TouchGui")
            if not touch then return nil end
            local view=currentView()
            for _,o in ipairs(touch:GetDescendants()) do
                if o:IsA("GuiObject") and effectiveGui(o) and namedJoystick(o) then
                    local pos,size=o.AbsolutePosition,o.AbsoluteSize
                    if size.X>=24 and size.Y>=24 then
                        local p=pos+size*0.5
                        if joystickSafe(p) then
                            local radius=math.clamp(math.min(size.X,size.Y)*0.25,24,math.max(24,math.min(70,view.Y*0.18)))
                            return p,radius
                        end
                    end
                end
            end
            return nil
        end
        local function rootOf(model)
            if not model or not model:IsA("Model") or not model:IsDescendantOf(WS) then return nil end
            local h=model:FindFirstChildWhichIsA("Humanoid",true)
            if h and h.Health<=0 then return nil end
            local r=h and h.RootPart
            if not r then
                for _,name in ipairs({"HumanoidRootPart","RootPart","Root","Torso","UpperTorso","LowerTorso"}) do
                    local part=model:FindFirstChild(name,true)
                    if part and part:IsA("BasePart") then r=part; break end
                end
            end
            r=r or model.PrimaryPart
            if not r then
                local head=model:FindFirstChild("Head",true)
                if head and head:IsA("BasePart") then
                    local assembly=head.AssemblyRootPart
                    if assembly and assembly:IsDescendantOf(model) then r=assembly end
                end
            end
            if r and r:IsA("BasePart") and r:IsDescendantOf(model) then return r,h end
        end
        local function ownerOf(model)
            for _,key in ipairs({"UserId","OwnerUserId","PlayerUserId","OwnerId","PlayerId"}) do
                local value=tonumber(model:GetAttribute(key))
                if value and value>0 then return Players:GetPlayerByUserId(value) end
            end
            for _,key in ipairs({"Owner","Player","PlayerRef","CharacterOwner"}) do
                local v=model:FindFirstChild(key)
                if v and v:IsA("ObjectValue") and v.Value and v.Value:IsA("Player") then return v.Value end
            end
            return nil
        end
        local function ownedModel(model,p)
            if not model or not model:IsA("Model") then return false end
            if model==p.Character then return true end
            local direct=Players:GetPlayerFromCharacter(model)
            if direct then return direct==p end
            local owner=ownerOf(model)
            if owner then return owner==p end
            return model.Name==p.Name
        end
        local lastModelScan=0
        local function refreshModels()
            if os.clock()<lastModelScan then return end
            lastModelScan=os.clock()+1
            local byName={}
            for _,p in ipairs(Players:GetPlayers()) do byName[p.Name]=p end
            table.clear(modelCache)
            for _,m in ipairs(WS:GetDescendants()) do
                if m:IsA("Model") then
                    local p=ownerOf(m) or byName[m.Name]
                    if p and ownedModel(m,p) and rootOf(m) then
                        if not modelCache[p] then modelCache[p]=m
                        elseif modelCache[p]~=m and m:IsDescendantOf(modelCache[p]) then
                            -- Keep the outer verified player model.
                        elseif modelCache[p]:IsDescendantOf(m) then modelCache[p]=m end
                    end
                end
            end
        end
        local function customCharacter(p)
            -- Observed game-specific rig: Workspace.Characters.<Player.Name>.Torso.
            local folder=WS:FindFirstChild("Characters")
            local model=folder and folder:FindFirstChild(p.Name)
            if not model or not model:IsA("Model") or model.Parent~=folder or not ownedModel(model,p) then return nil end
            local torso=model:FindFirstChild("Torso")
            if not torso or not torso:IsA("BasePart") then return nil end
            local h=model:FindFirstChildWhichIsA("Humanoid",true)
            if h and h.Health<=0 then return nil end
            return model,torso,h
        end
        local function resolvePlayer(p)
            local custom,torso,customHumanoid=customCharacter(p)
            if custom then return custom,torso,customHumanoid end
            local c=p.Character
            local r,h=rootOf(c)
            if r then return c,r,h end
            if p==player then
                local camera=WS.CurrentCamera
                local item=camera and camera.CameraSubject
                while item and item~=WS do
                    if item:IsA("Model") and ownedModel(item,p) then
                        r,h=rootOf(item)
                        if r then return item,r,h end
                    end
                    item=item.Parent
                end
            end
            refreshModels()
            c=modelCache[p]
            if ownedModel(c,p) then
                r,h=rootOf(c)
                if r then return c,r,h end
            end
        end
        -- Auto Play: bounded native input, adaptive target scoring and observed progress.
        -- No direct remote calls, position writes, cooldown bypass or purchase actions.
        auto.icon=make("TextButton",safe,{
            Name="AutoPlayIcon",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-14,0.24,0),
            Size=UDim2.fromOffset(48,48),BackgroundColor3=C.card,BorderSizePixel=0,
            AutoButtonColor=false,Text="AP",TextSize=15,Font=Enum.Font.GothamBold,TextColor3=C.cyan,ZIndex=24
        })
        corner(auto.icon,24)
        auto.ring=stroke(auto.icon,C.muted,1.5)
        auto.hint=make("TextLabel",auto.icon,{
            AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,1,3),Size=UDim2.fromOffset(154,22),
            BackgroundColor3=C.bg,BackgroundTransparency=0.15,BorderSizePixel=0,Text="",
            TextColor3=C.white,TextSize=10,Font=Enum.Font.GothamMedium,Visible=false,ZIndex=25
        })
        corner(auto.hint,7)
        auto.paint=function()
            local on=auto.active or auto.pending
            auto.icon.Text=auto.pending and "..." or "AP"
            auto.icon.TextColor3=on and C.green or C.cyan
            auto.ring.Color=on and C.green or C.muted
            auto.icon.BackgroundColor3=on and Color3.fromRGB(25,65,57) or C.card
            if auto.btn then auto.btn.Text=auto.pending and "AP: LERNEN" or (on and "AUTO PLAY: AN" or "AUTO PLAY: AUS") end
            auto.hint.Visible=on
        end
        auto.report=function(short,detail)
            auto.hint.Text=short
            status.Text="Auto Play | "..detail
            count.Text=string.format("Zielwechsel: %d | Tempo: %s",auto.switches or 0,auto.speedStatus or "normal")
            local now=os.clock()
            if auto.lastState~=detail and (not auto.lastLog or now-auto.lastLog>=0.75) then
                auto.lastState=detail; auto.lastLog=now
                print("[INXV AUTOPLAY] "..detail)
            end
        end
        auto.releaseAttack=function()
            local p=auto.attackPoint
            auto.attackPoint=nil; auto.attackControl=nil
            if p and auto.input then
                pcall(function() auto.input:SendTouchEvent(987657,Enum.UserInputState.End.Value,p.X,p.Y) end)
            end
        end
        auto.restoreSpeed=function()
            local h=auto.speedHumanoid
            if h and h.Parent and auto.appliedSpeed and math.abs(h.WalkSpeed-auto.appliedSpeed)<0.01 then
                pcall(function() h.WalkSpeed=auto.originalSpeed end)
            end
            auto.speedHumanoid=nil; auto.originalSpeed=nil; auto.appliedSpeed=nil
            auto.speedStatus="normal"; auto.speedSample=nil; auto.speedMeasured=nil
        end
        auto.speed=function(h,r,now)
            if auto.speedHumanoid~=h then auto.restoreSpeed() end
            if h and h.Health>0 and not auto.speedHumanoid and h.WalkSpeed>0 then
                auto.speedHumanoid=h; auto.originalSpeed=h.WalkSpeed
                auto.appliedSpeed=h.WalkSpeed*auto.speedMultiplier
                local ok=pcall(function() h.WalkSpeed=auto.appliedSpeed end)
                print(string.format("[INXV AUTOPLAY] 2x WalkSpeed request: %.1f -> %.1f | %s",auto.originalSpeed,auto.appliedSpeed,tostring(ok)))
            end
            if not auto.speedSample then
                auto.speedSample={p=r.Position,t=now}
            elseif now-auto.speedSample.t>=0.5 then
                local d=r.Position-auto.speedSample.p
                auto.speedMeasured=Vector3.new(d.X,0,d.Z).Magnitude/(now-auto.speedSample.t)
                auto.speedSample={p=r.Position,t=now}
            end
            local speed=auto.speedMeasured and string.format("%.1f st/s",auto.speedMeasured) or "messe..."
            if not h then
                auto.speedStatus="Custom | "..speed
            elseif auto.appliedSpeed and math.abs(h.WalkSpeed-auto.appliedSpeed)<0.01 then
                auto.speedStatus="2x Soll | "..speed
            else
                auto.speedStatus="Spieltempo | "..speed
            end
        end
        auto.clearPath=function()
            auto.pathToken=(auto.pathToken or 0)+1
            auto.pathBusy=false; auto.pathPoints=nil; auto.pathIndex=nil
            auto.pathGoal=nil; auto.pathTime=nil
        end
        auto.stopMotion=function()
            releaseMove()
            auto.releaseAttack()
            auto.aim=nil; auto.aimError=nil; auto.aimSince=nil
            auto.walkSince=nil
            auto.walkPos=nil
            auto.clearPath()
        end
        runService:BindToRenderStep(aimBinding,Enum.RenderPriority.Camera.Value+1,function(dt)
            if not alive or dead or not auto.active or not auto.aim or not minimized then return end
            local camera=WS.CurrentCamera
            local part=auto.aim
            if not camera or not part.Parent or not menuClear() then return end
            local pos=camera.CFrame.Position
            local target=part.Position
            if (target-pos).Magnitude<0.1 then return end
            local desired=CFrame.lookAt(pos,target)
            camera.CFrame=camera.CFrame:Lerp(desired,1-math.exp(-35*math.min(dt,0.1)))
            auto.aimError=math.deg(math.acos(math.clamp(camera.CFrame.LookVector:Dot((target-pos).Unit),-1,1)))
        end)
        auto.control=function()
            if lockControl and lockOffset and currentView()==touchView and lockAllowed(lockControl) then return true end
            local gameGui=pg:FindFirstChild("Game")
            local touchGui=gameGui and gameGui:FindFirstChild("Touch")
            local attack=touchGui and touchGui:FindFirstChild("Attack")
            if not attack or not attack:IsA("GuiButton") or not lockAllowed(attack) then return false end
            lockControl=attack
            lockOffset=Vector2.new(0.5,0.5)
            touchView=currentView()
            return true
        end
        setAuto=function(v)
            auto.active=false; auto.pending=false
            auto.calibrationToken=auto.calibrationToken+1
            followLearnInput=nil; followLearnStart=nil; followLearnMax=0
            auto.stopMotion(); auto.restoreSpeed()
            auto.target=nil; auto.hp=nil; auto.engaged=nil; auto.lastState=nil; auto.lastLog=nil
            auto.chaseSince=nil; auto.bestDistance=nil
            if not v then
                auto.paint(); status.Text="Auto Play aus"; return
            end
            if v and (not followOrigin or currentView()~=followView) then
                local point,rad=locateJoystick()
                if point then
                    followOrigin=point; followRadius=rad; followView=currentView()
                    print("[INXV AUTOPLAY] Standard-Joystick automatisch erkannt")
                end
            end
            if not auto.control() then
                auto.pending="attack"
                auto.paint()
                if not minimized then toggleMin() end
                auto.report("Angriff antippen","Einmal die echte Angriffstaste unten rechts antippen.")
            elseif not followOrigin or currentView()~=followView then
                followOrigin=nil; followView=nil; followRadius=nil
                auto.pending="joystick"
                auto.paint()
                if not minimized then toggleMin() end
                auto.report("Joystick ziehen","Auf freier Fläche links unten ziehen, nicht auf einer Menü-Taste.")
            else
                auto.active=true
                auto.tries=0; auto.changes=0; auto.switches=0; auto.blocked={}
                auto.nextScan=0; auto.nextAttack=0; auto.nextRoster=0
                auto.retreatUntil=0; auto.lastProgress=os.clock()
                auto.strafeSide=1; auto.nextStrafe=0
                auto.paint()
                if not minimized then toggleMin() end
                auto.report("Suche...","Aktiv | normale Spielsteuerung")
            end
            if auto.pending then
                local token=auto.calibrationToken
                task.delay(20,function()
                    if alive and not dead and auto.pending and token==auto.calibrationToken then
                        local stage=tostring(auto.pending)
                        setAuto(false)
                        status.Text="Kalibrierung abgelaufen | Auto Play erneut starten."
                        warn("[INXV AUTOPLAY] Kalibrierung abgelaufen: "..stage)
                    end
                end)
            end
        end
        bind(UIS.TouchTap,function(points)
            if not alive or dead or auto.pending~="attack" or #points~=1 or not minimized then return end
            local p=points[1]
            local obj=lockAt(p)
            if not obj or not obj:IsA("GuiButton") then return end
            local pos,size=obj.AbsolutePosition,obj.AbsoluteSize
            lockControl=obj
            lockOffset=Vector2.new(math.clamp((p.X-pos.X)/size.X,0.1,0.9),math.clamp((p.Y-pos.Y)/size.Y,0.1,0.9))
            touchView=currentView()
            print("[INXV AUTOPLAY] Angriffstaste gelernt: "..obj:GetFullName())
            setAuto(true)
        end,pageConnections)
        bind(UIS.TouchStarted,function(input)
            if not alive or dead or auto.pending~="joystick" or followLearnInput or not minimized then return end
            local p=Vector2.new(input.Position.X,input.Position.Y)
            local valid,why=joystickSafe(p)
            if not valid then
                if joystickPoint(p) then
                    auto.hint.Text="Freie Fläche links ziehen"
                    print(string.format("[INXV AUTOPLAY] Joystick blockiert: %s | X %.0f Y %.0f",tostring(why),p.X,p.Y))
                end
                return
            end
            followLearnInput=input; followLearnStart=p; followLearnMax=0
            print(string.format("[INXV AUTOPLAY] Joystick Touch erkannt: %.0f, %.0f",p.X,p.Y))
        end,pageConnections)
        bind(UIS.TouchMoved,function(input)
            if auto.pending~="joystick" or input~=followLearnInput or not followLearnStart then return end
            local p=Vector2.new(input.Position.X,input.Position.Y)
            followLearnMax=math.max(followLearnMax,(p-followLearnStart).Magnitude)
        end,pageConnections)
        bind(UIS.TouchEnded,function(input)
            if auto.pending~="joystick" or input~=followLearnInput or not followLearnStart then return end
            local p=Vector2.new(input.Position.X,input.Position.Y)
            local distance=math.max(followLearnMax,(p-followLearnStart).Magnitude)
            local origin=followLearnStart
            followLearnInput=nil; followLearnStart=nil; followLearnMax=0
            if distance<10 then
                print(string.format("[INXV AUTOPLAY] Joystick Weg zu kurz: %.1f px",distance))
                return
            end
            followOrigin=origin; followView=currentView()
            followRadius=math.clamp(distance,24,math.max(24,math.min(70,followView.Y*0.18)))
            print(string.format("[INXV AUTOPLAY] Joystick gelernt: %.0f, %.0f | Weg %.1f",origin.X,origin.Y,distance))
            setAuto(true)
        end,pageConnections)
        auto.btn=ctx.button(panel,"AUTO PLAY: AUS",12,0,128,30,function() setAuto(not (auto.active or auto.pending)) end,pageConnections,C.card,C.cyan)
        auto.btn.TextSize=10
        bind(auto.icon.Activated,function() if alive and not dead then setAuto(not (auto.active or auto.pending)) end end,pageConnections)
        bind(UIS.WindowFocusReleased,function() if auto.active or auto.pending then setAuto(false) end end,pageConnections)
        auto.health=function(h)
            if h and h.MaxHealth>0 then return h.Health/h.MaxHealth end
            return nil
        end
        auto.pick=function(c,r)
            local best,bestDistance=nil,auto.range
            local now=os.clock()
            -- Resolve rigs at 4 Hz, read their live positions at up to 30 Hz.
            if not auto.roster or now>=(auto.nextRoster or 0) then
                auto.nextRoster=now+0.25
                auto.roster={}
                for _,p in ipairs(Players:GetPlayers()) do
                    if p~=player then
                        local model,tr,h=resolvePlayer(p)
                        if model and tr and model~=c then
                            auto.roster[#auto.roster+1]={player=p,model=model,root=tr,h=h}
                        end
                    end
                end
            end
            for _,t in ipairs(auto.roster) do
                if t.player.Parent==Players and t.root.Parent and t.model:IsDescendantOf(WS)
                    and (not t.h or t.h.Health>0) and not t.model:FindFirstChildOfClass("ForceField")
                    and (auto.blocked[t.player] or 0)<=now then
                    local offset=t.root.Position-r.Position
                    local d=offset.Magnitude
                    if d>0.1 and d<bestDistance then bestDistance=d; best=t end
                end
            end
            return best
        end
        auto.route=function(c,r,t,now)
            local goal=t.root.Position
            if not auto.pathBusy and (not auto.pathGoal or (goal-auto.pathGoal).Magnitude>10 or now-(auto.pathTime or 0)>1.5) then
                auto.pathToken=(auto.pathToken or 0)+1
                local token=auto.pathToken
                auto.pathBusy=true; auto.pathGoal=goal; auto.pathTime=now
                local origin=r.Position
                local model=t.model
                task.spawn(function()
                    local ok,points=pcall(function()
                        local path=PF:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=false,WaypointSpacing=4})
                        path:ComputeAsync(origin,goal)
                        if path.Status==Enum.PathStatus.Success then return path:GetWaypoints() end
                    end)
                    if not alive or dead or not auto.active or token~=auto.pathToken then return end
                    auto.pathBusy=false
                    if not auto.target or auto.target.model~=model then return end
                    auto.pathPoints=ok and points or nil
                    auto.pathIndex=2
                end)
            end
            if auto.pathPoints then
                local w=auto.pathPoints[auto.pathIndex]
                while w and (w.Position-r.Position).Magnitude<3 do
                    auto.pathIndex=auto.pathIndex+1; w=auto.pathPoints[auto.pathIndex]
                end
                if w then return w.Position-r.Position end
            end
            return goal-r.Position
        end
        auto.holdAttack=function(now)
            if not auto.control() then auto.releaseAttack(); return false end
            local pos,size=lockControl.AbsolutePosition,lockControl.AbsoluteSize
            local p=pos+Vector2.new(size.X*lockOffset.X,size.Y*lockOffset.Y)
            if lockAt(p)~=lockControl then auto.releaseAttack(); return false end
            if auto.attackPoint then
                if auto.attackControl==lockControl and (p-auto.attackPoint).Magnitude<8 then return true end
                auto.releaseAttack(); auto.nextAttack=now+0.12
                return false
            end
            if now<auto.nextAttack then return false end
            auto.input=auto.input or game:GetService("VirtualInputManager")
            auto.attackPoint=p; auto.attackControl=lockControl
            auto.input:SendTouchEvent(987657,Enum.UserInputState.Begin.Value,p.X,p.Y)
            auto.tries=auto.tries+1
            return true
        end
        auto.skip=function(reason)
            if auto.target then auto.blocked[auto.target.player]=os.clock()+0.75 end
            auto.target=nil; auto.hp=nil; auto.engaged=nil; auto.nextScan=0
            auto.chaseSince=nil; auto.bestDistance=nil
            auto.stopMotion()
            auto.report("Zielwechsel",reason)
        end
        auto.walk=function(c,r,model,delta)
            local flat=Vector3.new(delta.X,0,delta.Z)
            if flat.Magnitude<0.7 then releaseMove(); auto.walkSince=nil; return true end
            local camera=WS.CurrentCamera
            local clearOrigin,why=joystickSafe(followOrigin)
            if not camera or not clearOrigin then
                releaseMove()
                if not clearOrigin then auto.report("Joystick blockiert",tostring(why)) end
                return false
            end
            local f=camera.CFrame.LookVector
            f=Vector3.new(f.X,0,f.Z)
            if f.Magnitude<0.01 then releaseMove(); return false end
            f=f.Unit
            local right=Vector3.new(-f.Z,0,f.X)
            local dir=flat.Unit
            local ray=RaycastParams.new()
            ray.FilterType=Enum.RaycastFilterType.Exclude
            ray.FilterDescendantsInstances={c,model}
            ray.RespectCanCollide=true
            local checkDistance=math.min(4,flat.Magnitude)
            local ground=WS:Raycast(r.Position,Vector3.new(0,-7,0),ray)
            local function clear(d)
                if WS:Raycast(r.Position,d*checkDistance,ray) then return false end
                if ground and not WS:Raycast(r.Position+d*checkDistance,Vector3.new(0,-9,0),ray) then return false end
                return true
            end
            if not clear(dir) then
                local side=Vector3.new(-dir.Z,0,dir.X)
                local left=(dir*0.55+side*0.84).Unit
                local rightDir=(dir*0.55-side*0.84).Unit
                if clear(left) then dir=left elseif clear(rightDir) then dir=rightDir else releaseMove(); return false end
            end
            local strength=math.clamp(flat.Magnitude/3,0.4,1)
            local point=followOrigin+Vector2.new(dir:Dot(right),-dir:Dot(f))*followRadius*strength
            point=Vector2.new(math.clamp(point.X,1,followView.X*0.44),math.clamp(point.Y,followView.Y*0.42,followView.Y-2))
            moveService=moveService or game:GetService("VirtualInputManager")
            if not moveHeld then
                moveService:SendTouchEvent(moveTouchId,Enum.UserInputState.Begin.Value,followOrigin.X,followOrigin.Y)
                moveHeld=true; moveLast=followOrigin
                auto.walkSince=os.clock(); auto.walkPos=r.Position
            end
            if (point-moveLast).Magnitude>1 then
                moveService:SendTouchEvent(moveTouchId,Enum.UserInputState.Change.Value,point.X,point.Y)
                moveLast=point
            end
            if not auto.walkPos or (r.Position-auto.walkPos).Magnitude>=0.65 then
                auto.walkPos=r.Position; auto.walkSince=os.clock()
            elseif auto.walkSince and os.clock()-auto.walkSince>1.8 then
                releaseMove(); return false
            end
            return true
        end
        auto.step=function()
            local now=os.clock()
            if not minimized or not menuClear() then
                auto.stopMotion(); auto.restoreSpeed(); auto.engaged=nil; auto.chaseSince=nil; auto.bestDistance=nil
                auto.report("Pause","Menü geöffnet"); return
            end
            if not followOrigin or currentView()~=followView then setAuto(false); status.Text="Auto Play: Joystick neu lernen."; return end
            local gameGui=pg:FindFirstChild("Game")
            local play=gameGui and gameGui:FindFirstChild("PlayButton")
            if play and play:IsA("GuiObject") and effectiveGui(play) and play.AbsoluteSize.X>1 and play.AbsoluteSize.Y>1 then
                auto.stopMotion(); auto.restoreSpeed(); auto.target=nil; auto.nextScan=0
                auto.report("Warte auf PLAY","PLAY-Menü sichtbar"); return
            end
            local c,r,h=resolvePlayer(player)
            if not c or not r or (h and h.Health<=0) then
                auto.stopMotion(); auto.restoreSpeed(); auto.target=nil; auto.hp=nil; auto.engaged=nil; auto.nextScan=0
                auto.report("Respawn","Warte auf Spielfigur"); return
            end
            if auto.char~=c then
                auto.stopMotion(); auto.restoreSpeed()
                auto.char=c; auto.target=nil; auto.hp=nil; auto.engaged=nil; auto.nextScan=0; auto.nextRoster=0
            end
            local t=auto.target
            if now>=auto.nextScan or (t and not t.root.Parent) then
                auto.nextScan=now+auto.scanInterval
                local picked=auto.pick(c,r)
                if (t and not picked) or (picked and (not t or picked.player~=t.player or picked.model~=t.model)) then
                    auto.releaseAttack()
                    auto.clearPath()
                    auto.aimError=nil; auto.aimSince=now
                    auto.nextAttack=now+0.08
                    auto.hp=picked and picked.h and picked.h.Health or nil
                    auto.engaged=nil; auto.chaseSince=nil; auto.bestDistance=nil
                    auto.lastProgress=now
                    auto.switches=(auto.switches or 0)+1
                    if picked then print("[INXV AUTOPLAY] Nächstes Ziel: "..picked.player.Name) end
                end
                auto.target=picked; t=picked
            end
            if not t or not t.root.Parent or (t.h and t.h.Health<=0) then
                auto.stopMotion(); auto.restoreSpeed(); auto.target=nil; auto.engaged=nil
                auto.report("Suche...","Kein Gegner innerhalb 1000 Studs"); return
            end
            auto.aim=t.root
            auto.speed(h or (player.Character and player.Character:FindFirstChildOfClass("Humanoid")),r,now)
            local offset=t.root.Position-r.Position
            local d=offset.Magnitude
            local flat=Vector3.new(offset.X,0,offset.Z)
            local hp=t.h and t.h.Health or nil
            if hp and auto.hp and hp<auto.hp then
                auto.changes=auto.changes+1; auto.lastProgress=now
            end
            auto.hp=hp
            local own=auto.health(h)
            if own and own<=0.28 and now>=auto.retreatUntil then auto.retreatUntil=now+1.5 end
            if now<auto.retreatUntil then
                auto.releaseAttack(); auto.engaged=nil
                if flat.Magnitude>0.1 then auto.walk(c,r,t.model,-flat.Unit*6) else releaseMove() end
                auto.report("Rückzug","Wenig Leben | Abstand gewinnen"); return
            end
            local ray=RaycastParams.new()
            ray.FilterType=Enum.RaycastFilterType.Exclude
            ray.FilterDescendantsInstances={c,t.model}
            ray.RespectCanCollide=true
            local lineClear=not WS:Raycast(r.Position,offset,ray)
            local aligned=auto.aimError and auto.aimError<=12
            local held=false
            if d<=auto.lockRange and lineClear and aligned then
                held=auto.holdAttack(now)
            else
                auto.releaseAttack()
            end
            if d>auto.reach or math.abs(offset.Y)>3 or not lineClear then
                auto.engaged=nil
                if not auto.bestDistance or d<auto.bestDistance-0.8 then
                    auto.bestDistance=d; auto.chaseSince=now
                end
                local delta=lineClear and offset or auto.route(c,r,t,now)
                if flat.Magnitude<0.7 or (auto.chaseSince and now-auto.chaseSince>7) then
                    auto.skip("Ziel ohne Lauf-Fortschritt"); return
                end
                if not auto.walk(c,r,t.model,delta) then
                    releaseMove()
                    auto.report("Wegplanung","Weg blockiert | neue Route")
                    auto.route(c,r,t,now)
                    return
                end
                auto.report("Verfolgt "..t.player.Name,string.format("Verfolgen | %.1f Studs | %s",d,held and "Angriff hält" or "Kamera-Lock")); return
            end
            auto.chaseSince=nil; auto.bestDistance=nil
            releaseMove(); auto.walkSince=nil; auto.walkPos=nil
            if not aligned then
                auto.engaged=nil
                auto.report("Anvisieren "..t.player.Name,"Warte auf Kameraausrichtung"); return
            end
            if not held then
                auto.engaged=nil
                auto.report("Angriff wartet","Angriffstaste verdeckt oder nicht sichtbar"); return
            end
            if not auto.engaged then auto.engaged=now; auto.lastProgress=now end
            -- Do not zig-zag out of attack range. First establish a held attack.
            auto.report("Angriff "..t.player.Name,"Kamera-Lock | Angriff gehalten")
        end
        auto.paint()
        local reset=ctx.button(panel,"Steuerung neu lernen",12,0,130,38,function()
            setAuto(false)
            lockControl=nil; lockOffset=nil; touchView=nil
            followOrigin=nil; followView=nil; followRadius=nil
            status.Text="Kalibrierung zurückgesetzt | Auto Play starten."
        end,pageConnections,C.card)
        reset.TextSize=11
        local back=ctx.button(panel,"Bibliothek",12,0,130,38,renderHub,pageConnections,C.card)
        back.TextSize=12
        layoutPage=function(wide,w,h)
            rect(panel,0,0,w,h)
            rect(heading,12,4,w-24,28)
            rect(note,12,34,w-24,wide and 30 or 54)
            local y=wide and 70 or 102
            rect(auto.btn,12,y,w-24,48)
            rect(status,12,y+54,w-24,36)
            rect(count,12,y+91,w-24,26)
            local half=(w-32)/2
            rect(reset,12,h-43,half,37)
            rect(back,20+half,h-43,half,37)
            auto.btn.TextSize=14
        end
        fit()
        local worker=task.spawn(function()
            while alive and not dead do
                local started=os.clock()
                if auto.active then
                    local ok,err=pcall(auto.step)
                    if not ok and alive and not dead then
                        setAuto(false)
                        status.Text="Auto Play Fehler | Log prüfen"
                        warn("[INXV AUTOPLAY] "..tostring(err))
                    end
                end
                if auto.active then runService.Heartbeat:Wait() else task.wait(0.1) end
            end
        end)
        return function()
            alive=false; auto.active=false; auto.pending=false
            auto.calibrationToken=auto.calibrationToken+1
            auto.stopMotion(); auto.restoreSpeed()
            runService:UnbindFromRenderStep(aimBinding)
            if auto.icon.Parent then auto.icon:Destroy() end
            pcall(task.cancel,worker)
        end
    end
}
table.insert(modules,upgradeKill)
local horse={
    id="steal-wild-horse",title="Steal a Wild Horse",description="Startpunkt / Speed / Fly",icon="H",
    places={[108882317917336]=true},universe=10768532216,
    build=function(ctx)
        local body=ctx.body
        local alive=true
        local busy=false
        local selected=nil
        local ownPage=true
        local savedStart=nil
        local speedValue=32
        local speedEnabled=false
        local tripleSpeed=false
        local speedRecord=nil
        local function character()
            local c=player.Character
            local h=c and c:FindFirstChildOfClass("Humanoid")
            local r=c and c:FindFirstChild("HumanoidRootPart")
            if c and h and h.Health>0 and r and r:IsA("BasePart") then return c,h,r end
        end
        local initial=character()
        if initial then savedStart=initial:GetPivot() end
        local function restoreSpeed()
            if speedRecord then
                local rec=speedRecord
                speedRecord=nil
                pcall(function()
                    if rec.object.Parent and rec.object[rec.property]==rec.applied then
                        rec.object[rec.property]=rec.original
                    end
                end)
            end
        end
        local function speedTarget()
            local c,h=character()
            if not c then return nil end
            local seat=h.SeatPart
            if seat then
                if seat:IsA("VehicleSeat") and seat.Occupant==h then return seat,"MaxSpeed" end
                return nil
            end
            return h,"WalkSpeed"
        end
        local own=section(body)
        local ownTitle=label(own,"INXV / MOVEMENT",12,4,270,24,13,C.cyan,Enum.Font.GothamBold)
        local pointStatus=label(own,savedStart and "Startpunkt gespeichert (Öffnungsposition)" or "Noch kein Startpunkt gespeichert",12,30,270,20,11,C.muted)
        local movementStatus=label(own,"Bereit",12,0,270,24,11,C.cyan)
        movementStatus.TextWrapped=true
        local speedLabel=label(own,"Speed: 32",12,0,270,26,18,C.white,Enum.Font.GothamBold)
        speedLabel.TextXAlignment=Enum.TextXAlignment.Center
        local speedBtn,tripleBtn
        local flying=false
        local function applySpeed(force)
            if not speedEnabled then return end
            local object,property=speedTarget()
            if speedRecord and (speedRecord.object~=object or speedRecord.property~=property) then restoreSpeed() end
            if not object then
                movementStatus.Text="Speed an | warte auf unterstützten Controller."
                return
            end
            local current=object[property]
            if type(current)~="number" or current~=current or current==math.huge then
                movementStatus.Text="Speed: Ausgangswert ungültig."
                return
            end
            local rec=speedRecord
            if rec and rec.suspended and not force then return end
            if rec and not force and math.abs(current-rec.applied)>0.01 then
                rec.suspended=true
                movementStatus.Text="Speed an | Spiel hat Tempo zurückgesetzt."
                warn("[Inxv] Horse speed reset detected; no further writes for this controller.")
                return
            end
            if not rec or force then
                local original=rec and not rec.suspended and rec.original or current
                local target=tripleSpeed and original*3 or speedValue
                if type(target)~="number" or target~=target or target<=0 or target==math.huge then
                    movementStatus.Text="Speed: Ausgangswert ungültig."
                    return
                end
                rec={object=object,property=property,original=original,applied=current,
                    target=target,step=0,from=current,nextStep=os.clock(),suspended=false}
                speedRecord=rec
            end
            if rec.step>=6 or os.clock()<rec.nextStep then return end
            local nextStep=rec.step+1
            local nextValue=rec.from+(rec.target-rec.from)*(nextStep/6)
            local ok=pcall(function() object[property]=nextValue end)
            if not ok then
                rec.suspended=true
                movementStatus.Text="Speed an | Änderung nicht verfügbar."
                return
            end
            rec.applied=nextValue
            rec.step=nextStep
            rec.nextStep=os.clock()+0.30
            movementStatus.Text=(tripleSpeed and "x3 | " or "")..
                (property=="MaxSpeed" and "Pferd" or "Laufen")..": "..
                string.format("%.1f",nextValue)..(nextStep<6 and " / Aufbau" or "")
        end
        local function setSpeed(v,triple)
            if v and flying then movementStatus.Text="Fly zuerst ausschalten."; return end
            speedEnabled=v
            tripleSpeed=v and triple==true
            if v then applySpeed(true) else restoreSpeed(); movementStatus.Text="Normale Geschwindigkeit wiederhergestellt." end
            local manual=v and not tripleSpeed
            speedBtn.Text=manual and "SPEED: AN" or "SPEED: AUS"
            speedBtn.TextColor3=manual and C.green or C.white
            tripleBtn.Text=tripleSpeed and "SPEED x3: AN" or "SPEED x3: AUS"
            tripleBtn.TextColor3=tripleSpeed and C.green or C.white
        end
        local function adjustSpeed(delta)
            speedValue=math.clamp(speedValue+delta,16,100)
            speedLabel.Text="Speed: "..speedValue
            if speedEnabled and not tripleSpeed then applySpeed(true) end
        end
        local saveBtn=ctx.button(own,"Startpunkt speichern",0,0,100,44,function()
            local c,h=character()
            if not c then movementStatus.Text="Charakter nicht verfügbar."; return end
            if h.SeatPart then movementStatus.Text="Zum Speichern bitte absteigen."; return end
            savedStart=c:GetPivot()
            pointStatus.Text="Startpunkt gespeichert"
            movementStatus.Text="Position erfolgreich gespeichert."
        end,pageConnections,C.card)
        local tpBtn=ctx.button(own,"TP zum Start",0,0,100,44,function()
            if flying then movementStatus.Text="Fly zuerst ausschalten."; return end
            if not savedStart then movementStatus.Text="Zuerst Startpunkt speichern."; return end
            local c,h=character()
            if not c then movementStatus.Text="Charakter nicht verfügbar."; return end
            if h.SeatPart then movementStatus.Text="Zum Teleport bitte absteigen."; return end
            local destination=savedStart
            local ok=pcall(function() c:PivotTo(destination) end)
            if not ok then movementStatus.Text="Teleport fehlgeschlagen."; return end
            movementStatus.Text="Teleport angefragt ..."
            task.delay(0.7,function()
                if not alive or dead or player.Character~=c then return end
                local d=(c:GetPivot().Position-destination.Position).Magnitude
                movementStatus.Text=d<=8 and "Am Startpunkt angekommen." or "Position nicht bestätigt."
            end)
        end,pageConnections,C.purple,C.bg)
        local minus=ctx.button(own,"− 5",0,0,60,44,function() adjustSpeed(-5) end,pageConnections,C.card)
        local plus=ctx.button(own,"+ 5",0,0,60,44,function() adjustSpeed(5) end,pageConnections,C.card)
        speedBtn=ctx.button(own,"SPEED: AUS",0,0,120,44,function()
            setSpeed(not (speedEnabled and not tripleSpeed),false)
        end,pageConnections,C.card)
        tripleBtn=ctx.button(own,"SPEED x3: AUS",0,0,120,44,function()
            setSpeed(not (speedEnabled and tripleSpeed),true)
        end,pageConnections,C.card)
        local resetBtn=ctx.button(own,"Speed Reset",0,0,100,44,function()
            setSpeed(false); speedValue=32; speedLabel.Text="Speed: 32"
        end,pageConnections,C.card)
        -- Independent screen controls, visible even when the main window is minimized.
        local flySpeed=50
        local noclip=true
        local flight=nil
        local controls=nil
        local upHeld,downHeld=nil,nil
        local RS=game:GetService("RunService")
        task.spawn(function()
            local ps=player:FindFirstChild("PlayerScripts")
            local pm=ps and ps:FindFirstChild("PlayerModule")
            if pm then
                local ok,result=pcall(function() return require(pm):GetControls() end)
                if ok and alive then controls=result end
            end
        end)
        local flyHUD=make("Frame",safe,{
            Name="FlyControls",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.43,0),
            Size=UDim2.fromOffset(126,46),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=20
        })
        local flyScale=make("UIScale",flyHUD,{Scale=1})
        local flyPanel=make("Frame",flyHUD,{Position=UDim2.fromOffset(0,50),Size=UDim2.fromOffset(126,206),
            BackgroundColor3=C.bg,BorderSizePixel=0,Visible=false,ZIndex=21})
        corner(flyPanel,13); stroke(flyPanel)
        local flyBtn,clipBtn,flyNav
        local flyValue=label(flyPanel,"FLY SPEED: 50",6,4,114,22,12,C.white,Enum.Font.GothamBold)
        flyValue.TextXAlignment=Enum.TextXAlignment.Center
        local function updateFlyUI()
            if not alive or not flyHUD.Parent then return end
            flyBtn.Text=flying and "FLY: AN" or "FLY: AUS"
            flyBtn.TextColor3=flying and C.green or C.white
            if flyNav then
                flyNav.Text=flying and "FLY: AN" or "Fly"
                flyNav.TextColor3=flying and C.green or C.white
            end
            flyPanel.Visible=flying
            clipBtn.Text=noclip and "NOCLIP: AN" or "NOCLIP: AUS"
            clipBtn.TextColor3=noclip and C.green or C.white
            flyValue.Text="FLY SPEED: "..flySpeed
            flyHUD.Size=UDim2.fromOffset(126,flying and 256 or 46)
            local view=viewport()
            flyScale.Scale=math.clamp(math.min(1,(view.Y-30)/(flying and 256 or 46)),0.5,1)
        end
        local function restoreCollisions(rec)
            for part,original in pairs(rec.collisions) do
                pcall(function() if part.Parent and not part.CanCollide then part.CanCollide=original end end)
            end
            table.clear(rec.collisions)
        end
        local function stopFly(reason)
            flying=false; upHeld=nil; downHeld=nil
            local rec=flight
            flight=nil
            if rec then
                if rec.velocity then pcall(function() rec.velocity:Destroy() end) end
                if rec.orientation then pcall(function() rec.orientation:Destroy() end) end
                if rec.attachment then pcall(function() rec.attachment:Destroy() end) end
                restoreCollisions(rec)
                pcall(function()
                    if rec.humanoid.Parent then
                        if rec.humanoid.PlatformStand then rec.humanoid.PlatformStand=rec.platform end
                        if not rec.humanoid.AutoRotate then rec.humanoid.AutoRotate=rec.autoRotate end
                    end
                end)
                pcall(function()
                    if rec.root.Parent then rec.root.AssemblyLinearVelocity=Vector3.zero end
                end)
            end
            updateFlyUI()
            if alive and reason then movementStatus.Text=reason end
        end
        local function startFly()
            if flying or dead or not alive then return end
            local c,h,r=character()
            if not c then movementStatus.Text="Charakter nicht verfügbar."; return end
            if h.SeatPart then movementStatus.Text="Zum Fliegen bitte absteigen."; return end
            if speedEnabled then setSpeed(false) end
            local rec={character=c,humanoid=h,root=r,platform=h.PlatformStand,autoRotate=h.AutoRotate,collisions={},command=Vector3.zero,lastPosition=r.Position,lastVelocity=r.AssemblyLinearVelocity,blockedTime=0,flightAge=0}
            flight=rec
            local ok,err=pcall(function()
                rec.attachment=make("Attachment",r,{Name="InxvFlyAttachment"})
                rec.velocity=make("LinearVelocity",r,{
                    Name="InxvFlyVelocity",Attachment0=rec.attachment,RelativeTo=Enum.ActuatorRelativeTo.World,
                    VelocityConstraintMode=Enum.VelocityConstraintMode.Vector,VectorVelocity=Vector3.zero,
                    ForceLimitsEnabled=true,ForceLimitMode=Enum.ForceLimitMode.Magnitude,
                    MaxForce=math.max(1,r.AssemblyMass)*(WS.Gravity+140),Enabled=true
                })
                local facing=r.CFrame.LookVector
                facing=Vector3.new(facing.X,0,facing.Z)
                if facing.Magnitude<0.001 then facing=Vector3.new(0,0,-1) end
                rec.orientation=make("AlignOrientation",r,{
                    Name="InxvFlyOrientation",Attachment0=rec.attachment,
                    Mode=Enum.OrientationAlignmentMode.OneAttachment,
                    RigidityEnabled=false,Responsiveness=18,MaxAngularVelocity=8,
                    MaxTorque=math.max(1,r.AssemblyMass)*4000,
                    CFrame=CFrame.lookAt(Vector3.zero,facing.Unit),Enabled=true
                })
                h.AutoRotate=false
                h.PlatformStand=true
            end)
            if not ok then
                stopFly("Fly konnte nicht gestartet werden.")
                warn("[Inxv] Fly: "..tostring(err)); return
            end
            flying=true
            movementStatus.Text="Fly aktiv | Joystick + Hoch/Runter"
            updateFlyUI()
            if not minimized then toggleMin() end
        end
        local function toggleFly()
            if flying then stopFly("Fly ausgeschaltet.") else startFly() end
        end
        flyBtn=ctx.button(flyHUD,"FLY: AUS",0,0,126,46,toggleFly,pageConnections,C.purple,C.white)
        flyBtn.ZIndex=22
        local function adjustFly(delta)
            flySpeed=math.clamp(flySpeed+delta,10,200)
            updateFlyUI()
        end
        local fminus=ctx.button(flyPanel,"− 10",6,29,54,36,function() adjustFly(-10) end,pageConnections,C.card)
        local fplus=ctx.button(flyPanel,"+ 10",66,29,54,36,function() adjustFly(10) end,pageConnections,C.card)
        local up=ctx.button(flyPanel,"▲ HOCH",6,71,114,40,function() end,pageConnections,C.card)
        local down=ctx.button(flyPanel,"▼ RUNTER",6,117,114,40,function() end,pageConnections,C.card)
        clipBtn=ctx.button(flyPanel,"NOCLIP: AN",6,163,114,36,function()
            noclip=not noclip
            if flight and not noclip then restoreCollisions(flight) end
            updateFlyUI()
        end,pageConnections,C.card)
        for _,obj in ipairs({flyValue,fminus,fplus,up,down,clipBtn}) do obj.ZIndex=22 end
        clipBtn.TextSize=12
        local function isPress(input)
            return input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1
        end
        bind(up.InputBegan,function(input) if flying and isPress(input) then upHeld=input end end,pageConnections)
        bind(down.InputBegan,function(input) if flying and isPress(input) then downHeld=input end end,pageConnections)
        bind(UIS.InputEnded,function(input)
            if input==upHeld then upHeld=nil end
            if input==downHeld then downHeld=nil end
        end,pageConnections)
        bind(UIS.WindowFocusReleased,function() upHeld=nil; downHeld=nil end,pageConnections)
        bind(RS.PreSimulation,function(delta)
            if not flying or not flight or not alive or dead then return end
            local rec=flight
            local c,h,r=character()
            if c~=rec.character or h~=rec.humanoid or r~=rec.root or h.SeatPart then
                stopFly("Fly beendet | Charakterwechsel oder Sitz."); return
            end
            local ok,err=pcall(function()
                if not rec.velocity.Parent or not rec.orientation.Parent or not h.PlatformStand then
                    stopFly("Fly beendet | Spielcontroller hat den Zustand geändert."); return
                end
                local dt=math.clamp(tonumber(delta) or 1/60,0.001,0.25)
                rec.flightAge=rec.flightAge+dt
                local pos,actual=r.Position,r.AssemblyLinearVelocity
                local expected=rec.lastVelocity*dt
                local discrepancy=(pos-rec.lastPosition-expected).Magnitude
                local limit=math.max(10,math.max(flySpeed,actual.Magnitude,rec.lastVelocity.Magnitude)*dt*2+4)
                if rec.flightAge>0.15 and discrepancy>limit then
                    warn("[Inxv] Fly stopped: unexpected position jump ("..string.format("%.1f",discrepancy)..")")
                    stopFly("Fly beendet | Positionssprung erkannt."); return
                end
                rec.lastPosition=pos; rec.lastVelocity=actual
                if noclip and rec.flightAge>0.5 and rec.command.Magnitude>12 and actual:Dot(rec.command.Unit)<rec.command.Magnitude*0.25 then
                    rec.blockedTime=rec.blockedTime+dt
                else
                    rec.blockedTime=0
                end
                if rec.blockedTime>0.65 then
                    warn("[Inxv] Fly stopped: motion blocked or corrected.")
                    stopFly("Fly beendet | Bewegung blockiert."); return
                end
                if noclip then
                    for _,part in ipairs(c:GetDescendants()) do
                        if part:IsA("BasePart") and part.CanCollide then
                            if rec.collisions[part]==nil then rec.collisions[part]=true end
                            part.CanCollide=false
                        end
                    end
                end
                local camera=WS.CurrentCamera
                local direction=Vector3.zero
                if camera then
                    local cf=camera.CFrame
                    local right=Vector3.new(cf.RightVector.X,0,cf.RightVector.Z)
                    if right.Magnitude<0.001 then right=Vector3.xAxis else right=right.Unit end
                    local forward=Vector3.yAxis:Cross(right)
                    local raw
                    if controls then
                        local got,value=pcall(function() return controls:GetMoveVector() end)
                        if got and typeof(value)=="Vector3" then raw=value end
                    end
                    if raw then
                        direction=right*raw.X+cf.LookVector*(-raw.Z)
                    else
                        local move=h.MoveDirection
                        direction=right*move:Dot(right)+cf.LookVector*move:Dot(forward)
                    end
                end
                local upKey,downKey=false,false
                if not UIS:GetFocusedTextBox() then
                    upKey=UIS:IsKeyDown(Enum.KeyCode.E) or UIS:IsKeyDown(Enum.KeyCode.Space)
                    downKey=UIS:IsKeyDown(Enum.KeyCode.Q) or UIS:IsKeyDown(Enum.KeyCode.LeftControl)
                end
                local vertical=((upHeld or upKey) and 1 or 0)-((downHeld or downKey) and 1 or 0)
                direction=direction+Vector3.yAxis*vertical
                if direction.Magnitude>1 then direction=direction.Unit end
                local desired=direction*flySpeed
                local change=desired-rec.command
                local maxChange=100*dt
                if change.Magnitude>maxChange then change=change.Unit*maxChange end
                rec.command=rec.command+change
                rec.velocity.VectorVelocity=rec.command
                local facing=Vector3.new(direction.X,0,direction.Z)
                if facing.Magnitude>0.08 then
                    rec.orientation.CFrame=CFrame.lookAt(Vector3.zero,facing.Unit)
                end
            end)
            if not ok then stopFly("Fly-Fehler. Log prüfen."); warn("[Inxv] Fly: "..tostring(err)) end
        end,pageConnections)
        flyNav=ctx.button(own,"Fly",0,0,100,44,toggleFly,pageConnections,C.card)
        updateFlyUI()
        local showExternal
        local scriptsBtn=ctx.button(own,"Externe Scripts",0,0,120,44,function() showExternal(true) end,pageConnections,C.card)
        local homeBtn=ctx.button(own,"Bibliothek",0,0,100,44,function() renderHub() end,pageConnections,C.card)
        local entries={
            {name="Yuri Hub",key="Key-System",hint="Auto Lasso / Auto Ride / Auto Cash",url=function() return "https://raw.githubusercontent.com/iLove-yuri/leeeeesbian/refs/heads/main/homumado.lua" end},
            {name="Plak Hub",key="Key-System",hint="Auto Farm / Auto Catch / Auto Train",url=function() return "https://raw.githubusercontent.com/Nanana291/Plak/refs/heads/main/Loady.lua" end}
        }
        local panel=section(body)
        panel.Visible=false
        showExternal=function(v)
            ownPage=not v
            own.Visible=ownPage
            panel.Visible=v
        end
        local heading=label(panel,"EXTERNE SCRIPTS",12,4,270,24,13,C.purple,Enum.Font.GothamBold)
        local warning=label(panel,"Ungeprüfter Fremdcode. Nutzung auf eigene Verantwortung.",12,27,270,32,11,C.muted)
        warning.TextWrapped=true
        local status=label(panel,"Wähle einen Hub aus.",12,0,270,28,11,C.cyan)
        status.TextWrapped=true
        local cards={}
        local start
        local function refresh()
            for i,q in ipairs(cards) do
                q.pick.Text=selected==i and "✓ Gewählt" or "Auswählen"
                q.pick.TextColor3=selected==i and C.cyan or C.white
            end
            start.Text=busy and "Wird geladen ..." or "Ausgewählten Hub starten"
            status.Text=selected and ("Gewählt: "..entries[selected].name.." | Start bestätigen") or "Wähle einen Hub aus."
        end
        for i,entry in ipairs(entries) do
            local index=i
            local card=section(panel)
            local name=label(card,entry.name,10,4,180,22,16,C.white,Enum.Font.GothamBold)
            local key=label(card,entry.key,10,28,180,18,11,C.muted,Enum.Font.GothamMedium)
            local hint=label(card,entry.hint,10,47,180,25,11,C.muted)
            hint.TextWrapped=true
            local pick=ctx.button(card,"Auswählen",0,0,110,44,function()
                if not busy and alive then selected=index; refresh() end
            end,pageConnections,C.card)
            cards[i]={card=card,name=name,key=key,hint=hint,pick=pick}
        end
        start=ctx.button(panel,"Ausgewählten Hub starten",0,0,220,46,function()
            if busy or not selected or not alive or dead then return end
            if game.GameId~=10768532216 and game.PlaceId~=108882317917336 then
                status.Text="Falsches Spiel."; return
            end
            local entry=entries[selected]
            if speedEnabled or flying then
                status.Text="Bitte Speed und Fly zuerst ausschalten."
                return
            end
            busy=true; refresh()
            task.spawn(function()
                local ok,fn=pcall(function()
                    local source=game:HttpGet(entry.url(),true)
                    assert(type(source)=="string" and #source>0,"Leere Antwort")
                    local loaded,err=loadstring(source)
                    assert(loaded,err)
                    return loaded
                end)
                if not alive or dead then return end
                busy=false
                if not ok then
                    refresh(); status.Text="Laden fehlgeschlagen. Log prüfen."
                    warn("[Inxv] External "..entry.name..": "..tostring(fn)); return
                end
                refresh()
                if not minimized then toggleMin() end
                print("[Inxv] User launched unverified external script: "..entry.name)
                local ran,err=pcall(fn)
                if not ran then
                    warn("[Inxv] External "..entry.name..": "..tostring(err))
                    if alive and not dead then status.Text="Start fehlgeschlagen. Log prüfen." end
                end
            end)
        end,pageConnections,C.purple,C.bg)
        local back=ctx.button(panel,"Eigene Tools",0,0,110,46,function()
            showExternal(false)
        end,pageConnections,C.card)
        layoutPage=function(wide,w,h)
            rect(own,0,0,w,h)
            local gap=8
            local cw=wide and (w-34)/2 or w-24
            local x2=wide and 22+cw or 12
            local y2=wide and 30 or 158
            rect(ownTitle,12,4,w-24,24)
            rect(pointStatus,12,29,cw,22)
            local half=(cw-gap)/2
            rect(saveBtn,12,55,half,44); rect(tpBtn,12+half+gap,55,half,44)
            rect(minus,x2,y2,60,44); rect(plus,x2+cw-60,y2,60,44)
            rect(speedLabel,x2+64,y2,cw-128,44)
            rect(speedBtn,x2,y2+50,half,44); rect(resetBtn,x2+half+gap,y2+50,half,44)
            rect(tripleBtn,12,105,cw,44)
            rect(movementStatus,wide and x2 or 12,wide and 130 or 265,wide and cw or w-24,28)
            local nav=(w-40)/3
            rect(flyNav,12,h-49,nav,44)
            rect(scriptsBtn,20+nav,h-49,nav,44); rect(homeBtn,28+2*nav,h-49,nav,44)
            scriptsBtn.TextSize=11; homeBtn.TextSize=12
            local view=viewport()
            flyScale.Scale=math.clamp(math.min(1,(view.Y-30)/(flying and 256 or 46)),0.5,1)
            rect(panel,0,0,w,h)
            rect(heading,12,4,w-24,22)
            rect(warning,12,26,w-24,wide and 24 or 32)
            local cw=wide and (w-34)/2 or w-24
            local ch=wide and 110 or 130
            for i,q in ipairs(cards) do
                local x=wide and 12+(i-1)*(cw+10) or 12
                local y=wide and 54 or 66+(i-1)*(ch+8)
                rect(q.card,x,y,cw,ch)
                rect(q.name,10,4,cw-20,22); rect(q.key,10,27,cw-20,18)
                rect(q.hint,10,46,cw-20,wide and 20 or 28)
                rect(q.pick,10,ch-42,cw-20,36)
            end
            rect(status,12,h-55,w-24,18)
            local backW=wide and 112 or 95
            rect(start,12,h-37,w-30-backW,34)
            rect(back,w-12-backW,h-37,backW,34)
        end
        fit()
        local speedWorker=task.spawn(function()
            local lastError=-math.huge
            while alive and not dead do
                task.wait(speedEnabled and 0.15 or 0.35)
                if not alive or dead then break end
                if speedEnabled then
                    local ok,err=pcall(applySpeed,false)
                    if not ok then
                        movementStatus.Text="Speed bleibt an | warte auf Charakter."
                        if os.clock()-lastError>=5 then
                            lastError=os.clock()
                            warn("[Inxv] Horse speed: "..tostring(err))
                        end
                    end
                end
            end
        end)
        return function()
            stopFly()
            alive=false; speedEnabled=false; tripleSpeed=false
            if flyHUD.Parent then flyHUD:Destroy() end
            restoreSpeed()
            pcall(task.cancel,speedWorker)
        end
    end
}
table.insert(modules,horse)
-- Universal ServerClick for developer-authorized, zero-argument ClickEvent endpoints.
-- The experience owner must opt in via a server-created attribute on the remote.
local universalClick={
    id="universal-click",title="Universal ServerClick",description="ClickEvent / 200 CPS max",icon="U",demo=true,
    build=function(ctx)
        local panel=section(ctx.body)
        local RS=game:GetService("RunService")
        local storage=game:GetService("ReplicatedStorage")
        local alive,running=true,false
        local rate=200
        local remote=nil
        local credit,sent,previous,measured=0,0,0,0
        local sampleAt=os.clock()
        local message="ClickEvent suchen"
        local heading=label(panel,"UNIVERSAL / SERVERCLICK",12,4,270,24,16,C.cyan,Enum.Font.GothamBold)
        local note=label(panel,"Freigegebenes ClickEvent | Keine Touch-Eingaben",12,28,270,22,11,C.muted)
        local rateLabel=label(panel,"200 CPS",12,52,120,34,18,C.white,Enum.Font.GothamBold)
        rateLabel.TextXAlignment=Enum.TextXAlignment.Center
        local status=label(panel,"ClickEvent suchen",12,94,270,24,12,C.cyan)
        local total=label(panel,"Gesendet: 0 | Serverannahme unbestaetigt",12,119,270,22,11,C.muted)
        local icon=make("TextButton",safe,{Name="UniversalServerClickIcon",AnchorPoint=Vector2.new(1,0.5),
            Position=UDim2.new(1,-14,0.38,0),Size=UDim2.fromOffset(48,48),BackgroundColor3=C.card,
            TextColor3=C.cyan,Text="SC",TextSize=15,Font=Enum.Font.GothamBold,AutoButtonColor=false,
            BorderSizePixel=0,Visible=false,ZIndex=30})
        corner(icon,24); local ring=stroke(icon,C.cyan,1.5)
        local toggle
        local function paint()
            if toggle then toggle.Text=running and "SERVERCLICK: AN" or "SERVERCLICK: AUS" end
            rateLabel.Text=tostring(rate).." CPS Soll"
            status.Text=message
            total.Text=string.format("Gesendet: %d | %.0f/s | Annahme unbekannt",sent,measured)
            icon.Text=running and "STOP" or "SC"
            icon.TextColor3=running and C.green or C.cyan
            ring.Color=running and C.green or C.cyan
            icon.Visible=alive and minimized
        end
        local function stop(reason)
            running=false; credit=0; measured=0
            if reason then message=reason end
            if alive and not dead then paint() end
        end
        local function allowed(o)
            return o and o:IsA("RemoteEvent")
                and o:IsDescendantOf(storage) and o:GetAttribute("InxvAllowServerClick")==true
        end
        local function scan()
            stop()
            remote=nil
            local matches,seen={},0
            for _,o in ipairs(storage:GetDescendants()) do
                if o:IsA("RemoteEvent") then
                    seen=seen+1
                    if allowed(o) then matches[#matches+1]=o end
                end
            end
            if #matches==1 then
                remote=matches[1]
                message="Bereit: "..remote.Name
                print("[INXV SERVERCLICK] Freigegeben: "..remote:GetFullName())
            elseif #matches>1 then message="Mehrere freigegebene Events"
            elseif seen>0 then message="Keine Entwicklerfreigabe ("..seen.." Events)"
            else message="Keine RemoteEvents in ReplicatedStorage" end
            print(string.format("[INXV SERVERCLICK] PlaceId: %s | RemoteEvents: %d | Freigegeben: %d",tostring(game.PlaceId),seen,#matches))
            print("[INXV SERVERCLICK] "..message)
            paint()
        end
        local function start()
            if running then stop("Gestoppt"); return end
            if not allowed(remote) then scan() end
            if not allowed(remote) then return end
            if not minimized then toggleMin() end
            running=true; credit=0; previous=sent; sampleAt=os.clock()
            message="ServerClick: "..remote.Name
            paint()
        end
        local minus=ctx.button(panel,"−",12,52,50,34,function() rate=math.max(10,rate-10); paint() end,pageConnections)
        local plus=ctx.button(panel,"+",12,52,50,34,function() rate=math.min(200,rate+10); paint() end,pageConnections)
        toggle=ctx.button(panel,"SERVERCLICK: AUS",12,143,270,34,start,pageConnections,C.card,C.cyan)
        local find=ctx.button(panel,"Event suchen",12,0,120,32,scan,pageConnections)
        local back=ctx.button(panel,"Bibliothek",12,0,120,32,function() renderHub() end,pageConnections)
        bind(icon.Activated,start,pageConnections)
        bind(RS.Heartbeat,function(dt)
            if not alive or dead then return end
            if icon.Visible~=minimized then paint() end
            if not running then return end
            if not minimized or GS.MenuIsOpen or UIS:GetFocusedTextBox() then stop("Menue / Pause"); return end
            if not allowed(remote) then stop("Freigabe oder Event entfernt"); return end
            credit=math.min(credit+math.min(dt,0.05)*rate,10)
            local n=math.floor(credit); credit=credit-n
            for i=1,n do
                if not running or not allowed(remote) then break end
                local ok,err=pcall(function() remote:FireServer() end)
                if not ok then
                    warn("[INXV SERVERCLICK] "..tostring(err))
                    stop("ServerClick Fehler | Log"); return
                end
                sent=sent+1
            end
            local now=os.clock()
            if now-sampleAt>=1 then
                measured=(sent-previous)/(now-sampleAt)
                previous=sent; sampleAt=now; paint()
            end
        end,pageConnections)
        bind(UIS.WindowFocusReleased,function() stop("Fokus verloren") end,pageConnections)
        layoutPage=function(wide,w,h)
            rect(panel,0,0,w,h)
            rect(heading,12,4,w-24,24); rect(note,12,28,w-24,22)
            rect(minus,12,53,56,34); rect(plus,w-68,53,56,34)
            rect(rateLabel,74,53,w-148,34)
            rect(status,12,94,w-24,24); rect(total,12,119,w-24,22)
            rect(toggle,12,143,w-24,34)
            local half=(w-32)/2
            rect(find,12,h-39,half,32); rect(back,20+half,h-39,half,32)
        end
        fit(); scan()
        return function()
            alive=false; running=false; credit=0; remote=nil
            if icon.Parent then icon:Destroy() end
        end
    end
}
table.insert(modules,universalClick)
-- Snipe For Animals: external loader disabled following a reported ban.
local snipeAnimals={
    id="snipe-for-animals",title="Snipe For Animals",description="Moondiety entfernt / Bann gemeldet",icon="S",
    places={[134649509355224]=true},universe=10776692342,
    build=function(ctx)
        local panel=section(ctx.body)
        local heading=label(panel,"SCRIPT DEAKTIVIERT",12,4,270,26,17,C.red,Enum.Font.GothamBold)
        local note=label(panel,"Moondiety wurde nach einem gemeldeten Bann entfernt.",12,36,270,46,13,C.white)
        note.TextWrapped=true
        local back=ctx.button(panel,"Bibliothek",12,0,130,34,function() renderHub() end,pageConnections,C.card)
        layoutPage=function(wide,w,h)
            rect(panel,0,0,w,h)
            rect(heading,12,4,w-24,26)
            rect(note,12,36,w-24,46)
            rect(back,12,h-39,w-24,32)
        end
        fit()
    end
}
table.insert(modules,snipeAnimals)
-- Clickball: opt-in free multiplier UI assistant, ordinary visible UI only.
local clickball={
    id="clickball",title="Clickball",description="Auto X2 / Keine Robux",icon="2",demo=true,
    build=function(ctx)
        local panel=section(ctx.body)
        local alive,enabled=false,false
        alive=true
        local candidates,attempted,labels={},{},{}
        local reported={}
        local foundCount,hits=0,0
        local input=nil
        local mobile=UIS.TouchEnabled
        local pending=nil
        local syntheticTouchId=987662
        local feedbackUntil=0
        local touches={}
        local lastTouch=-math.huge
        local RS=game:GetService("RunService")
        local place=game.PlaceId
        local purplePlace=place==134649509355224
        local heading=label(panel,"CLICKBALL / AUTO X2",12,4,270,24,16,C.cyan,Enum.Font.GothamBold)
        local note=label(panel,purplePlace and "Lila X2 | Keine Robux" or "Gratis x2 Herz | Keine Robux",12,30,270,26,12,C.muted)
        local status=label(panel,"Aus | Spielsteuerung frei",12,68,270,30,12,C.cyan)
        status.TextWrapped=true
        local count=label(panel,"Versuche: 0 | Aktiviert: 0",12,104,270,23,12,C.white)
        local toggle
        local function paint(msg)
            if toggle then toggle.Text=enabled and "AUTO X2: AN" or "AUTO X2: AUS" end
            if msg then status.Text=msg end
            count.Text=string.format("Versuche: %d | Aktiviert: %d",foundCount,hits)
        end
        local function normalize(v)
            return string.lower(tostring(v or "")):gsub("<[^>]*>",""):gsub("%s+",""):gsub("×","x"):gsub("❤️",""):gsub("❤",""):gsub("♥","")
        end
        local function visible(o)
            if not o or not o:IsDescendantOf(pg) or o:IsDescendantOf(gui) then return false end
            local p=o
            while p and p~=pg do
                if p:IsA("GuiObject") and not p.Visible then return false end
                if (p:IsA("ScreenGui") or p:IsA("BillboardGui") or p:IsA("SurfaceGui")) and not p.Enabled then return false end
                p=p.Parent
            end
            return true
        end
        local function hasHeart(v)
            local raw=string.lower(tostring(v or "")):gsub("<[^>]*>","")
            return raw:find("❤️",1,true)~=nil or raw:find("❤",1,true)~=nil
                or raw:find("♥",1,true)~=nil or raw:find("heart",1,true)~=nil
                or raw:find("herz",1,true)~=nil
        end
        local function inspect(btn)
            if not visible(btn) then return false,false,"Nicht sichtbar" end
            if not btn.Interactable or not btn.Active then return false,false,"Nicht interaktiv" end
            -- Only the confirmed free AFK target in this experience.
            if purplePlace then
                local station=pg:FindFirstChild("AfkStation")
                local tap=station and station:FindFirstChild("Tap")
                if not tap or tap:FindFirstChild("Button")~=btn then return false,false,"Anderer Button" end
                local times=btn:FindFirstChild("Times")
                if not times or not visible(times) or not (times:IsA("TextLabel") or times:IsA("TextButton")) then
                    return false,false,"Times fehlt"
                end
                local value=normalize(times.Text)
                if value~="2x" and value~="x2" then return false,false,"Kein X2" end
            end
            local x2,free,paid,heart=false,false,false,false
            local function read(o)
                if not visible(o) then return end
                local n=string.lower(o.Name)
                local text=""
                if o:IsA("TextLabel") or o:IsA("TextButton") then
                    if hasHeart(o.Text) then heart=true end
                    text=normalize(o.Text):gsub("heart",""):gsub("herz","")
                end
                if hasHeart(o.Name) then heart=true end
                for _,key in ipairs({"BonusType","RewardType","Currency","IconName"}) do
                    if hasHeart(o:GetAttribute(key)) then heart=true end
                end
                if text=="2x" or text=="x2" or text=="2xfree" or text=="x2free" or text=="2xkostenlos" or text=="x2kostenlos" or text=="2xgratis" or text=="x2gratis" then x2=true end
                local mult=tonumber(o:GetAttribute("Multiplier"))
                if mult==2 then x2=true elseif mult and mult~=2 then paid=true end
                if text=="free" or text=="kostenlos" or text=="gratis" or text=="2xfree" or text=="x2free" or text=="2xkostenlos" or text=="x2kostenlos" or text=="2xgratis" or text=="x2gratis" then free=true end
                if o:GetAttribute("IsFree")==true or o:GetAttribute("Free")==true then free=true end
                for _,key in ipairs({"Price","Cost","RobuxPrice","RobuxCost","ProductId","GamePassId","DeveloperProductId"}) do
                    local v=tonumber(o:GetAttribute(key))
                    if v and v>0 then paid=true end
                    if v==0 and (key=="Price" or key=="Cost" or key=="RobuxPrice" or key=="RobuxCost") then free=true end
                end
                if text:find("robux",1,true) or text:find("",1,true) or text:find("",1,true)
                    or text:find("r$",1,true) or n:find("robux",1,true) or n:find("purchase",1,true)
                    or n:find("premium",1,true) or n:find("gamepass",1,true)
                    or n:find("productid",1,true) or n:find("price",1,true)
                    or text:match("^%d+$") then paid=true end
                if o:GetAttribute("IsPaid")==true or o:GetAttribute("RequiresRobux")==true then paid=true end
            end
            read(btn)
            for _,o in ipairs(btn:GetDescendants()) do
                if o:IsA("GuiObject") then read(o) end
            end
            -- Include sibling price labels/icons if the button is the only control in its offer card.
            local parent=btn.Parent
            if parent and parent:IsA("GuiObject") then
                local buttons=0
                for _,o in ipairs(parent:GetDescendants()) do if o:IsA("GuiButton") then buttons=buttons+1 end end
                if buttons==1 then
                    read(parent)
                    for _,o in ipairs(parent:GetDescendants()) do if o:IsA("GuiObject") then read(o) end end
                end
            end
            -- User-confirmed Clickball rule: the x2 heart bonus is free.
            -- Explicit paid markers always override the heart rule.
            local heartBonus=x2 and heart
            local eligible=free or heartBonus or purplePlace
            local reason=paid and "Preismerkmal" or (purplePlace and "Lila X2") or (heartBonus and "2x Herz" or (free and "Gratis" or "Gratisnachweis fehlt"))
            return x2 and eligible and not paid,x2,reason
        end
        local function topButton(p,btn)
            local ok,objs=pcall(function() return pg:GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not ok then return false end
            for _,o in ipairs(objs) do
                if visible(o) or o:IsDescendantOf(gui) then
                    if o==btn or o:IsDescendantOf(btn) then return true end
                    if o:IsA("GuiButton") or o:IsA("TextBox") or o.Active then return false end
                end
            end
            return false
        end
        local function clearMenu()
            if GS.MenuIsOpen or UIS:GetFocusedTextBox() then return false end
            local ok,v=pcall(function() return game:GetService("StarterGui"):GetCore("DevConsoleVisible") end)
            return not (ok and v)
        end
        local function send(rec,down,cancel)
            if mobile then
                local state=down and Enum.UserInputState.Begin or (cancel and Enum.UserInputState.Cancel or Enum.UserInputState.End)
                input:SendTouchEvent(syntheticTouchId,state.Value,rec.screen.X,rec.screen.Y)
            else
                input:SendMouseButton(rec.screen,Enum.UserInputType.MouseButton1,down,0)
            end
        end
        local purpleState
        local function trackPurple()
            local station=pg:FindFirstChild("AfkStation")
            local tap=station and station:FindFirstChild("Tap")
            local btn=tap and tap:FindFirstChild("Button")
            local times=btn and btn:FindFirstChild("Times")
            if not btn or not btn:IsA("GuiButton") or not times or not visible(times)
                or not (times:IsA("TextLabel") or times:IsA("TextButton")) then
                purpleState=nil
                return
            end
            local value=normalize(times.Text)
            if value~="x2" and value~="2x" then purpleState=nil; return end
            local point=btn.AbsolutePosition+btn.AbsoluteSize*0.5
            local st=purpleState
            if not st or st.btn~=btn or st.label~=times or
                (point-st.origin).Magnitude>math.max(32,btn.AbsoluteSize.Magnitude*0.65) then
                st={btn=btn,label=times,origin=point,tries=0,ready=0,hit=false}
                purpleState=st
            end
            return st
        end
        local function finish()
            local rec=pending
            if not rec then return end
            pending=nil
            if rec.bonus then
                rec.bonus.hit=rec.hit
                rec.bonus.ready=os.clock()+0.12*rec.bonus.tries
            end
            if rec.down then
                -- Cancel/release any outstanding synthetic input before discarding the driver.
                pcall(send,rec,false,true)
                rec.down=false
            end
            if rec.connection then rec.connection:Disconnect() end
        end
        local function stop(msg)
            enabled=false
            finish()
            input=nil
            paint(msg or "Auto X2 aus")
        end
        local function canTap(btn,p)
            return alive and enabled and minimized and clearMenu() and not next(touches)
                and os.clock()-lastTouch>=0.15 and inspect(btn) and topButton(p,btn)
        end
        local function tapBonus(btn,bonus)
            if pending or not input then return end
            local point=btn.AbsolutePosition+btn.AbsoluteSize*0.5
            if not canTap(btn,point) then return end
            local inset=GS:GetGuiInset()
            local rec={bonus=bonus,point=point,screen=point+inset,down=false,hit=false}
            pending=rec
            if bonus then bonus.tries=bonus.tries+1 else attempted[btn]=true end
            rec.connection=btn.Activated:Connect(function(event)
                if pending==rec and event and event.UserInputType==(mobile and Enum.UserInputType.Touch or Enum.UserInputType.MouseButton1) then rec.hit=true end
            end)
            task.spawn(function()
                local ok,err=pcall(function()
                    if mobile then
                        -- Never send mouse events on touch devices. Keep the existing GUI hit-test
                        -- and paid-offer veto; use one paired touch at the revalidated center.
                        local center=btn.AbsolutePosition+btn.AbsoluteSize*0.5
                        if not canTap(btn,center) then attempted[btn]=nil; finish(); return end
                        rec.point=center; rec.screen=center+GS:GetGuiInset()
                        local camera=WS.CurrentCamera
                        local bounds=camera and camera.ViewportSize
                        if not bounds or rec.screen.X<0 or rec.screen.Y<0 or rec.screen.X>=bounds.X or rec.screen.Y>=bounds.Y then
                            finish(); return
                        end
                        rec.down=true
                        send(rec,true)
                        foundCount=foundCount+1
                        RS.RenderStepped:Wait()
                        if pending~=rec then return end
                        local newCenter=btn.AbsolutePosition+btn.AbsoluteSize*0.5
                        if (bonus and purpleState~=bonus) or not enabled or not minimized or not clearMenu() or not inspect(btn) or not topButton(rec.point,btn)
                            or (newCenter-rec.point).Magnitude>math.min(btn.AbsoluteSize.X,btn.AbsoluteSize.Y)*0.20 then
                            finish(); return
                        end
                        send(rec,false); rec.down=false
                        return
                    end
                    input:SendMousePosition(rec.screen)
                    RS.RenderStepped:Wait()
                    if pending~=rec then return end
                    local actual=UIS:GetMouseLocation()
                    local desired=btn.AbsolutePosition+btn.AbsoluteSize*0.5+GS:GetGuiInset()
                    local error=desired-actual
                    if error.Magnitude>4 then
                        -- Correct pointer movement only; never click an unverified location.
                        rec.screen=rec.screen+error
                        local camera=WS.CurrentCamera
                        local bounds=camera and camera.ViewportSize
                        if not bounds or rec.screen.X<0 or rec.screen.Y<0 or rec.screen.X>=bounds.X or rec.screen.Y>=bounds.Y then
                            paint("Zeiger ausserhalb | Kein Klick"); finish(); return
                        end
                        input:SendMousePosition(rec.screen)
                        RS.RenderStepped:Wait()
                        if pending~=rec then return end
                        actual=UIS:GetMouseLocation()
                    end
                    local center=btn.AbsolutePosition+btn.AbsoluteSize*0.5
                    local actualGui=actual-GS:GetGuiInset()
                    rec.point=actualGui
                    if not canTap(btn,actualGui) or (center-actualGui).Magnitude>math.min(4,math.min(btn.AbsoluteSize.X,btn.AbsoluteSize.Y)*0.20) then
                        feedbackUntil=os.clock()+1.5
                        paint("Zeiger versetzt | Kein Klick")
                        print(string.format("[INXV CLICKBALL] Ziel %.0f,%.0f | Zeiger %.0f,%.0f | Abbruch",center.X,center.Y,actualGui.X,actualGui.Y))
                        finish(); return
                    end
                    rec.down=true
                    send(rec,true)
                    foundCount=foundCount+1
                    -- Paired press/release at the same position; no held touch or modal GUI.
                    send(rec,false)
                    rec.down=false
                end)
                if pending~=rec then return end
                if not ok then
                    warn("[INXV CLICKBALL] Eingabe: "..tostring(err))
                    stop("Eingabe nicht verfuegbar"); return
                end
                task.wait(0.30)
                if pending~=rec then return end
                if rec.hit then hits=hits+1 end
                feedbackUntil=os.clock()+1.5
                paint(rec.hit and "X2 aktiviert" or "Klick ohne Aktivierung")
                print("[INXV CLICKBALL] "..(mobile and "Touch" or "Mouse").." | Activated: "..tostring(rec.hit))
                finish()

                if mobile and not rec.hit then
                    paint("Touch nicht bestaetigt | Auto X2 bleibt an")
                end
            end)
        end
        local function add(o)
            if o:IsDescendantOf(gui) then return end
            if o:IsA("GuiButton") then candidates[o]=true end
            if o:IsA("TextLabel") or o:IsA("TextButton") then labels[o]=true end
        end
        local function reportOnce(key,msg)
            if reported[key]~=msg then reported[key]=msg; print("[INXV CLICKBALL] "..msg) end
        end
        for _,o in ipairs(pg:GetDescendants()) do add(o) end
        bind(pg.DescendantAdded,add,pageConnections)
        bind(pg.DescendantRemoving,function(o) candidates[o]=nil; attempted[o]=nil; labels[o]=nil; reported[o]=nil end,pageConnections)
        bind(UIS.InputBegan,function(i)
            if i.UserInputType==Enum.UserInputType.Touch then touches[i]=true; lastTouch=os.clock() end
        end,pageConnections)
        bind(UIS.InputEnded,function(i)
            if i.UserInputType==Enum.UserInputType.Touch then touches[i]=nil; lastTouch=os.clock() end
        end,pageConnections)
        local function switch()
            if enabled then stop(); return end
            local ok,v=pcall(function()
                if mobile then return game:GetService("VirtualInputManager") end
                return UIS:CreateVirtualInput()
            end)
            if not ok or not v then paint(mobile and "Touch-Eingabe nicht verfuegbar" or "Virtuelle Eingabe nicht verfuegbar"); return end
            input=v
            enabled=true; purpleState=nil; table.clear(attempted)
            paint("Warte auf kostenloses x2")
            if not minimized then toggleMin() end
            paint()
        end
        toggle=ctx.button(panel,"AUTO X2: AUS",12,0,270,36,switch,pageConnections,C.card,C.cyan)
        print("[INXV CLICKBALL] Modul geoeffnet | PlaceId "..tostring(place))
        local back=ctx.button(panel,"Bibliothek",12,0,270,32,function() renderHub() end,pageConnections,C.card)
        local nextScan=0
        local nextDiagnostic=0
        local lastDiagnostic=""
        local function diagnose()
            local state={}
            for obj in pairs(labels) do
                local t=normalize(obj.Text)
                if t=="los" or t=="go" then
                    local p=obj
                    while p and p~=pg and not p:IsA("GuiButton") do p=p.Parent end
                    local isVisible=visible(obj)
                    local status=isVisible and "sichtbar" or "ausgeblendet"
                    if isVisible and p and p:IsA("GuiButton") then
                        local center=p.AbsolutePosition+p.AbsoluteSize*0.5
                        status=status..(topButton(center,p) and "/frei" or "/verdeckt oder inaktiv")
                    end
                    state[#state+1]=obj:GetFullName().."="..status
                end
            end
            table.sort(state)
            local ok,preferred=pcall(function() return tostring(UIS.PreferredInput) end)
            local msg="Eingabe "..tostring(UIS:GetLastInputType()).." | Modus "..(ok and preferred or "?").." | LOS: "..(#state>0 and table.concat(state,"; ") or "kein Textobjekt gefunden")
            if msg~=lastDiagnostic then
                lastDiagnostic=msg
                print("[INXV CLICKBALL] "..msg)
            end
        end
        bind(RS.Heartbeat,function()
            if not alive or dead then return end
            if os.clock()>=nextDiagnostic then
                nextDiagnostic=os.clock()+1
                local ok,err=pcall(diagnose)
                if not ok then warn("[INXV CLICKBALL] Diagnose: "..tostring(err)); nextDiagnostic=os.clock()+10 end
            end
            if not enabled or not minimized or game.PlaceId~=place then return end
            local bonus=purplePlace and mobile and trackPurple()
            if not clearMenu() then finish(); paint("Pause: Konsole / Menue offen"); return end
            if pending or next(touches) or os.clock()-lastTouch<0.15 then return end
            local now=os.clock()
            if now<nextScan then return end
            if purplePlace and mobile then
                nextScan=now+0.05
                if not bonus or bonus.hit or now<bonus.ready then return end
                local btn=bonus.btn
                if bonus.tries>=3 then
                    reportOnce(btn,"X2 nach 3 Versuchen unbestaetigt")
                    paint("3 Versuche | Warte auf neues X2")
                    return
                end
                local eligible,_,reason=inspect(btn)
                if not eligible then reportOnce(btn,"X2 pausiert | "..reason); return end
                if btn.AbsoluteSize.X<=1 or btn.AbsoluteSize.Y<=1 then return end
                local center=btn.AbsolutePosition+btn.AbsoluteSize*0.5
                if not topButton(center,btn) then reportOnce(btn,"X2 verdeckt"); return end
                reportOnce(btn,"Lila X2 | Versuch "..(bonus.tries+1))
                tapBonus(btn,bonus)
                return
            end
            nextScan=now+0.15
            local uncertain,seen=0,0
            for obj in pairs(labels) do
                if visible(obj) then
                    local t=normalize(obj.Text)
                    if t=="2x" or t=="x2" or t=="2xfree" or t=="x2free" or t=="2xkostenlos" or t=="x2kostenlos" or t=="2xgratis" or t=="x2gratis" then
                        seen=seen+1
                        local p=obj
                        while p and p~=pg and not p:IsA("GuiButton") do p=p.Parent end
                        reportOnce(obj,"X2 Text: "..obj:GetFullName().." | Button: "..(p and p:IsA("GuiButton") and p:GetFullName() or "keiner"))
                    else reported[obj]=nil end
                else reported[obj]=nil end
            end
            for btn in pairs(candidates) do
                if not visible(btn) then attempted[btn]=nil
                else
                    local eligible,possible,reason=inspect(btn)
                    if possible and not eligible then
                        uncertain=uncertain+1
                        if purplePlace then reportOnce(btn,"X2 pausiert | "..reason) end
                    elseif eligible and purplePlace then
                        reportOnce(btn,topButton(btn.AbsolutePosition+btn.AbsoluteSize*0.5,btn) and "Lila X2 erkannt | frei" or "Lila X2 erkannt | verdeckt")
                    else reported[btn]=nil end
                    if eligible and not attempted[btn] then
                        local point=btn.AbsolutePosition+btn.AbsoluteSize*0.5
                        if btn.AbsoluteSize.X>1 and btn.AbsoluteSize.Y>1 and canTap(btn,point) then
                            tapBonus(btn)
                            return
                        end
                    elseif not eligible then attempted[btn]=nil end
                end
            end
            if now<feedbackUntil then return end
            if uncertain>0 then paint("x2 erkannt | Gratisnachweis fehlt / Preis")
            elseif seen>0 then paint("x2 Text erkannt | Button pruefen")
            else paint("Warte auf x2 | Kein passender Text") end
        end,pageConnections)
        bind(UIS.WindowFocusReleased,function() table.clear(touches); if enabled then stop("Fokus verloren") end end,pageConnections)
        layoutPage=function(wide,w,h)
            rect(panel,0,0,w,h); rect(heading,12,4,w-24,24); rect(note,12,30,w-24,26)
            rect(status,12,68,w-24,30); rect(count,12,104,w-24,23)
            rect(toggle,12,138,w-24,36); rect(back,12,h-39,w-24,32)
        end
        fit()
        return function()
            alive=false; enabled=false; finish(); input=nil
            table.clear(touches)
            table.clear(candidates); table.clear(attempted); table.clear(labels); table.clear(reported)
        end
    end
}
table.insert(modules,clickball)
-- Separate manual profile for the purple hand x2 bonus; only where permitted.
local rangeX2={
    id="range-x2",title="Reichweite X2",description="Lila Hand / Gratisbonus",icon="2",demo=true,
    build=function(ctx)
        if game.PlaceId==134649509355224 and UIS.TouchEnabled then return clickball.build(ctx) end
        local panel=section(ctx.body)
        local alive,enabled=false,false
        alive=true
        local candidates,attempted,labels={},{},{}
        local reported={}
        local foundCount,hits=0,0
        local input=nil
        local mobile=UIS.TouchEnabled
        local pending=nil
        local syntheticTouchId=987662
        local feedbackUntil=0
        local touches={}
        local lastTouch=-math.huge
        local RS=game:GetService("RunService")
        local place=game.PlaceId
        local heading=label(panel,"REICHWEITE / AUTO X2",12,4,270,24,16,C.cyan,Enum.Font.GothamBold)
        local note=label(panel,"Lila Hand x2 | Keine Robux",12,30,270,26,12,C.muted)
        local status=label(panel,"Aus | Spielsteuerung frei",12,68,270,30,12,C.cyan)
        status.TextWrapped=true
        local count=label(panel,"Versuche: 0 | Aktiviert: 0",12,104,270,23,12,C.white)
        local toggle
        local function paint(msg)
            if toggle then toggle.Text=enabled and "AUTO X2: AN" or "AUTO X2: AUS" end
            if msg then status.Text=msg end
            count.Text=string.format("Versuche: %d | Aktiviert: %d",foundCount,hits)
        end
        local function normalize(v)
            return string.lower(tostring(v or "")):gsub("<[^>]*>",""):gsub("%s+",""):gsub("×","x"):gsub("❤️",""):gsub("❤",""):gsub("♥","")
        end
        local function visible(o)
            if not o or not o:IsDescendantOf(pg) or o:IsDescendantOf(gui) then return false end
            local p=o
            while p and p~=pg do
                if p:IsA("GuiObject") and not p.Visible then return false end
                if (p:IsA("ScreenGui") or p:IsA("BillboardGui") or p:IsA("SurfaceGui")) and not p.Enabled then return false end
                p=p.Parent
            end
            return true
        end
        local function hasHand(v)
            local raw=string.lower(tostring(v or "")):gsub("<[^>]*>","")
            return raw:find("👆",1,true)~=nil or raw:find("☝",1,true)~=nil
                or raw:find("hand",1,true)~=nil or raw:find("finger",1,true)~=nil
                or raw:find("pointer",1,true)~=nil or raw=="tapicon" or raw=="clickicon"
        end
        local function isPurple(c)
            local h,s,v=c:ToHSV()
            return h>=0.69 and h<=0.90 and s>=0.32 and v>=0.38
        end
        local function nearUpperLeft(btn)
            local camera=WS.CurrentCamera
            if not camera then return false end
            local v=camera.ViewportSize
            local size=btn.AbsoluteSize
            local p=btn.AbsolutePosition+size*0.5
            return v.X>0 and v.Y>0 and p.X>=0 and p.X<=v.X*0.34 and p.Y>=0 and p.Y<=v.Y*0.56
                and size.X>=18 and size.Y>=18 and size.X<=v.X*0.23 and size.Y<=v.Y*0.38
                and size.X/size.Y>=0.60 and size.X/size.Y<=1.65
        end
        local function inspect(btn)
            if not visible(btn) then return false,false,"Nicht sichtbar" end
            if not btn.Interactable or not btn.Active then return false,false,"Nicht interaktiv" end
            local x2,free,paid,hand,purple=false,false,false,false,false
            local function read(o,visual)

                if not visible(o) then return end
                local n=string.lower(o.Name)
                local text=""
                if o:IsA("TextLabel") or o:IsA("TextButton") then
                    if visual and hasHand(o.Text) then hand=true end
                    text=normalize(o.Text):gsub("👆",""):gsub("☝",""):gsub("️","")
                end
                if visual then
                    if hasHand(o.Name) then hand=true end
                    for _,key in ipairs({"BonusType","RewardType","Currency","IconName"}) do
                        if hasHand(o:GetAttribute(key)) then hand=true end
                    end
                    if o.BackgroundTransparency<0.7 and isPurple(o.BackgroundColor3) then purple=true end
                    if (o:IsA("ImageButton") or o:IsA("ImageLabel")) and o.ImageTransparency<0.7 and isPurple(o.ImageColor3) then purple=true end
                    for _,child in ipairs(o:GetChildren()) do
                        if child:IsA("UIGradient") and child.Enabled then
                            for _,keypoint in ipairs(child.Color.Keypoints) do
                                if isPurple(keypoint.Value) then purple=true end
                            end
                        end
                    end
                end
                if text=="2x" or text=="x2" or text=="2xfree" or text=="x2free" or text=="2xkostenlos" or text=="x2kostenlos" or text=="2xgratis" or text=="x2gratis" then x2=true end
                local mult=tonumber(o:GetAttribute("Multiplier"))
                if mult and mult~=2 then paid=true end
                if text=="free" or text=="kostenlos" or text=="gratis" or text=="2xfree" or text=="x2free" or text=="2xkostenlos" or text=="x2kostenlos" or text=="2xgratis" or text=="x2gratis" then free=true end
                if o:GetAttribute("IsFree")==true or o:GetAttribute("Free")==true then free=true end
                for _,key in ipairs({"Price","Cost","RobuxPrice","RobuxCost","ProductId","GamePassId","DeveloperProductId"}) do
                    local v=tonumber(o:GetAttribute(key))
                    if v and v>0 then paid=true end
                    if v==0 and (key=="Price" or key=="Cost" or key=="RobuxPrice" or key=="RobuxCost") then free=true end
                end
                if text:find("robux",1,true) or text:find("",1,true) or text:find("",1,true)
                    or text:find("r$",1,true) or n:find("robux",1,true) or n:find("purchase",1,true)
                    or n:find("premium",1,true) or n:find("gamepass",1,true)
                    or n:find("productid",1,true) or n:find("price",1,true)
                    or text:match("^%d+$") then paid=true end
                if o:GetAttribute("IsPaid")==true or o:GetAttribute("RequiresRobux")==true then paid=true end
            end
            read(btn,true)
            for _,o in ipairs(btn:GetDescendants()) do
                if o:IsA("GuiObject") then read(o,true) end
            end
            -- Include sibling price labels/icons if the button is the only control in its offer card.
            local parent=btn.Parent
            if parent and parent:IsA("GuiObject") then
                local buttons=0
                for _,o in ipairs(parent:GetDescendants()) do if o:IsA("GuiButton") then buttons=buttons+1 end end
                if buttons==1 then
                    -- Read nearby siblings for the x2 badge and paid markers, never
                    -- use unrelated large parent backgrounds as purple evidence.
                    local size=btn.AbsoluteSize
                    local center=btn.AbsolutePosition+size*0.5
                    local function closeVisual(o)
                        local os=o.AbsoluteSize
                        local op=o.AbsolutePosition+os*0.5
                        return os.X<=size.X*1.6 and os.Y<=size.Y*1.6
                            and (op-center).Magnitude<=math.max(size.X,size.Y)*0.85
                    end
                    read(parent,closeVisual(parent))
                    for _,o in ipairs(parent:GetDescendants()) do
                        if o:IsA("GuiObject") then read(o,closeVisual(o)) end
                    end
                end
            end
            -- Screenshot-specific visual signature: exact x2, compact target at upper left,
            -- purple color and/or named hand evidence. Paid metadata always vetoes.
            local positionOK=nearUpperLeft(btn)
            local signature=purple or (hand and free)
            local eligible=positionOK and signature
            local reason=paid and "Preismerkmal" or (not positionOK and "Falscher Bereich" or (not signature and "Lila Hand nicht eindeutig" or "Lila x2"))
            return x2 and eligible and not paid,x2,reason
        end
        local function topButton(p,btn)
            local ok,objs=pcall(function() return pg:GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not ok then return false end
            for _,o in ipairs(objs) do
                if visible(o) or o:IsDescendantOf(gui) then
                    if o==btn or o:IsDescendantOf(btn) then return true end
                    if o:IsA("GuiButton") or o:IsA("TextBox") or o.Active then return false end
                end
            end
            return false
        end
        local function clearMenu()
            if GS.MenuIsOpen or UIS:GetFocusedTextBox() then return false end
            local ok,v=pcall(function() return game:GetService("StarterGui"):GetCore("DevConsoleVisible") end)
            return not (ok and v)
        end
        local function send(rec,down,cancel)
            if mobile then
                local state=down and Enum.UserInputState.Begin or (cancel and Enum.UserInputState.Cancel or Enum.UserInputState.End)
                input:SendTouchEvent(syntheticTouchId,state.Value,rec.screen.X,rec.screen.Y)
            else
                input:SendMouseButton(rec.screen,Enum.UserInputType.MouseButton1,down,0)
            end
        end
        local function finish()
            local rec=pending
            if not rec then return end
            pending=nil
            if rec.down then
                -- Cancel/release any outstanding synthetic input before discarding the driver.
                pcall(send,rec,false,true)
                rec.down=false
            end
            if rec.connection then rec.connection:Disconnect() end
        end
        local function stop(msg)
            enabled=false
            finish()
            input=nil
            paint(msg or "Auto X2 aus")
        end
        local function canTap(btn,p)
            return alive and enabled and minimized and clearMenu() and not next(touches)
                and os.clock()-lastTouch>=0.15 and inspect(btn) and topButton(p,btn)
        end
        local function tapBonus(btn)
            if pending or not input then return end
            local point=btn.AbsolutePosition+btn.AbsoluteSize*0.5
            if not canTap(btn,point) then return end
            local inset=GS:GetGuiInset()
            local rec={point=point,screen=point+inset,down=false,hit=false}
            pending=rec
            attempted[btn]=true
            rec.connection=btn.Activated:Connect(function(event)
                if pending==rec and event and event.UserInputType==(mobile and Enum.UserInputType.Touch or Enum.UserInputType.MouseButton1) then rec.hit=true end
            end)
            task.spawn(function()
                local ok,err=pcall(function()
                    if mobile then
                        -- Never send mouse events on touch devices. Keep the existing GUI hit-test
                        -- and paid-offer veto; use one paired touch at the revalidated center.
                        local center=btn.AbsolutePosition+btn.AbsoluteSize*0.5
                        if not canTap(btn,center) then attempted[btn]=nil; finish(); return end
                        rec.point=center; rec.screen=center+GS:GetGuiInset()
                        local camera=WS.CurrentCamera
                        local bounds=camera and camera.ViewportSize
                        if not bounds or rec.screen.X<0 or rec.screen.Y<0 or rec.screen.X>=bounds.X or rec.screen.Y>=bounds.Y then
                            finish(); return
                        end
                        rec.down=true
                        send(rec,true)
                        foundCount=foundCount+1
                        RS.RenderStepped:Wait()
                        if pending~=rec then return end
                        local newCenter=btn.AbsolutePosition+btn.AbsoluteSize*0.5
                        if not enabled or not minimized or not clearMenu() or not inspect(btn) or not topButton(rec.point,btn)
                            or (newCenter-rec.point).Magnitude>math.min(btn.AbsoluteSize.X,btn.AbsoluteSize.Y)*0.20 then
                            finish(); return
                        end
                        send(rec,false); rec.down=false
                        return
                    end
                    input:SendMousePosition(rec.screen)
                    RS.RenderStepped:Wait()
                    if pending~=rec then return end
                    local actual=UIS:GetMouseLocation()
                    local desired=btn.AbsolutePosition+btn.AbsoluteSize*0.5+GS:GetGuiInset()
                    local error=desired-actual
                    if error.Magnitude>4 then
                        -- Correct pointer movement only; never click an unverified location.
                        rec.screen=rec.screen+error
                        local camera=WS.CurrentCamera
                        local bounds=camera and camera.ViewportSize
                        if not bounds or rec.screen.X<0 or rec.screen.Y<0 or rec.screen.X>=bounds.X or rec.screen.Y>=bounds.Y then
                            paint("Zeiger ausserhalb | Kein Klick"); finish(); return
                        end
                        input:SendMousePosition(rec.screen)
                        RS.RenderStepped:Wait()
                        if pending~=rec then return end
                        actual=UIS:GetMouseLocation()
                    end
                    local center=btn.AbsolutePosition+btn.AbsoluteSize*0.5
                    local actualGui=actual-GS:GetGuiInset()
                    rec.point=actualGui
                    if not canTap(btn,actualGui) or (center-actualGui).Magnitude>math.min(4,math.min(btn.AbsoluteSize.X,btn.AbsoluteSize.Y)*0.20) then
                        feedbackUntil=os.clock()+1.5
                        paint("Zeiger versetzt | Kein Klick")
                        print(string.format("[INXV RANGE X2] Ziel %.0f,%.0f | Zeiger %.0f,%.0f | Abbruch",center.X,center.Y,actualGui.X,actualGui.Y))
                        finish(); return
                    end
                    rec.down=true
                    send(rec,true)
                    foundCount=foundCount+1
                    -- Paired press/release at the same position; no held touch or modal GUI.
                    send(rec,false)
                    rec.down=false
                end)
                if pending~=rec then return end
                if not ok then
                    warn("[INXV RANGE X2] Eingabe: "..tostring(err))
                    stop("Eingabe nicht verfuegbar"); return
                end
                task.wait(0.30)
                if pending~=rec then return end
                if rec.hit then hits=hits+1 end
                feedbackUntil=os.clock()+1.5
                paint(rec.hit and "X2 aktiviert" or "Klick ohne Aktivierung")
                print("[INXV RANGE X2] "..(mobile and "Touch" or "Mouse").." | Activated: "..tostring(rec.hit))
                finish()
                -- A missing Activated signal is not a reason to disable the user's toggle.
                -- Keep the existing per-bonus attempt guard and never fall back to mouse on mobile.
                if mobile and not rec.hit then
                    paint("Touch nicht bestaetigt | Auto X2 bleibt an")
                end
            end)
        end
        local function add(o)
            if o:IsDescendantOf(gui) then return end
            if o:IsA("GuiButton") then candidates[o]=true end
            if o:IsA("TextLabel") or o:IsA("TextButton") then labels[o]=true end
        end
        local function reportOnce(key,msg)
            if reported[key]~=msg then reported[key]=msg; print("[INXV RANGE X2] "..msg) end
        end
        for _,o in ipairs(pg:GetDescendants()) do add(o) end
        bind(pg.DescendantAdded,add,pageConnections)
        bind(pg.DescendantRemoving,function(o) candidates[o]=nil; attempted[o]=nil; labels[o]=nil; reported[o]=nil end,pageConnections)
        bind(UIS.InputBegan,function(i)
            if i.UserInputType==Enum.UserInputType.Touch then touches[i]=true; lastTouch=os.clock() end
        end,pageConnections)
        bind(UIS.InputEnded,function(i)
            if i.UserInputType==Enum.UserInputType.Touch then touches[i]=nil; lastTouch=os.clock() end
        end,pageConnections)
        local function switch()
            if enabled then stop(); return end
            local ok,v=pcall(function()
                if mobile then return game:GetService("VirtualInputManager") end
                return UIS:CreateVirtualInput()
            end)
            if not ok or not v then paint(mobile and "Touch-Eingabe nicht verfuegbar" or "Virtuelle Eingabe nicht verfuegbar"); return end
            input=v
            enabled=true; table.clear(attempted)
            paint("Warte auf kostenloses x2")
            if not minimized then toggleMin() end
            paint()
        end
        toggle=ctx.button(panel,"AUTO X2: AUS",12,0,270,36,switch,pageConnections,C.card,C.cyan)
        print("[INXV RANGE X2] Modul geoeffnet | PlaceId "..tostring(place))
        local back=ctx.button(panel,"Bibliothek",12,0,270,32,function() renderHub() end,pageConnections,C.card)
        local nextScan=0
        bind(RS.Heartbeat,function()
            if not alive or dead then return end
            if not enabled or not minimized or game.PlaceId~=place then return end
            if not clearMenu() then finish(); paint("Pause: Konsole / Menue offen"); return end
            if pending or next(touches) or os.clock()-lastTouch<0.15 then return end
            local now=os.clock()
            if now<nextScan then return end
            nextScan=now+0.15
            local uncertain,seen=0,0
            for obj in pairs(labels) do
                if visible(obj) then
                    local t=normalize(obj.Text)
                    if t=="2x" or t=="x2" or t=="2xfree" or t=="x2free" or t=="2xkostenlos" or t=="x2kostenlos" or t=="2xgratis" or t=="x2gratis" then
                        seen=seen+1
                        local p=obj
                        while p and p~=pg and not p:IsA("GuiButton") do p=p.Parent end
                        reportOnce(obj,"X2 Text: "..obj:GetFullName().." | Button: "..(p and p:IsA("GuiButton") and p:GetFullName() or "keiner"))
                    else reported[obj]=nil end
                else reported[obj]=nil end
            end
            for btn in pairs(candidates) do
                if not visible(btn) then attempted[btn]=nil
                else
                    local eligible,possible,reason=inspect(btn)
                    if possible then
                        reportOnce(btn,"X2 Button: "..btn:GetFullName().." | "..reason)
                        if not eligible then uncertain=uncertain+1 end
                    end
                    if eligible and not attempted[btn] then
                        local point=btn.AbsolutePosition+btn.AbsoluteSize*0.5
                        if btn.AbsoluteSize.X>1 and btn.AbsoluteSize.Y>1 and canTap(btn,point) then
                            tapBonus(btn)
                            return
                        end
                    elseif not eligible then attempted[btn]=nil end
                end
            end
            if now<feedbackUntil then return end
            if uncertain>0 then paint("x2 erkannt | Lila Hand / Preis pruefen")
            elseif seen>0 then paint("x2 Text erkannt | Button pruefen")
            else paint("Warte auf x2 | Kein passender Text") end
        end,pageConnections)
        bind(UIS.WindowFocusReleased,function() table.clear(touches); if enabled then stop("Fokus verloren") end end,pageConnections)
        layoutPage=function(wide,w,h)
            rect(panel,0,0,w,h); rect(heading,12,4,w-24,24); rect(note,12,30,w-24,26)
            rect(status,12,68,w-24,30); rect(count,12,104,w-24,23)
            rect(toggle,12,138,w-24,36); rect(back,12,h-39,w-24,32)
        end
        fit()
        return function()
            alive=false; enabled=false; finish(); input=nil
            table.clear(touches)
            table.clear(candidates); table.clear(attempted); table.clear(labels); table.clear(reported)
        end
    end
}
table.insert(modules,rangeX2)
local function swap(which,build)
    transition=transition+1; local id=transition
    tw(body,0.16,{GroupTransparency=1})
    task.delay(0.16,function()
        if dead or id~=transition then return end
        clearPage(); page=which
        local ok,err=pcall(build)
        if not ok then
            clearPage()
            label(body,"Modul konnte nicht geladen werden.",10,15,420,34,16,C.red,Enum.Font.GothamBold)
            button(body,"Zur Spielauswahl",10,70,426,44,function() renderHub() end,pageConnections)
            warn("Inxv Hub: "..tostring(err))
        end
        tw(body,0.28,{GroupTransparency=0})
    end)
end
openModule=function(m)
    if not supported(m) then return end
    swap("module",function()
        local names={["drain-water"]="Water",["titan-evolution"]="Titan Evolution",["anime-zombie-arena"]="Zombie Arena",["steal-wild-horse"]="Wild Horse",["dig-empty-desert"]="Desert",["criminal-simulator"]="Criminal",["upgrade-per-kill"]="Upgrade per Kill",["snipe-for-animals"]="Snipe Animals"}
        local tags={["drain-water"]="WATER",["titan-evolution"]="TITAN",["anime-zombie-arena"]="ZOMBIE",["steal-wild-horse"]="HORSE",["dig-empty-desert"]="DESERT",["criminal-simulator"]="CRIMINAL",["upgrade-per-kill"]="UPGRADE",["snipe-for-animals"]="SNIPE"}
        title.Text=names[m.id] or m.title; subtitle.Text="V 1 5 . 8 BETA   /   "..(tags[m.id] or "GAME")
        activeCleanup=m.build({body=body,button=button,label=label,make=make,colors=C,back=renderHub})
    end)
end
renderHub=function()
    swap("hub",function()
        title.Text="Inxv"; subtitle.Text="V 1 5 . 8 BETA   /   LIBRARY"
        local heading=label(body,"Bibliothek",4,0,200,30,23,C.white,Enum.Font.GothamBold)
        local hint=label(body,"",5,30,200,17,11,C.muted)
        local library=make("ScrollingFrame",body,{BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,
            ScrollBarImageColor3=C.muted,CanvasSize=UDim2.fromOffset(0,0),ScrollingDirection=Enum.ScrollingDirection.Y})
        local filter=make("Frame",body,{BackgroundColor3=C.panel,BorderSizePixel=0}); corner(filter,10)
        local cards={}
        local readyOnly=true
        local ready,all
        local function applyFilter()
            readyOnly=readyOnly==true
            ready.BackgroundColor3=readyOnly and C.hover or C.panel
            all.BackgroundColor3=readyOnly and C.panel or C.hover
            ready.TextColor3=readyOnly and C.white or C.muted
            all.TextColor3=readyOnly and C.muted or C.white
            library.CanvasPosition=Vector2.zero
            if layoutPage then fit() end
        end
        ready=button(filter,"Bereit",0,0,70,26,function() readyOnly=true; applyFilter() end,pageConnections,C.panel)
        all=button(filter,"Alle",0,0,70,26,function() readyOnly=false; applyFilter() end,pageConnections,C.panel)
        ready.TextSize=11; all.TextSize=11
        local ordered=table.clone(modules)
        table.sort(ordered,function(a,b) if supported(a)~=supported(b) then return supported(a) end return a.id<b.id end)
        local palette={Color3.fromRGB(59,130,246),Color3.fromRGB(106,91,206),Color3.fromRGB(39,155,122),Color3.fromRGB(215,123,65)}
        local readyCount=0
        for i,m in ipairs(ordered) do
            local available=supported(m)
            if available then readyCount=readyCount+1 end
            local r=section(library)
            local tint=palette[(i-1)%#palette+1]
            local iconTile=make("Frame",r,{BackgroundColor3=tint,BorderSizePixel=0})
            corner(iconTile,12)
            make("UIGradient",iconTile,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(190,190,195))})
            local letter=label(iconTile,m.icon or "X",0,0,38,38,20,C.white,Enum.Font.GothamBold)
            letter.TextXAlignment=Enum.TextXAlignment.Center
            local tag=label(r,m.demo and "Universal" or (available and "Bereit" or "Anderes Spiel"),0,0,130,14,10,available and C.green or C.muted,Enum.Font.GothamMedium)
            local name=label(r,m.title,0,0,180,21,13,C.white,Enum.Font.GothamBold)
            local desc=label(r,m.description or "",0,0,180,15,10,C.muted)
            local enter=button(r,available and "›" or "–",0,0,34,42,function()
                if available then openModule(m) end
            end,pageConnections,available and C.card or C.panel,available and C.cyan or C.muted)
            enter.TextSize=23
            cards[#cards+1]={r=r,art=iconTile,letter=letter,tag=tag,name=name,desc=desc,enter=enter,available=available}
        end
        hint.Text=tostring(readyCount).." verfügbar  ·  "..tostring(#cards).." Module"
        layoutPage=function(wide,w,h)
            rect(heading,4,0,w-150,30); rect(hint,5,30,w-10,17)
            rect(filter,w-140,3,136,28); rect(ready,2,2,66,24); rect(all,68,2,66,24)
            rect(library,0,54,w,h-54)
            local cols=wide and 2 or 1
            local cw=wide and (w-12)/2 or w-4
            local ch=74; local i=0
            for _,q in ipairs(cards) do
                q.r.Visible=not readyOnly or q.available
                if q.r.Visible then
                    local x=(i%cols)*(cw+8); local y=math.floor(i/cols)*(ch+7); i=i+1
                    rect(q.r,x,y,cw,ch)
                    rect(q.art,10,18,38,38)
                    rect(q.tag,58,8,cw-106,14)
                    rect(q.name,58,23,cw-106,21)
                    rect(q.desc,58,46,cw-106,15)
                    rect(q.enter,cw-40,16,30,42)
                end
            end
            library.CanvasSize=UDim2.fromOffset(0,math.ceil(i/cols)*(ch+7))
        end
        applyFilter()
    end)
end
renderHub()
local targetScale=scale.Scale
scale.Scale=targetScale*0.88
tw(scale,0.4,{Scale=targetScale})
tw(shell,0.4,{GroupTransparency=0})
