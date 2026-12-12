-- Inxv Hub v11.0 Beta | Mobile-first module launcher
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
    bg=Color3.fromRGB(13,16,29), panel=Color3.fromRGB(22,27,46),
    card=Color3.fromRGB(32,39,62), hover=Color3.fromRGB(44,53,82),
    border=Color3.fromRGB(57,67,99), white=Color3.fromRGB(245,247,255),
    muted=Color3.fromRGB(169,181,209), purple=Color3.fromRGB(161,151,255),
    cyan=Color3.fromRGB(112,210,255), green=Color3.fromRGB(108,235,184),
    red=Color3.fromRGB(255,132,157)
}
local dead=false
local rootConnections, pageConnections={},{}
local activeCleanup
local transition=0
local page="hub"
local minimized=false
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
    return make("UIStroke",o,{Color=c or C.border,Thickness=t or 1,Transparency=0.15})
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
    corner(b,13)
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
        local color=active and Color3.fromRGB(32,79,79) or normal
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
local safe=make("Frame",gui,{Name="SafeViewport",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,Active=false})
local shell=make("CanvasGroup",safe,{
    Name="Window",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
    Size=UDim2.fromOffset(620,300),BackgroundColor3=C.bg,BorderSizePixel=0,GroupTransparency=1
})
corner(shell,22); stroke(shell,C.border,1)
local scale=make("UIScale",shell,{Scale=1})
local accent=make("Frame",shell,{Position=UDim2.fromOffset(20,0),Size=UDim2.new(1,-40,0,3),BackgroundColor3=C.white,BorderSizePixel=0})
corner(accent,3)
local gradient=make("UIGradient",accent,{Color=ColorSequence.new({
    ColorSequenceKeypoint.new(0,C.purple),ColorSequenceKeypoint.new(0.5,C.cyan),
    ColorSequenceKeypoint.new(1,C.purple)
})})
local shine=TS:Create(gradient,TweenInfo.new(3.2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Offset=Vector2.new(0.6,0)})
shine:Play()
local head=make("Frame",shell,{Size=UDim2.new(1,0,0,60),BackgroundTransparency=1,Active=true})
local logo=make("Frame",head,{Position=UDim2.fromOffset(12,10),Size=UDim2.fromOffset(40,40),BackgroundColor3=C.purple,BorderSizePixel=0})
corner(logo,13)
make("UIGradient",logo,{Rotation=45,Color=ColorSequence.new(C.purple,C.cyan)})
local logoText=label(logo,"X",0,0,40,40,23,C.bg,Enum.Font.GothamBlack)
logoText.TextXAlignment=Enum.TextXAlignment.Center
local title=label(head,"Inxv Hub",62,10,250,23,19,C.white,Enum.Font.GothamBold)
local subtitle=label(head,"V 1 1 . 0 BETA   /   READY",63,33,250,15,10,C.muted,Enum.Font.GothamMedium)
local body=make("CanvasGroup",shell,{Position=UDim2.fromOffset(12,64),Size=UDim2.fromOffset(596,224),BackgroundTransparency=1})
local footer=label(shell,"",0,0,1,1,10,C.muted)
footer.Visible=false
local unloadHub,renderHub,openModule
local minBtn,closeBtn,consoleBtn
local function rect(o,x,y,w,h)
    o.Position=UDim2.fromOffset(x,y); o.Size=UDim2.fromOffset(w,h)
end
local function section(parent)
    local f=make("Frame",parent,{BackgroundColor3=C.panel,BorderSizePixel=0})
    corner(f,16); stroke(f); return f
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
    local width,height=wide and 620 or 360,wide and 300 or 506
    local bw,bh=width-24,height-76
    local sw,sh=minimized and 292 or width,minimized and 60 or height
    scale.Scale=math.clamp(math.min(1.08,(v.X-16)/sw,(v.Y-16)/sh),0.1,1.08)
    shell.Size=UDim2.fromOffset(sw,sh)
    rect(body,12,64,bw,bh)
    rect(title,62,10,math.max(44,sw-216),23)
    rect(subtitle,63,33,math.max(44,sw-216),15)
    if consoleBtn then rect(consoleBtn,sw-144,8,56,44) end
    if minBtn then rect(minBtn,sw-82,8,36,44) end
    if closeBtn then rect(closeBtn,sw-40,8,32,44) end
    if layoutPage then layoutPage(wide,bw,bh) end
end
local function dock()
    shell.Position=minimized and UDim2.fromScale(0.5,0.13) or UDim2.fromScale(0.5,0.5)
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
local drag,origin,startPos
bind(head.InputBegan,function(i)
    if i.UserInputType~=Enum.UserInputType.Touch and i.UserInputType~=Enum.UserInputType.MouseButton1 then return end
    if i.Position.X>head.AbsolutePosition.X+head.AbsoluteSize.X-150*scale.Scale then return end
    drag=i; origin=i.Position
    startPos=shell.AbsolutePosition-safe.AbsolutePosition+shell.AbsoluteSize/2
end)
bind(UIS.InputChanged,function(i)
    if not drag then return end
    if i~=drag and not (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then return end
    local v=viewport(); local d=i.Position-origin; local half=shell.AbsoluteSize/2
    local x=math.clamp(startPos.X+d.X,math.min(half.X,v.X/2),math.max(v.X-half.X,v.X/2))
    local y=math.clamp(startPos.Y+d.Y,math.min(half.Y,v.Y/2),math.max(v.Y-half.Y,v.Y/2))
    shell.Position=UDim2.fromOffset(x,y)
end)
bind(UIS.InputEnded,function(i) if i==drag then drag=nil end end)
local function toggleMin()
    minimized=not minimized
    minBtn.Text=minimized and "+" or "−"
    body.Visible=not minimized
    fit(); dock()
    shell.GroupTransparency=0.16
    tw(shell,0.2,{GroupTransparency=0})
end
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
consoleBtn.TextSize=13
minBtn=button(head,"−",365,8,36,44,toggleMin,rootConnections,C.card)
closeBtn=button(head,"×",410,8,32,44,function() unloadHub(false) end,rootConnections,Color3.fromRGB(49,32,30),C.red)
minBtn.TextSize=20; closeBtn.TextSize=20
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
    shine:Cancel()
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
    id="criminal-simulator",title="Criminal Simulator",description="Xain01 / NexWorks",icon="C",
    places={[83048653078891]=true},universe=10769851460,
    build=function(ctx)
        local body=ctx.body
        local alive=true
        local busy=false
        local selected=nil
        local entries={
            {name="Xain01 Hub",key="Laut Anbieter kostenlos / Keyless",hint="FlyJump / FreeCam / ESP",url=function() return "https://xain01.gg/main.lua" end},
            {name="NexWorks",key="Key-Status unklar | Verschleiert",hint="Auto Loot / Auto Sell / Loot-Filter",url=function() return "https://raw.githubusercontent.com/WoiiKau/V1-keyless/refs/heads/main/CriminalSimulators" end}
        }
        local panel=section(body)
        local heading=label(panel,"EXTERNE SCRIPTS",12,4,270,24,13,C.purple,Enum.Font.GothamBold)
        local warning=label(panel,"Ungeprüfte Fremdscripts. Delta / LABS nicht getestet. Keine Käufe.",12,27,270,32,11,C.muted)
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
            if game.GameId~=10769851460 and game.PlaceId~=83048653078891 then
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
                rect(q.hint,10,46,cw-20,wide and 18 or 28)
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
table.insert(modules,criminal)
local upgradeKill={
    id="upgrade-per-kill",title="+1 UPGRADE PER KILL",description="Auto Play / KillAura / Follow",icon="K",
    places={[111681148421900]=true},universe=10776896401,
    build=function(ctx)
        local panel=section(ctx.body)
        local alive=true
        local enabled=false
        local auto={active=false,pending=false,tries=0,changes=0,blocked={},range=30,reach=4.5}
        local setAuto
        local followEnabled=false
        local followLearning=false
        local setFollow
        local movementProbe=false
        local stopMovementProbe
        local radius=20
        local interval=1/20
        local scanInterval=0.20
        local nextTargetScan=0
        local targetList={}
        local targetCursor=0
        local scanCharacter=nil
        local scanRoot=nil
        local recentAttempts={}
        local function attemptsPerSecond()
            local now=os.clock()
            while recentAttempts[1] and now-recentAttempts[1]>=1 do table.remove(recentAttempts,1) end
            return #recentAttempts
        end
        local attackCount=0
        local heldTool=nil
        local epoch=0
        local cachedButton=nil
        local nextScan=0
        local observedTool=nil
        local observedConnection=nil
        local actualActivations=0
        local diagnosing=false
        local diagEpoch=0
        local diagConnections={}
        local diagBtn
        local lastNearby={}
        local lastToolEvent=-math.huge
        local touchPoint,touchView,touchHeld,touchService=nil,nil,nil,nil
        local touchBtn,lockBtn
        local rapid={enabled=false,input=nil,dispatch=false,budget=0,stamps={},total=0,mode="Press",lastLog=0}
        local setRapid
        local lockControl=nil
        local lockOffset=nil
        local learningMode="world"
        local learning=false
        local learnEpoch=0
        local touchId=987654
        local heading=label(panel,"INXV / KILLAURA",12,8,270,24,14,C.cyan,Enum.Font.GothamBold)
        local note=label(panel,"Gegner: warte auf Scan | Dauerschlag unabhängig vom Ziel.",12,42,270,45,13,C.white)
        note.TextWrapped=true
        local status=label(panel,"KillAura aus",12,0,270,35,12,C.muted)
        status.TextWrapped=true
        local count=label(panel,"Versuche: 0 | Tool-Events: 0",12,0,270,22,11,C.muted)
        local auraBtn
        local function releaseTool()
            local tool=heldTool
            heldTool=nil
            if tool then pcall(function() tool:Deactivate() end) end
        end
        local function releaseTouch()
            local p=touchHeld
            touchHeld=nil
            if p and touchService then pcall(function() touchService:SendTouchEvent(touchId,Enum.UserInputState.End.Value,p.X,p.Y) end) end
        end
        local function setAura(v)
            if v and (auto.active or auto.pending) then setAuto(false) end
            if v and movementProbe then stopMovementProbe(false) end
            if v and rapid.enabled then setRapid(false) end
            if v and learning then status.Text="Touch-Auswahl zuerst abschließen."; return end
            if v and diagnosing then status.Text="Diagnose erst beenden."; return end
            if v and (followEnabled or followLearning) then setFollow(false) end
            enabled=v
            epoch=epoch+1
            releaseTool()
            releaseTouch()
            if v then
                attackCount=0; actualActivations=0; cachedButton=nil; nextScan=0
                table.clear(recentAttempts)
                targetList={}; targetCursor=0; nextTargetScan=0; scanCharacter=nil; scanRoot=nil
                count.Text="Versuche: 0 | Tool-Events: 0"
            end
            auraBtn.Text=v and "KILLAURA: AN" or "KILLAURA: AUS"
            auraBtn.TextColor3=v and C.green or C.white
            status.Text=v and "Warte auf ausgerüstete Waffe ..." or "KillAura aus"
        end
        local function watchTool(tool)
            if observedTool==tool then return end
            if observedConnection then observedConnection:Disconnect(); observedConnection=nil end
            observedTool=tool
            if tool then
                observedConnection=tool.Activated:Connect(function()
                    if not alive then return end
                    if enabled or diagnosing then
                        actualActivations=actualActivations+1; lastToolEvent=os.clock()
                    end
                    if diagnosing then print("[INXV ATTACK] Tool.Activated | "..tool:GetFullName()) end
                end)
            end
        end
        local function norm(value)
            return string.lower(tostring(value or "")):gsub("[%s_%-%p]","")
        end
        local attackNames={attack=true,attackbutton=true,attackbtn=true,hit=true,hitbutton=true,hitbtn=true,swing=true,swingbutton=true,
            slash=true,slashbutton=true,punch=true,punchbutton=true,m1=true,m1button=true,primaryattack=true,meleeattack=true,angriff=true,angreifen=true,schlagen=true}
        local function visibleAttack(button)
            if not button or not button.Parent or not button:IsA("GuiButton") or button:IsDescendantOf(gui) then return false end
            local item=button
            while item and item~=pg do
                local n=norm(item.Name)
                if n:find("autoattack",1,true) or n:find("shop",1,true) or n:find("purchase",1,true) or n:find("gamepass",1,true) or n:find("robux",1,true) or n:find("premium",1,true) or n:find("buy",1,true) then return false end
                if item:IsA("GuiObject") then
                    if not item.Visible then return false end
                    if item:IsA("TextButton") or item:IsA("TextLabel") then
                        local t=norm(item.Text)
                        if t:find("autoattack",1,true) or t:find("robux",1,true) or t:find("buy",1,true) or t:find("kaufen",1,true) then return false end
                    end
                elseif item:IsA("ScreenGui") and not item.Enabled then return false end
                item=item.Parent
            end
            if item~=pg or not button.Active or button.AbsoluteSize.X<1 or button.AbsoluteSize.Y<1 then return false end
            for _,child in ipairs(button:GetDescendants()) do
                if child:IsA("TextLabel") or child:IsA("TextButton") then
                    local t=norm(child.Text)
                    if t:find("autoattack",1,true) or t:find("robux",1,true) or t:find("buy",1,true) or t:find("kaufen",1,true) then return false end
                end
            end
            return attackNames[norm(button.Name)]==true or (button:IsA("TextButton") and attackNames[norm(button.Text)]==true)
        end
        local function attackButton()
            if visibleAttack(cachedButton) then return cachedButton end
            cachedButton=nil
            if os.clock()<nextScan then return nil end
            nextScan=os.clock()+1
            local found=nil
            for _,obj in ipairs(pg:GetDescendants()) do
                if obj:IsA("GuiButton") and visibleAttack(obj) then
                    if found then return nil end
                    found=obj
                end
            end
            cachedButton=found
            return found
        end
        local enemyNames={enemies=true,enemy=true,npcs=true,bots=true,monsters=true,mobs=true,zombies=true,opponents=true,combatants=true}
        local function enemyNPC(model)
            if Players:GetPlayerFromCharacter(model) then return false end
            if model:GetAttribute("Hostile")==true or model:GetAttribute("IsEnemy")==true then return true end
            local item=model
            while item and item~=WS do
                local n=norm(item.Name)
                if enemyNames[n] or n:match("^enemy%d*$") or n:match("^bot%d*$") or n:match("^zombie%d*$") then return true end
                item=item.Parent
            end
            return false
        end
        local function nearest(c,r)
            local targets={}
            local params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances={c}
            local overlap=OverlapParams.new()
            overlap.FilterType=Enum.RaycastFilterType.Exclude
            overlap.FilterDescendantsInstances={c}
            local seen={}
            local humans,npcs,unknown=0,0,0
            local nearby={}
            local function consider(model,isPlayer)
                if not model or model==c or seen[model] then return end
                seen[model]=true
                local h=model:FindFirstChildOfClass("Humanoid")
                local root=model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
                if not h or h.Health<=0 or not root or not root:IsA("BasePart") then return end
                local offset=root.Position-r.Position
                local d=offset.Magnitude
                if d>radius or d<0.05 then return end
                local hostile=isPlayer or enemyNPC(model)
                if isPlayer then humans=humans+1 elseif hostile then npcs=npcs+1 else unknown=unknown+1 end
                nearby[#nearby+1]={name=model:GetFullName(),distance=d,kind=isPlayer and "Spieler" or (hostile and "NPC" or "unbekannt")}
                if not hostile or model:FindFirstChildOfClass("ForceField") then return end
                local hit=WS:Raycast(r.Position,offset,params)
                if hit and not hit.Instance:IsDescendantOf(model) then return end
                targets[#targets+1]={root=root,model=model,distance=d}
            end
            for _,p in ipairs(Players:GetPlayers()) do
                if p~=player then consider(p.Character,true) end
            end
            for _,part in ipairs(WS:GetPartBoundsInRadius(r.Position,radius,overlap)) do
                local model=part:FindFirstAncestorOfClass("Model")
                while model and not model:FindFirstChildOfClass("Humanoid") do model=model:FindFirstAncestorOfClass("Model") end
                if model then consider(model,Players:GetPlayerFromCharacter(model)~=nil) end
            end
            lastNearby=nearby
            table.sort(targets,function(a,b)
                if a.distance==b.distance then return a.model:GetFullName()<b.model:GetFullName() end
                return a.distance<b.distance
            end)
            note.Text=string.format("%d Studs / 360° | Ziele: %d | Spieler: %d | NPC: %d",radius,#targets,humans,npcs)
            return targets[1] and targets[1].root or nil,targets
        end
        local function clearDiagnostic()
            diagnosing=false; diagEpoch=diagEpoch+1
            disconnect(diagConnections)
            if diagBtn then diagBtn.Text="DIAGNOSE: AUS" end
        end
        local function diagnosticSnapshot()
            local c=player.Character
            local root=c and c:FindFirstChild("HumanoidRootPart")
            local tool=c and c:FindFirstChildOfClass("Tool")
            watchTool(tool)
            if root then nearest(c,root) end
            print("[INXV DIAG] Tool: "..(tool and tool:GetFullName() or "keins").." | firesignal: "..tostring(type(firesignal)=="function"))
            if tool then print("[INXV DIAG] Enabled: "..tostring(tool.Enabled).." | ManualActivationOnly: "..tostring(tool.ManualActivationOnly)) end
            for n,entry in ipairs(lastNearby) do
                if n>15 then break end
                print(string.format("[INXV NPC] %s | %.1f Studs | %s",entry.kind,entry.distance,entry.name))
            end
            local attack=attackButton()
            print("[INXV DIAG] Angriffstaste: "..(attack and attack:GetFullName() or "keine eindeutige erkannt"))
        end
        local function startDiagnostic()
            if auto.active or auto.pending then setAuto(false) end
            if rapid.enabled then setRapid(false) end
            if movementProbe then stopMovementProbe(false) end
            if followEnabled or followLearning then setFollow(false) end
            if diagnosing then clearDiagnostic(); status.Text="Diagnose beendet | Log öffnen."; return end
            learning=false; learnEpoch=learnEpoch+1
            if touchBtn then touchBtn.Text=touchPoint and not lockControl and "TOUCH: BEREIT" or "TOUCH LERNEN" end
            if lockBtn then lockBtn.Text=lockControl and "LOCK: BEREIT" or "LOCK LERNEN" end
            setAura(false)
            diagnosing=true; diagEpoch=diagEpoch+1
            local token=diagEpoch
            actualActivations=0; lastToolEvent=-math.huge
            diagBtn.Text="DIAGNOSE: AN"
            status.Text="Jetzt normal schlagen (15 Sek.)."
            count.Text="Diagnose | Tool-Events: 0"
            cachedButton=nil; nextScan=0
            diagnosticSnapshot()
            do
                local gameGui=pg:FindFirstChild("Game")
                local touchGui=gameGui and gameGui:FindFirstChild("Touch")
                local attack=touchGui and touchGui:FindFirstChild("Attack")
                if attack and attack:IsA("GuiButton") then
                    for _,eventName in ipairs({"MouseButton1Down","MouseButton1Up","MouseButton1Click","Activated","InputBegan","InputEnded"}) do
                        bind(attack[eventName],function()
                            if not diagnosing or token~=diagEpoch then return end
                            print("[INXV NATIVE ATTACK] "..eventName)
                        end,diagConnections)
                    end
                end
            end
            local observedButtons=0
            for _,obj in ipairs(pg:GetDescendants()) do
                if obj:IsA("GuiButton") and not obj:IsDescendantOf(gui) and observedButtons<300 then
                    observedButtons=observedButtons+1
                    bind(obj.Activated,function()
                        if not diagnosing or token~=diagEpoch then return end
                        print("[INXV INPUT] GUI: "..obj:GetFullName())
                        status.Text="GUI erkannt | "..obj.Name
                    end,diagConnections)
                end
            end
            bind(UIS.InputBegan,function(input,processed)
                if not diagnosing or token~=diagEpoch then return end
                if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
                    print("[INXV INPUT] "..tostring(input.UserInputType).." | UI processed: "..tostring(processed))
                end
            end,diagConnections)
            if not minimized then toggleMin() end
            task.delay(15,function()
                if not alive or dead or not diagnosing or token~=diagEpoch then return end
                diagnosticSnapshot()
                print("[INXV DIAG] Manuelle Tool-Events: "..actualActivations)
                clearDiagnostic()
                status.Text="Diagnose fertig | Log öffnen."
                count.Text="Diagnose | Tool-Events: "..actualActivations
            end)
        end
        local function currentView()
            local camera=WS.CurrentCamera
            return camera and camera.ViewportSize or viewport()
        end
        local function clearWorldPoint(p)
            local view=currentView()
            if p.X<60 or p.Y<75 or p.X>view.X-35 or p.Y>view.Y-35 then return false end
            if GS.MenuIsOpen or UIS:GetFocusedTextBox() then return false end
            local ok,console=pcall(function() return game:GetService("StarterGui"):GetCore("DevConsoleVisible") end)
            if ok and console then return false end
            local checked,objects=pcall(function() return pg:GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not checked then return false end
            for _,obj in ipairs(objects) do
                if obj:IsDescendantOf(shell) or obj:IsA("GuiButton") or obj:IsA("TextBox") or obj.Active then return false end
            end
            return true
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
        local function lockAt(p)
            local view=currentView()
            if p.X<view.X*0.55 or p.Y<view.Y*0.50 or p.X>=view.X or p.Y>=view.Y or not menuClear() then return nil end
            local ok,objects=pcall(function() return pg:GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not ok then return nil end
            for _,obj in ipairs(objects) do
                if obj:IsDescendantOf(shell) then return nil end
                local item=obj
                while item and item~=pg do
                    if item:IsA("GuiButton") or (item:IsA("GuiObject") and item.Active) then
                        return lockAllowed(item) and item or nil
                    end
                    item=item.Parent
                end
            end
            return nil
        end
        local function updateLearnButtons()
            touchBtn.Text=touchPoint and not lockControl and "TOUCH: BEREIT" or "TOUCH LERNEN"
            lockBtn.Text=lockControl and "LOCK: BEREIT" or "LOCK LERNEN"
        end
        local function learnTouch(mode)
            if auto.active or auto.pending then setAuto(false) end
            if rapid.enabled then setRapid(false) end
            if movementProbe then stopMovementProbe(false) end
            if followEnabled or followLearning then setFollow(false) end
            if diagnosing then clearDiagnostic() end
            if learning then
                learning=false; learnEpoch=learnEpoch+1
                updateLearnButtons()
                status.Text="Touch-Auswahl abgebrochen."
                return
            end
            setAura(false)
            touchPoint=nil; touchView=nil; lockControl=nil; lockOffset=nil
            learningMode=mode
            learning=true; learnEpoch=learnEpoch+1
            local token=learnEpoch
            updateLearnButtons()
            if mode=="lock" then
                lockBtn.Text="TIPPE ANGRIFF"
                status.Text="Unten rechts die echte Angriffstaste antippen."
            else
                touchBtn.Text="TIPPE JETZT"
                status.Text="Einmal auf die freie Spielfläche schlagen."
            end
            if not minimized then toggleMin() end
            task.delay(15,function()
                if alive and not dead and learning and token==learnEpoch then
                    learning=false
                    updateLearnButtons()
                    status.Text="Keine passende Berührung erkannt."
                end
            end)
        end
        bind(UIS.TouchTapInWorld,function(point,processed)
            if not alive or dead or not learning or learningMode~="world" or processed or not clearWorldPoint(point) then return end
            touchPoint=Vector2.new(point.X,point.Y)
            touchView=currentView()
            learning=false; learnEpoch=learnEpoch+1
            updateLearnButtons()
            status.Text="Touch gespeichert | KillAura einschalten."
            print(string.format("[INXV TOUCH] Angriffspunkt %.0f, %.0f",point.X,point.Y))
            if minimized then toggleMin() end
        end,pageConnections)
        -- Learn only a real, manually tapped in-game control; never select a shop button automatically.
        bind(UIS.TouchTap,function(points)
            if not alive or dead or not learning or learningMode~="lock" or #points~=1 then return end
            local p=points[1]
            local obj=lockAt(p)
            if not obj then return end
            local pos,size=obj.AbsolutePosition,obj.AbsoluteSize
            lockControl=obj
            lockOffset=Vector2.new(math.clamp((p.X-pos.X)/size.X,0.1,0.9),math.clamp((p.Y-pos.Y)/size.Y,0.1,0.9))
            touchPoint=Vector2.new(p.X,p.Y)
            touchView=currentView()
            learning=false; learnEpoch=learnEpoch+1
            updateLearnButtons()
            status.Text="Angriffstaste gespeichert | KillAura einschalten."
            print("[INXV LOCK] Manuell gewählt: "..obj:GetFullName())
            if minimized then toggleMin() end
        end,pageConnections)
        local function repeatTouch(runEpoch)
            if not touchPoint then return false end
            if currentView()~=touchView then
                setAura(false)
                touchPoint=nil; touchView=nil; lockControl=nil; lockOffset=nil
                updateLearnButtons()
                status.Text="Bildschirm geändert | Touch neu lernen."
                return true
            end
            if not minimized then status.Text="Für Touch-Modus Hub minimieren."; return true end
            local p=touchPoint
            if lockControl then
                if not lockAllowed(lockControl) or not lockOffset then
                    status.Text="Lock pausiert | Angriffstaste nicht sichtbar."; return true
                end
                local pos,size=lockControl.AbsolutePosition,lockControl.AbsoluteSize
                p=pos+Vector2.new(size.X*lockOffset.X,size.Y*lockOffset.Y)
                if lockAt(p)~=lockControl then status.Text="Lock pausiert | Taste verdeckt."; return true end
            elseif not clearWorldPoint(p) then status.Text="Touch pausiert | UI am Angriffspunkt."; return true end
            local ok,err=pcall(function()
                touchService=touchService or game:GetService("VirtualInputManager")
                touchService:SendTouchEvent(touchId,Enum.UserInputState.Begin.Value,p.X,p.Y)
                touchHeld=p
                task.wait(0.016)
                releaseTouch()
            end)
            releaseTouch()
            if not alive or dead or epoch~=runEpoch then return true end
            if not ok then
                setAura(false)
                status.Text="Touch nicht verfügbar | Log prüfen."
                warn("[INXV TOUCH] "..tostring(err))
            else
                attackCount=attackCount+1
                recentAttempts[#recentAttempts+1]=os.clock()
                status.Text=lockControl and "Lock-Angriff gesendet | Spiel entscheidet Ziel" or "Touch-Angriff gesendet | Treffer unbestätigt"
                count.Text="Versuche: "..attackCount.." | CPS: "..attemptsPerSecond().." / 20"
            end
            return true
        end
        auraBtn=ctx.button(panel,"KILLAURA: AUS",12,0,270,46,function()
            setAura(not enabled)
            if enabled and touchPoint and not minimized then toggleMin() end
        end,pageConnections,C.card)
        touchBtn=ctx.button(panel,"TOUCH LERNEN",12,0,100,44,function() learnTouch("world") end,pageConnections,C.card)
        touchBtn.TextSize=11
        lockBtn=ctx.button(panel,"LOCK LERNEN",12,0,100,44,function() learnTouch("lock") end,pageConnections,C.purple,C.bg)
        lockBtn.TextSize=11
        diagBtn=ctx.button(panel,"DIAGNOSE: AUS",12,0,130,44,startDiagnostic,pageConnections,C.card)
        diagBtn.TextSize=12
        -- Hold-to-repeat on the manually calibrated native attack control.
        local rapidBtn,rapidModeBtn
        local function rapidStopInput()
            rapid.input=nil; rapid.budget=0
        end
        setRapid=function(v)
            if v and (auto.active or auto.pending) then setAuto(false) end
            rapidStopInput()
            if v and (not lockControl or not lockAllowed(lockControl) or not lockOffset or not touchPoint or currentView()~=touchView) then
                -- Prefer the exact native control previously identified in this experience.
                local gameGui=pg:FindFirstChild("Game")
                local touchGui=gameGui and gameGui:FindFirstChild("Touch")
                local attack=touchGui and touchGui:FindFirstChild("Attack")
                if attack and attack:IsA("GuiButton") and lockAllowed(attack) then
                    lockControl=attack
                    lockOffset=Vector2.new(0.5,0.5)
                    touchPoint=attack.AbsolutePosition+attack.AbsoluteSize*0.5
                    touchView=currentView()
                    updateLearnButtons()
                    print("[INXV RAPID] Angriff erkannt: "..attack:GetFullName())
                else
                    rapid.enabled=false
                    rapidBtn.Text="100 CPS: AUS"
                    rapidBtn.TextColor3=C.white
                    status.Text="Zuerst LOCK LERNEN und Angriffstaste antippen."
                    return
                end
            end
            if v and (learning or diagnosing or movementProbe) then
                status.Text="Lernen / Diagnose zuerst beenden."; return
            end
            if v and (type(firesignal)~="function" or not lockControl:IsA("GuiButton")) then
                rapid.enabled=false
                rapidBtn.Text="100 CPS: AUS"
                rapidBtn.TextColor3=C.white
                status.Text="Klick-Event nicht verfügbar | GuiButton benötigt"
                return
            end
            if v and enabled then setAura(false) end
            rapid.enabled=v
            rapid.total=0; rapid.lastLog=0; table.clear(rapid.stamps)
            rapidBtn.Text=v and "100 CPS: AN" or "100 CPS: AUS"
            rapidBtn.TextColor3=v and C.green or C.white
            status.Text=v and ("Angriff halten | "..rapid.mode.." | 100 CPS Ziel") or "Rapid Fire aus"
            if v and not minimized then toggleMin() end
        end
        rapidBtn=ctx.button(panel,"100 CPS: AUS",12,0,100,44,function() setRapid(not rapid.enabled) end,pageConnections,C.card)
        rapidBtn.TextSize=11
        rapidModeBtn=ctx.button(panel,"EVENT: PRESS",12,0,100,24,function()
            rapidStopInput()
            rapid.mode=rapid.mode=="Press" and "Click" or (rapid.mode=="Click" and "Activated" or "Press")
            rapidModeBtn.Text=rapid.mode=="Activated" and "EVENT: ACTIVATE" or ("EVENT: "..string.upper(rapid.mode))
            status.Text="Angriffs-Event: "..rapid.mode.." | keine Touch-Simulation"
        end,pageConnections,C.card,C.cyan)
        rapidModeBtn.TextSize=10
        bind(UIS.TouchStarted,function(input)
            if not alive or dead or not rapid.enabled or rapid.dispatch or rapid.input or not minimized then return end
            if currentView()~=touchView or not lockControl then return end
            local p=Vector2.new(input.Position.X,input.Position.Y)
            if lockAt(p)~=lockControl then return end
            rapid.input=input; rapid.budget=0; rapid.lastLog=os.clock()
            print("[INXV RAPID] Hold start | "..rapid.mode)
        end,pageConnections)
        bind(UIS.TouchEnded,function(input)
            if rapid.input==input then
                rapidStopInput()
                print("[INXV RAPID] Hold stop | Versuche gesamt: "..rapid.total.." | Treffer unbestaetigt")
            end
        end,pageConnections)
        bind(UIS.TouchMoved,function(input)
            if rapid.input~=input then return end
            local p=Vector2.new(input.Position.X,input.Position.Y)
            if lockAt(p)~=lockControl then rapidStopInput() end
        end,pageConnections)
        bind(UIS.WindowFocusReleased,function() rapidStopInput() end,pageConnections)
        bind(game:GetService("RunService").Heartbeat,function(dt)
            if not alive or dead or not rapid.enabled or not rapid.input or rapid.dispatch then return end
            if not minimized or currentView()~=touchView or not lockControl or not lockAllowed(lockControl) or not lockOffset then
                rapidStopInput(); return
            end
            if rapid.input.UserInputState==Enum.UserInputState.End or rapid.input.UserInputState==Enum.UserInputState.Cancel then rapidStopInput(); return end
            local pos,size=lockControl.AbsolutePosition,lockControl.AbsoluteSize
            local p=pos+Vector2.new(size.X*lockOffset.X,size.Y*lockOffset.Y)
            if lockAt(p)~=lockControl then rapidStopInput(); return end
            rapid.budget=math.min(4,rapid.budget+math.min(dt,0.04)*100)
            local pulses=math.floor(rapid.budget)
            rapid.budget=rapid.budget-pulses
            if pulses==0 then return end
            local now=os.clock()
            while rapid.stamps[1] and now-rapid.stamps[1]>=1 do table.remove(rapid.stamps,1) end
            pulses=math.min(pulses,100-#rapid.stamps)
            rapid.dispatch=true
            local ok,err=pcall(function()
                local control=lockControl
                assert(control:IsA("GuiButton"),"Kein GuiButton")
                for _=1,pulses do
                    if not rapid.enabled or not rapid.input or not alive or dead or lockControl~=control then break end
                    if rapid.mode=="Press" then
                        -- Dispatch only this selected control; no new touch or remote calls.
                        firesignal(control.MouseButton1Down,p.X,p.Y)
                        firesignal(control.MouseButton1Up,p.X,p.Y)
                    elseif rapid.mode=="Click" then
                        firesignal(control.MouseButton1Click)
                    else
                        firesignal(control.Activated,rapid.input,1)
                    end
                    rapid.total=rapid.total+1
                    rapid.stamps[#rapid.stamps+1]=os.clock()
                end
            end)
            rapid.dispatch=false
            if not ok then
                setRapid(false)
                status.Text="Rapid Fire nicht verfügbar | Log prüfen"
                warn("[INXV RAPID] "..tostring(err))
                return
            end
            count.Text="Rapid: "..#rapid.stamps.." / 100 CPS | Versuche: "..rapid.total
            if now-rapid.lastLog>=1 then
                rapid.lastLog=now
                print("[INXV RAPID] "..rapid.mode.." | Versuche/s: "..#rapid.stamps.." | Gesamt: "..rapid.total.." | Treffer unbestaetigt")
            end
        end,pageConnections)
        -- Standalone movement toggle; no direct position or attack writes.
        local followRange=10
        local behindDistance=3
        local followOrigin,followView,followRadius=nil,nil,nil
        local followLearnInput,followLearnStart,followLearnMax=nil,nil,0
        local followLearnToken=0
        local moveService,moveHeld,moveLast=nil,false,nil
        local moveTouchId=987655
        local progressPos,progressTime=nil,0
        local function releaseMove()
            if moveHeld and moveService and moveLast then
                pcall(function() moveService:SendTouchEvent(moveTouchId,Enum.UserInputState.End.Value,moveLast.X,moveLast.Y) end)
            end
            moveHeld=false; moveLast=nil; progressPos=nil; progressTime=0
        end
        local lastFollowStatus=nil
        local lastFollowLog=0
        local modelCache={}
        local tpIcon=make("TextButton",safe,{
            Name="TPLockIcon",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-14,0.40,0),
            Size=UDim2.fromOffset(48,48),BackgroundColor3=C.card,BorderSizePixel=0,
            AutoButtonColor=false,Text="",ZIndex=24
        })
        corner(tpIcon,24)
        local tpStroke=stroke(tpIcon,C.muted,1.5)
        local targetCircle=make("Frame",tpIcon,{
            AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.44),
            Size=UDim2.fromOffset(18,18),BackgroundTransparency=1,ZIndex=25
        })
        corner(targetCircle,9)
        local targetStroke=stroke(targetCircle,C.white,1.8)
        local targetDot=make("Frame",targetCircle,{
            AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
            Size=UDim2.fromOffset(5,5),BackgroundColor3=C.white,BorderSizePixel=0,ZIndex=26
        })
        corner(targetDot,3)
        local tpText=label(tpIcon,"FL",0,30,48,13,9,C.white,Enum.Font.GothamBold)
        tpText.TextXAlignment=Enum.TextXAlignment.Center; tpText.ZIndex=26
        local tpHint=make("TextLabel",tpIcon,{
            AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,1,4),
            Size=UDim2.fromOffset(148,24),BackgroundColor3=C.bg,BackgroundTransparency=0.18,
            BorderSizePixel=0,Text="",TextColor3=C.white,TextSize=10,
            Font=Enum.Font.GothamMedium,Visible=false,ZIndex=24
        })
        corner(tpHint,7)
        local function reportFollow(short,detail)
            tpHint.Text=short
            tpHint.Visible=followEnabled or followLearning or short=="Fehler" or short=="Neu lernen"
            status.Text="Follow Lock | "..detail
            if lastFollowStatus~=detail and os.clock()-lastFollowLog>=0.5 then
                lastFollowStatus=detail; lastFollowLog=os.clock()
                print("[INXV FOLLOW] "..detail)
            end
        end
        local followButton
        local function paintTP(acquired)
            if not tpIcon.Parent then return end
            local tint=(followEnabled or followLearning) and (acquired and C.green or C.cyan) or C.muted
            tpIcon.BackgroundColor3=(followEnabled or followLearning) and Color3.fromRGB(25,65,57) or C.card
            tpStroke.Color=tint; targetStroke.Color=tint; targetDot.BackgroundColor3=tint; tpText.TextColor3=tint
            if followButton then followButton.Text=followLearning and "JOYSTICK LERNEN" or (followEnabled and "FOLLOW: AN" or "FOLLOW: AUS") end
        end
        local function joystickPoint(p)
            local view=currentView()
            return p.X>=0 and p.X<=view.X*0.44 and p.Y>=view.Y*0.48 and p.Y<=view.Y and menuClear()
        end
        local function joystickSafe(p)
            if not joystickPoint(p) then return false end
            local ok,objects=pcall(function() return pg:GetGuiObjectsAtPosition(p.X,p.Y) end)
            if not ok then return false end
            for _,obj in ipairs(objects) do
                if obj:IsDescendantOf(gui) then return false end
                local item=obj
                while item and item~=pg do
                    local name=norm(item.Name)
                    if name:find("shop",1,true) or name:find("purchase",1,true) or name:find("robux",1,true) or name:find("claim",1,true) or name:find("buy",1,true) then return false end
                    if item:IsA("GuiButton") then
                        local n=norm(item.Name)
                        if not (n:find("joystick",1,true) or n:find("thumbstick",1,true) or n:find("move",1,true)) then return false end
                    end
                    item=item.Parent
                end
            end
            return true
        end
        setFollow=function(v,reason)
            if v and auto.active then setAuto(false) end
            if not v and auto.pending then auto.pending=false; if auto.paint then auto.paint() end end
            if v and movementProbe then stopMovementProbe(false) end
            if v and (learning or diagnosing) then status.Text="Diagnose / Lernen zuerst beenden."; return end
            if v and enabled then setAura(false) end
            releaseMove()
            followLearnToken=followLearnToken+1
            followLearning=false; followLearnInput=nil; followLearnStart=nil; followLearnMax=0
            followEnabled=false
            lastFollowStatus=nil; lastFollowLog=-math.huge
            if v then
                if not minimized then toggleMin() end
                if followOrigin and currentView()==followView then
                    followEnabled=true
                    paintTP(false)
                    reportFollow("Suche...","Aktiv | 10 Studs | manuell schlagen")
                else
                    followOrigin=nil; followView=nil; followRadius=nil
                    followLearning=true
                    paintTP(false)
                    reportFollow("Joystick ziehen","Linken Joystick einmal normal ziehen und loslassen.")
                    local token=followLearnToken
                    task.delay(15,function()
                        if alive and not dead and followLearning and token==followLearnToken then
                            setFollow(false,"Joystick nicht erkannt | erneut antippen")
                        end
                    end)
                end
            else
                paintTP(false)
                reportFollow(reason and "Fehler" or "AUS",reason or "Aus")
            end
        end
        bind(UIS.TouchStarted,function(input)
            if not alive or dead or not followLearning or followLearnInput then return end
            local p=Vector2.new(input.Position.X,input.Position.Y)
            if not joystickSafe(p) then return end
            followLearnInput=input; followLearnStart=p; followLearnMax=0
        end,pageConnections)
        bind(UIS.TouchMoved,function(input)
            if not followLearning or input~=followLearnInput or not followLearnStart then return end
            local p=Vector2.new(input.Position.X,input.Position.Y)
            followLearnMax=math.max(followLearnMax,(p-followLearnStart).Magnitude)
        end,pageConnections)
        bind(UIS.TouchEnded,function(input)
            if not followLearning or input~=followLearnInput or not followLearnStart then return end
            local p=Vector2.new(input.Position.X,input.Position.Y)
            local distance=math.max(followLearnMax,(p-followLearnStart).Magnitude)
            local origin=followLearnStart
            followLearnInput=nil; followLearnStart=nil; followLearnMax=0
            if distance<15 then return end
            followOrigin=origin; followView=currentView()
            followRadius=math.clamp(distance,24,math.min(70,followView.Y*0.18))
            print(string.format("[INXV FOLLOW] Joystick gelernt | X %.0f Y %.0f | Radius %.0f",origin.X,origin.Y,followRadius))
            if auto.pending then
                auto.pending=false
                setFollow(false)
                setAuto(true)
            else
                setFollow(true)
            end
        end,pageConnections)
        bind(tpIcon.Activated,function() if alive and not dead then setFollow(not (followEnabled or followLearning)) end end,pageConnections)
        followButton=ctx.button(panel,"FOLLOW: AUS",12,0,100,40,function() setFollow(not (followEnabled or followLearning)) end,pageConnections,C.card)
        followButton.TextSize=11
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
        local function followStep()
            if not followOrigin or currentView()~=followView then
                followOrigin=nil; followView=nil; followRadius=nil
                setFollow(false,"Bildschirm geändert | Joystick neu lernen")
                return
            end
            if not minimized or not menuClear() then
                releaseMove(); paintTP(false); reportFollow("Pausiert","Menü geöffnet"); return
            end
            local c,r,h=resolvePlayer(player)
            if not c or not r or (h and h.Health<=0) then
                releaseMove(); paintTP(false); reportFollow("Kein Modell","Warte auf aktives Spielermodell"); return
            end
            local closest,closestRoot=nil,nil
            local best=followRange+0.001
            for _,p in ipairs(Players:GetPlayers()) do
                if p~=player then
                    local m,tr=resolvePlayer(p)
                    if m and tr and m~=c and not m:FindFirstChildOfClass("ForceField") then
                        local d=(tr.Position-r.Position).Magnitude
                        if d<best then best=d; closest=m; closestRoot=tr end
                    end
                end
            end
            if not closestRoot then
                releaseMove(); paintTP(false); reportFollow("Suche...","Kein Spieler innerhalb 10 Studs"); return
            end
            local look=closestRoot.CFrame.LookVector
            local flat=Vector3.new(look.X,0,look.Z)
            if flat.Magnitude<0.001 then releaseMove(); return end
            local dest=closestRoot.Position-flat.Unit*behindDistance
            local offset=dest-r.Position
            local delta=Vector3.new(offset.X,0,offset.Z)
            if delta.Magnitude<0.8 then
                releaseMove(); paintTP(true); reportFollow("Hinter Gegner","Zielposition erreicht | manuell schlagen"); return
            end
            if math.abs(offset.Y)>4 then
                releaseMove(); paintTP(false); reportFollow("Höhenunterschied","Ziel nicht auf gleicher Ebene"); return
            end
            local ray=RaycastParams.new()
            ray.FilterType=Enum.RaycastFilterType.Exclude
            ray.FilterDescendantsInstances={c,closest}
            ray.RespectCanCollide=true
            if WS:Raycast(r.Position,delta,ray) then
                releaseMove(); paintTP(false); reportFollow("Weg blockiert","Kollision auf dem Weg"); return
            end
            local camera=WS.CurrentCamera
            if not camera then releaseMove(); return end
            local forward=camera.CFrame.LookVector
            forward=Vector3.new(forward.X,0,forward.Z)
            if forward.Magnitude<0.01 then releaseMove(); reportFollow("Kamera drehen","Horizontale Richtung fehlt"); return end
            forward=forward.Unit
            local right=Vector3.new(-forward.Z,0,forward.X)
            local direction=delta.Unit
            local strength=math.clamp(delta.Magnitude/3,0.40,1)
            local point=followOrigin+Vector2.new(direction:Dot(right),-direction:Dot(forward))*followRadius*strength
            point=Vector2.new(math.clamp(point.X,1,followView.X*0.44),math.clamp(point.Y,followView.Y*0.48,followView.Y-2))
            if not joystickSafe(followOrigin) then releaseMove(); reportFollow("Pausiert","Joystick-Bereich verdeckt"); return end
            local ok,err=pcall(function()
                moveService=moveService or game:GetService("VirtualInputManager")
                if not moveHeld then
                    moveService:SendTouchEvent(moveTouchId,Enum.UserInputState.Begin.Value,followOrigin.X,followOrigin.Y)
                    moveHeld=true; moveLast=followOrigin
                    progressPos=r.Position; progressTime=os.clock()
                end
                if (point-moveLast).Magnitude>1 then
                    moveService:SendTouchEvent(moveTouchId,Enum.UserInputState.Change.Value,point.X,point.Y)
                    moveLast=point
                end
            end)
            if not ok then
                releaseMove(); setFollow(false,"Joystick-Simulation nicht verfügbar")
                warn("[INXV FOLLOW] "..tostring(err)); return
            end
            if progressPos and (r.Position-progressPos).Magnitude>=0.5 then
                progressPos=r.Position; progressTime=os.clock()
            elseif progressPos and os.clock()-progressTime>=1.8 then
                setFollow(false,"Keine Bewegung durch Joystick | neu lernen")
                followOrigin=nil; followView=nil; followRadius=nil
                return
            end
            paintTP(true)
            reportFollow("Folgt Gegner","Normale Laufsteuerung | manuell schlagen")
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
            count.Text=string.format("Versuche: %d | HP-Rückgänge: %d",auto.tries,auto.changes)
            local now=os.clock()
            if auto.lastState~=detail and (not auto.lastLog or now-auto.lastLog>=0.75) then
                auto.lastState=detail; auto.lastLog=now
                print("[INXV AUTOPLAY] "..detail)
            end
        end
        auto.releaseAttack=function()
            local p=auto.attackPoint
            auto.attackPoint=nil
            if p and auto.input then
                pcall(function() auto.input:SendTouchEvent(987657,Enum.UserInputState.End.Value,p.X,p.Y) end)
            end
        end
        auto.stopMotion=function()
            releaseMove()
            auto.releaseAttack()
            auto.walkSince=nil
            auto.walkPos=nil
        end
        auto.control=function()
            if lockControl and lockOffset and currentView()==touchView and lockAllowed(lockControl) then return true end
            local gameGui=pg:FindFirstChild("Game")
            local touchGui=gameGui and gameGui:FindFirstChild("Touch")
            local attack=touchGui and touchGui:FindFirstChild("Attack")
            if not attack or not attack:IsA("GuiButton") or not lockAllowed(attack) then return false end
            lockControl=attack
            lockOffset=Vector2.new(0.5,0.5)
            touchPoint=attack.AbsolutePosition+attack.AbsoluteSize*0.5
            touchView=currentView()
            updateLearnButtons()
            return true
        end
        setAuto=function(v)
            local wasPending=auto.pending
            auto.active=false; auto.pending=false
            auto.stopMotion()
            auto.target=nil; auto.hp=nil; auto.engaged=nil; auto.lastState=nil; auto.lastLog=nil
            auto.chaseSince=nil; auto.bestDistance=nil
            if wasPending and followLearning then setFollow(false) end
            if not v then
                auto.paint()
                status.Text="Auto Play aus"
                return
            end
            if learning or diagnosing or movementProbe then
                auto.paint(); status.Text="Lernen / Diagnose zuerst beenden."; return
            end
            if enabled then setAura(false) end
            if rapid.enabled then setRapid(false) end
            if followEnabled or followLearning then setFollow(false) end
            if not auto.control() then
                auto.paint(); status.Text="Auto Play: zuerst LOCK LERNEN."; return
            end
            if not followOrigin or currentView()~=followView then
                auto.pending=true
                setFollow(true)
                auto.paint()
                auto.hint.Text="Joystick einmal ziehen"
                return
            end
            auto.active=true
            auto.tries=0; auto.changes=0; auto.blocked={}
            auto.nextScan=0; auto.nextAttack=0; auto.attackDelay=0.35
            auto.retreatUntil=0; auto.lastProgress=os.clock()
            auto.paint()
            if not minimized then toggleMin() end
            auto.report("Suche...","Aktiv | normale Spielsteuerung")
        end
        auto.btn=ctx.button(panel,"AUTO PLAY: AUS",12,0,128,30,function() setAuto(not (auto.active or auto.pending)) end,pageConnections,C.card,C.cyan)
        auto.btn.TextSize=10
        bind(auto.icon.Activated,function() if alive and not dead then setAuto(not (auto.active or auto.pending)) end end,pageConnections)
        bind(UIS.WindowFocusReleased,function() if auto.active or auto.pending then setAuto(false) end end,pageConnections)
        auto.health=function(h)
            if h and h.MaxHealth>0 then return h.Health/h.MaxHealth end
            return nil
        end
        auto.pick=function(c,r)
            local best,bestScore=nil,math.huge
            local now=os.clock()
            for _,p in ipairs(Players:GetPlayers()) do
                if p~=player and (auto.blocked[p] or 0)<=now then
                    local model,tr,h=resolvePlayer(p)
                    if model and tr and model~=c and not model:FindFirstChildOfClass("ForceField") then
                        local offset=tr.Position-r.Position
                        local d=offset.Magnitude
                        if d<=auto.range and d>0.1 and math.abs(offset.Y)<5 then
                            local hp=auto.health(h)
                            local score=d+(hp or 0.65)*7
                            local ray=RaycastParams.new()
                            ray.FilterType=Enum.RaycastFilterType.Exclude
                            ray.FilterDescendantsInstances={c,model}
                            ray.RespectCanCollide=true
                            if WS:Raycast(r.Position,offset,ray) then score=score+12 end
                            if auto.target and auto.target.player==p then score=score-6 end
                            if score<bestScore then bestScore=score; best={player=p,model=model,root=tr,h=h} end
                        end
                    end
                end
            end
            return best
        end
        auto.skip=function(reason)
            if auto.target then auto.blocked[auto.target.player]=os.clock()+5 end
            auto.target=nil; auto.hp=nil; auto.engaged=nil; auto.nextScan=0
            auto.chaseSince=nil; auto.bestDistance=nil
            auto.stopMotion()
            auto.report("Zielwechsel",reason)
        end
        auto.walk=function(c,r,model,delta)
            local flat=Vector3.new(delta.X,0,delta.Z)
            if flat.Magnitude<0.7 then releaseMove(); auto.walkSince=nil; return true end
            local camera=WS.CurrentCamera
            if not camera or not joystickSafe(followOrigin) then releaseMove(); return false end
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
            local strength=math.clamp(flat.Magnitude/3,0.40,1)
            local point=followOrigin+Vector2.new(dir:Dot(right),-dir:Dot(f))*followRadius*strength
            point=Vector2.new(math.clamp(point.X,1,followView.X*0.44),math.clamp(point.Y,followView.Y*0.48,followView.Y-2))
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
            if auto.attackPoint and now>=auto.releaseAt then auto.releaseAttack() end
            if not minimized or not menuClear() then
                auto.stopMotion(); auto.engaged=nil; auto.chaseSince=nil; auto.bestDistance=nil
                auto.report("Pause","Menü geöffnet"); return
            end
            if not followOrigin or currentView()~=followView then setAuto(false); status.Text="Auto Play: Joystick neu lernen."; return end
            if not auto.control() then auto.stopMotion(); auto.engaged=nil; auto.report("Pause","Angriffstaste nicht sichtbar"); return end
            local c,r,h=resolvePlayer(player)
            if not c or not r or (h and h.Health<=0) then
                auto.stopMotion(); auto.target=nil; auto.hp=nil; auto.engaged=nil; auto.nextScan=0
                auto.report("Respawn","Warte auf Spielfigur"); return
            end
            if auto.char~=c then auto.char=c; auto.target=nil; auto.hp=nil; auto.engaged=nil; auto.nextScan=0 end
            local t=auto.target
            if now>=auto.nextScan or (t and not t.root.Parent) then
                auto.nextScan=now+0.20
                local picked=auto.pick(c,r)
                if not t or not picked or picked.player~=t.player or picked.model~=t.model then
                    auto.releaseAttack()
                    auto.hp=picked and picked.h and picked.h.Health or nil
                    auto.engaged=nil; auto.attackDelay=0.35
                    auto.chaseSince=nil; auto.bestDistance=nil
                    auto.lastProgress=now
                end
                auto.target=picked; t=picked
            end
            if not t or not t.root.Parent or (t.h and t.h.Health<=0) then
                auto.stopMotion(); auto.target=nil; auto.engaged=nil; auto.report("Suche...","Kein erreichbarer Gegner"); return
            end
            local offset=t.root.Position-r.Position
            local d=offset.Magnitude
            local flat=Vector3.new(offset.X,0,offset.Z)
            local hp=t.h and t.h.Health or nil
            if hp and auto.hp and hp<auto.hp then
                auto.changes=auto.changes+1; auto.lastProgress=now
                auto.attackDelay=math.max(0.25,auto.attackDelay-0.025)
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
            if d>auto.reach or math.abs(offset.Y)>3 or not lineClear then
                auto.releaseAttack(); auto.engaged=nil
                if not auto.bestDistance or d<auto.bestDistance-0.8 then
                    auto.bestDistance=d; auto.chaseSince=now
                end
                if flat.Magnitude<0.7 or (auto.chaseSince and now-auto.chaseSince>5) or not auto.walk(c,r,t.model,offset) then
                    auto.skip("Weg blockiert / kein Lauf-Fortschritt"); return
                end
                auto.report("Verfolgt "..t.player.Name,string.format("Verfolgen | %.1f Studs",d)); return
            end
            releaseMove(); auto.walkSince=nil; auto.walkPos=nil
            auto.chaseSince=nil; auto.bestDistance=nil
            if not auto.engaged then auto.engaged=now; auto.lastProgress=now; auto.nextAttack=now end
            if hp and now-auto.lastProgress>3 then auto.skip("Keine beobachtete HP-Änderung"); return end
            if not hp and now-auto.engaged>5 then auto.skip("Keine HP-Daten | nächstes Ziel"); return end
            if now>=auto.nextAttack and not auto.attackPoint then
                local pos,size=lockControl.AbsolutePosition,lockControl.AbsoluteSize
                local p=pos+Vector2.new(size.X*lockOffset.X,size.Y*lockOffset.Y)
                if lockAt(p)~=lockControl then auto.report("Pause","Angriffstaste verdeckt"); return end
                auto.input=auto.input or game:GetService("VirtualInputManager")
                auto.attackPoint=p; auto.releaseAt=now+0.045
                auto.input:SendTouchEvent(987657,Enum.UserInputState.Begin.Value,p.X,p.Y)
                auto.tries=auto.tries+1
                if hp and now-auto.lastProgress>1.25 then auto.attackDelay=math.min(0.6,auto.attackDelay+0.035) end
                auto.nextAttack=now+auto.attackDelay
            end
            auto.report("Angriff "..t.player.Name,hp and "Angriff | HP beobachten" or "Angriff | HP nicht verfügbar")
        end
        auto.paint()
        -- Read-only movement probe: compare local-player model parts during manual walking.
        local movementBtn
        local probeEntries={}
        local probeStart=0
        local probeCameraStart=nil
        local probeCameraTravel=0
        local probeCameraLast=nil
        local probeDuration=10
        local function captureMovementCandidates()
            local seenParts={}
            local seenModels={}
            local function addModel(model)
                if not model or not model:IsA("Model") or seenModels[model] or not model:IsDescendantOf(WS) then return end
                seenModels[model]=true
                if not ownedModel(model,player) then return end
                local root=rootOf(model)
                local function addPart(part)
                    if not part or not part:IsA("BasePart") or seenParts[part] or #probeEntries>=160 then return end
                    seenParts[part]=true
                    probeEntries[#probeEntries+1]={part=part,model=model,start=part.Position,last=part.Position,travel=0,net=0}
                end
                addPart(root)
                for _,obj in ipairs(model:GetDescendants()) do
                    if #probeEntries>=160 then break end
                    if obj:IsA("BasePart") and not obj:FindFirstAncestorOfClass("Accessory") and not obj:FindFirstAncestorOfClass("Tool") then addPart(obj) end
                end
            end
            addModel(player.Character)
            for _,obj in ipairs(WS:GetDescendants()) do
                if #probeEntries>=160 then break end
                if obj:IsA("Model") and ownedModel(obj,player) then addModel(obj) end
            end
            local camera=WS.CurrentCamera
            local subject=camera and camera.CameraSubject
            print("[INXV MOVE] Character: "..(player.Character and player.Character:GetFullName() or "nil"))
            print("[INXV MOVE] CameraSubject: "..(subject and subject:GetFullName() or "nil"))
            print("[INXV MOVE] Eigene Teile: "..#probeEntries)
        end
        stopMovementProbe=function(showResult)
            movementProbe=false
            if movementBtn then movementBtn.Text="BEWEGUNG TESTEN" end
            if not showResult then
                table.clear(probeEntries)
                tpHint.Visible=false
                return
            end
            table.sort(probeEntries,function(x,y) return x.net>y.net end)
            print(string.format("[INXV MOVE] Kamera bewegt: %.1f Studs | geprüfte eigene Teile: %d",probeCameraTravel,#probeEntries))
            for index,entry in ipairs(probeEntries) do
                if index>6 then break end
                local part=entry.part
                if part.Parent then
                    print(string.format("[INXV MOVE] %s | netto %.1f | Weg %.1f | Anchored=%s",
                        part:GetFullName(),entry.net,entry.travel,tostring(part.Anchored)))
                end
            end
            local best=probeEntries[1]
            local result=best and best.net>=2 and "Modell bewegt" or "Kein bewegtes Modell"
            tpHint.Text=result.." | Log"
            tpHint.Visible=true
            status.Text="Bewegungstest fertig | Log öffnen."
            count.Text=string.format("Teile: %d | Kamera: %.1f Studs",#probeEntries,probeCameraTravel)
            table.clear(probeEntries)
        end
        local function startMovementProbe()
            if auto.active or auto.pending then setAuto(false) end
            if rapid.enabled then setRapid(false) end
            if movementProbe then stopMovementProbe(true); return end
            if followEnabled or followLearning then setFollow(false) end
            if enabled then setAura(false) end
            if diagnosing then clearDiagnostic() end
            learning=false; learnEpoch=learnEpoch+1
            updateLearnButtons()
            table.clear(probeEntries)
            captureMovementCandidates()
            local camera=WS.CurrentCamera
            probeCameraStart=camera and camera.CFrame.Position
            probeCameraLast=probeCameraStart
            probeCameraTravel=0
            probeStart=os.clock()
            movementProbe=true
            movementBtn.Text="TEST STOPPEN"
            tpHint.Visible=true; tpHint.Text="10 s normal laufen"
            status.Text="Bewegungstest: normal laufen, nicht zuschlagen."
            if not minimized then toggleMin() end
        end
        local function movementProbeStep()
            for _,entry in ipairs(probeEntries) do
                if entry.part.Parent then
                    local pos=entry.part.Position
                    entry.travel=entry.travel+(pos-entry.last).Magnitude
                    entry.net=(pos-entry.start).Magnitude
                    entry.last=pos
                end
            end
            local camera=WS.CurrentCamera
            if camera then
                local pos=camera.CFrame.Position
                if probeCameraLast then probeCameraTravel=probeCameraTravel+(pos-probeCameraLast).Magnitude end
                probeCameraLast=pos
            end
            local left=probeDuration-(os.clock()-probeStart)
            if left<=0 then stopMovementProbe(true); return end
            tpHint.Text=math.ceil(left).." s normal laufen"
        end
        movementBtn=ctx.button(panel,"BEWEGUNG TESTEN",12,0,120,40,startMovementProbe,pageConnections,C.card,C.cyan)
        movementBtn.TextSize=10
        local externalScripts={
            {name="yt",url="https://raw.githubusercontent.com/NoLimit030/nolimit/refs/heads/main/nolimitFertig",info="Auto Combat / ESP | als keyless gelistet"},
            {name="RenrenHub V3",url="https://raw.githubusercontent.com/rendays666/renrenscript/refs/heads/main/renrenhub%20%2B1UPGRADE%20per%20kill.lua",info="Aim Lock / ESP | verschleierter Fremdcode"},
            {name="Shaman Mobile",url="https://raw.githubusercontent.com/shamancodes/shaman/main/l",info="Mobile Loader | Key-Pflicht und Sicherheit ungeprüft"}
        }
        local externalBusy=false
        local selectedExternal=nil
        local externalShade=make("Frame",safe,{
            Name="UpgradeExternalShade",Size=UDim2.fromScale(1,1),
            BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=0.36,
            BorderSizePixel=0,Active=true,Visible=false,ZIndex=30
        })
        local externalWindow=make("Frame",externalShade,{
            Name="ExternalScripts",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
            Size=UDim2.fromOffset(344,322),BackgroundColor3=C.bg,BorderSizePixel=0,Active=true,ZIndex=31
        })
        corner(externalWindow,20); stroke(externalWindow,C.border)
        local externalScale=make("UIScale",externalWindow,{Scale=1})
        local extTitle=label(externalWindow,"Keyless Scripts",14,8,265,30,18,C.white,Enum.Font.GothamBold)
        local extWarning=label(externalWindow,"Fremdcode: Sicherheit und Kompatibilität mit deiner Spielversion nicht bestätigt. Kein automatischer Start.",14,43,316,44,11,C.muted)
        extWarning.TextWrapped=true
        local extStatus=label(externalWindow,"Wähle einen Hub aus.",14,230,316,35,11,C.cyan)
        extStatus.TextWrapped=true
        local extRows={}
        local extStart
        local function setExternalOpen(v)
            externalShade.Visible=v
            if v then
                local view=viewport()
                externalScale.Scale=math.clamp(math.min(1,(view.X-18)/344,(view.Y-18)/322),0.1,1)
            end
        end
        local function updateExternalSelection()
            for index,btn in ipairs(extRows) do
                local selected=selectedExternal==index
                btn.Text=(selected and "✓  " or "")..externalScripts[index].name
                btn.TextColor3=selected and C.cyan or C.white
            end
            extStart.Text=externalBusy and "Wird geladen ..." or "Fremdcode ausdrücklich starten"
            extStatus.Text=selectedExternal and externalScripts[selectedExternal].info or "Wähle einen Hub aus."
        end
        local extClose=ctx.button(externalWindow,"×",288,8,42,38,function()
            if not externalBusy then setExternalOpen(false) end
        end,pageConnections,C.card,C.red)
        extClose.TextSize=20
        for index,entry in ipairs(externalScripts) do
            local selectedIndex=index
            extRows[index]=ctx.button(externalWindow,entry.name,14,92+(index-1)*46,316,40,function()
                if externalBusy then return end
                selectedExternal=selectedIndex
                updateExternalSelection()
            end,pageConnections,C.card)
        end
        extStart=ctx.button(externalWindow,"Fremdcode ausdrücklich starten",14,272,316,40,function()
            if externalBusy or not selectedExternal or not alive or dead then return end
            local entry=externalScripts[selectedExternal]
            if auto.active or auto.pending then setAuto(false) end
            if rapid.enabled then setRapid(false) end
            if movementProbe then stopMovementProbe(false) end
            externalBusy=true
            updateExternalSelection()
            if followEnabled or followLearning then setFollow(false) end
            if enabled then setAura(false) end
            if diagnosing then clearDiagnostic() end
            learning=false; learnEpoch=learnEpoch+1
            updateLearnButtons()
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
                    extStatus.Text="Laden fehlgeschlagen | Log prüfen"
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
        extStart.TextSize=12
        for _,o in ipairs(externalWindow:GetDescendants()) do
            if o:IsA("GuiObject") then o.ZIndex=32 end
        end
        local scriptsBtn=ctx.button(panel,"Keyless Scripts",12,0,130,44,function()
            if externalBusy then return end
            selectedExternal=nil
            updateExternalSelection()
            setExternalOpen(true)
        end,pageConnections,C.card,C.cyan)
        local back=ctx.button(panel,"Bibliothek",12,0,270,44,function() renderHub() end,pageConnections,C.card)
        paintTP(false)
        layoutPage=function(wide,w,h)
            rect(panel,0,0,w,h)
            rect(heading,12,4,w-148,24)
            rect(rapidModeBtn,w-132,4,120,24)
            rect(note,12,30,w-156,36)
            rect(auto.btn,w-140,31,128,30)
            if wide then
                local slot=(w-64)/6
                rect(auraBtn,12,70,slot,44)
                rect(lockBtn,20+slot,70,slot,44)
                rect(touchBtn,28+2*slot,70,slot,44)
                rect(diagBtn,36+3*slot,70,slot,44)
                rect(followButton,44+4*slot,70,slot,44)
                rect(rapidBtn,52+5*slot,70,slot,44)
                rect(status,12,117,w-24,30)
                rect(count,12,148,w-24,20)
            else
                local half=(w-32)/2
                rect(auraBtn,12,70,half,44)
                rect(lockBtn,20+half,70,half,44)
                rect(touchBtn,12,122,half,44)
                rect(diagBtn,20+half,122,half,44)
                rect(followButton,12,174,half,44)
                rect(rapidBtn,20+half,174,half,44)
                rect(status,12,224,w-24,30)
                rect(count,12,258,w-24,20)
            end
            auraBtn.TextSize=11; diagBtn.TextSize=10
            local third=(w-40)/3
            rect(movementBtn,12,h-46,third,40)
            rect(scriptsBtn,20+third,h-46,third,40)
            rect(back,28+2*third,h-46,third,40)
            scriptsBtn.TextSize=11; back.TextSize=11
        end
        fit()
        local worker=task.spawn(function()
            while alive and not dead do
                local started=os.clock()
                if auto.active then
                    local ok,err=pcall(auto.step)
                    if not ok then
                        setAuto(false)
                        status.Text="Auto Play Fehler | Log prüfen"
                        warn("[INXV AUTOPLAY] "..tostring(err))
                    end
                elseif movementProbe then
                    local ok,err=pcall(movementProbeStep)
                    if not ok then
                        stopMovementProbe(false)
                        warn("[INXV MOVE] "..tostring(err))
                        status.Text="Bewegungstest Fehler | Log prüfen"
                    end
                elseif followEnabled then
                    local ok,err=pcall(followStep)
                    if not ok then
                        setFollow(false,"TP Lock Fehler | Log prüfen")
                        warn("[Inxv TP Lock] "..tostring(err))
                    end
                elseif diagnosing then
                    local c=player.Character
                    local root=c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
                    watchTool(c and c:FindFirstChildOfClass("Tool"))
                    if root and root:IsA("BasePart") then pcall(nearest,c,root) end
                    count.Text="Diagnose | Tool-Events: "..actualActivations
                elseif enabled then
                    local runEpoch=epoch
                    local ok,err=pcall(function()
                        local c=player.Character
                        local h=c and c:FindFirstChildOfClass("Humanoid")
                        local r=c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
                        local tool=c and c:FindFirstChildOfClass("Tool")
                        watchTool(tool)
                        local target=nil
                        -- Native lock chooses its own target. Do not rotate the character in lock mode.
                        if lockControl then
                            note.Text="Spielinterner Gegner-Lock | 20 CPS Ziel"
                            if enabled and alive and not dead and runEpoch==epoch then repeatTouch(runEpoch) end
                            return
                        end
                        -- Scanning is optional: custom character rigs must not block normal input.
                        if c and r and r:IsA("BasePart") and (not h or h.Health>0) then
                            if c~=scanCharacter or r~=scanRoot or os.clock()>=nextTargetScan then
                                scanCharacter=c; scanRoot=r
                                nextTargetScan=os.clock()+scanInterval
                                local scanOK,_,found=pcall(nearest,c,r)
                                targetList=scanOK and found or {}
                                if not scanOK then note.Text="Gegnerscan nicht verfügbar | Angriff unabhängig." end
                            end
                            -- Round-robin across all visible hostile targets, not only the nearest.
                            for _=1,#targetList do
                                targetCursor=targetCursor%#targetList+1
                                local entry=targetList[targetCursor]
                                local targetHumanoid=entry.model:FindFirstChildOfClass("Humanoid")
                                if entry.root.Parent and entry.model.Parent and targetHumanoid and targetHumanoid.Health>0
                                    and not entry.model:FindFirstChildOfClass("ForceField")
                                    and (entry.root.Position-r.Position).Magnitude<=radius then
                                    target=entry.root
                                    break
                                end
                            end
                            if target and h and not h.SeatPart and r.Name=="HumanoidRootPart" then
                                pcall(function()
                                    local point=Vector3.new(target.Position.X,r.Position.Y,target.Position.Z)
                                    if (point-r.Position).Magnitude>0.1 then r.CFrame=CFrame.lookAt(r.Position,point) end
                                end)
                            end
                        else
                            targetList={}; scanCharacter=nil; scanRoot=nil
                            note.Text="Kein Standard-Charakter | Dauerschlag ohne Zielsteuerung."
                        end
                        if not enabled or not alive or dead or runEpoch~=epoch then return end
                        if repeatTouch(runEpoch) then return end
                        local attack=attackButton()
                        if attack and type(firesignal)=="function" then
                            -- Only the normal, uniquely identified visible attack control.
                            firesignal(attack.Activated)
                            attackCount=attackCount+1
                            status.Text="Dauerschlag | Angriffstaste"
                        elseif tool and c and tool.Parent==c and (not h or h.Health>0) then
                            if not tool.Enabled then status.Text="Waffe im Cooldown ..."; return end
                            heldTool=tool
                            tool:Activate()
                            attackCount=attackCount+1
                            task.wait(0.20)
                            releaseTool()
                            if not enabled or runEpoch~=epoch or not alive or dead then return end
                            status.Text=target and "Gegner in Reichweite | Tool-Angriff" or "Dauerschlag | Tool-Angriff"
                        else
                            status.Text=attack and "Angriffstaste erkannt | Executor unterstützt kein firesignal" or "Kein Tool / keine eindeutige Angriffstaste erkannt"
                        end
                        count.Text="Versuche: "..attackCount.." | Tool-Events: "..actualActivations
                    end)
                    if not ok then
                        if alive and not dead then
                            setAura(false)
                            status.Text="Aura-Fehler | Log prüfen"
                            warn("[Inxv] Upgrade per Kill: "..tostring(err))
                        end
                    end
                end
                -- Limit to approximately 20 attack requests per second, including touch hold time.
                local remaining=interval-(os.clock()-started)
                task.wait((enabled or auto.active) and math.max(0.001,remaining) or (diagnosing and 0.20 or 0.10))
            end
        end)
        return function()
            alive=false; enabled=false; epoch=epoch+1
            auto.active=false; auto.pending=false; auto.stopMotion()
            if auto.icon.Parent then auto.icon:Destroy() end
            rapid.enabled=false; rapidStopInput()
            followEnabled=false; followLearning=false; followLearnToken=followLearnToken+1
            releaseMove()
            movementProbe=false
            table.clear(probeEntries)
            if tpIcon.Parent then tpIcon:Destroy() end
            if externalShade.Parent then externalShade:Destroy() end
            learning=false; learnEpoch=learnEpoch+1
            clearDiagnostic()
            releaseTool()
            releaseTouch()
            if observedConnection then observedConnection:Disconnect(); observedConnection=nil end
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
        local names={["drain-water"]="Water",["titan-evolution"]="Titan Evolution",["anime-zombie-arena"]="Zombie Arena",["steal-wild-horse"]="Wild Horse",["dig-empty-desert"]="Desert",["criminal-simulator"]="Criminal",["upgrade-per-kill"]="Upgrade per Kill"}
        local tags={["drain-water"]="WATER",["titan-evolution"]="TITAN",["anime-zombie-arena"]="ZOMBIE",["steal-wild-horse"]="HORSE",["dig-empty-desert"]="DESERT",["criminal-simulator"]="CRIMINAL",["upgrade-per-kill"]="UPGRADE"}
        title.Text=names[m.id] or m.title; subtitle.Text="V 1 1 . 0 BETA   /   "..(tags[m.id] or "GAME")
        activeCleanup=m.build({body=body,button=button,label=label,make=make,colors=C,back=renderHub})
    end)
end
renderHub=function()
    swap("hub",function()
        title.Text="Inxv Hub"; subtitle.Text="V 1 1 . 0 BETA   /   LIBRARY"
        local heading=label(body,"Deine Spiele",2,0,340,27,22,C.white,Enum.Font.GothamBlack)
        local hint=label(body,"Wähle ein verfügbares Modul",3,29,340,20,12,C.muted)
        local library=make("ScrollingFrame",body,{BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,
            ScrollBarImageColor3=C.purple,CanvasSize=UDim2.fromOffset(0,0),ScrollingDirection=Enum.ScrollingDirection.Y})
        local cards={}
        local ordered=table.clone(modules)
        table.sort(ordered,function(a,b) if supported(a)~=supported(b) then return supported(a) end return a.id<b.id end)
        for _,m in ipairs(ordered) do
            local available=supported(m)
            local r=section(library)
            local tint=m.id=="drain-water" and C.cyan or C.purple
            local iconTile=make("Frame",r,{BackgroundColor3=tint,BorderSizePixel=0})
            corner(iconTile,14)
            make("UIGradient",iconTile,{Rotation=35,Color=ColorSequence.new(tint,tint:Lerp(C.white,0.35))})
            local letter=label(iconTile,m.icon or "X",0,0,46,46,25,C.bg,Enum.Font.GothamBlack)
            letter.TextXAlignment=Enum.TextXAlignment.Center
            local tag=label(r,available and "SPIEL BEREIT" or "ANDERES SPIEL",0,0,180,17,10,available and C.green or C.muted,Enum.Font.GothamBold)
            local name=label(r,m.title,0,0,180,26,17,C.white,Enum.Font.GothamBold)
            name.TextWrapped=true
            local desc=label(r,m.description or "",0,0,180,20,11,C.muted)
            local enter=button(r,available and "Öffnen  ›" or "Nicht verfügbar",0,0,100,46,function()
                if available then openModule(m) end
            end,pageConnections,available and tint or C.card,available and C.bg or C.muted)
            cards[#cards+1]={r=r,art=iconTile,letter=letter,tag=tag,name=name,desc=desc,enter=enter}
        end
        layoutPage=function(wide,w,h)
            rect(heading,2,0,w-4,27); rect(hint,3,29,w-6,20)
            rect(library,0,54,w,h-54)
            local cols=wide and 2 or 1
            local cw=wide and (w-14)/2 or w-5
            local ch=wide and 164 or 158
            for i,q in ipairs(cards) do
                local x=((i-1)%cols)*(cw+8); local y=math.floor((i-1)/cols)*(ch+8)
                rect(q.r,x,y,cw,ch)
                rect(q.art,12,12,46,46)
                rect(q.tag,68,9,cw-80,17)
                rect(q.name,68,28,cw-80,40)
                rect(q.desc,12,76,cw-24,23)
                rect(q.enter,12,ch-58,cw-24,46)
            end
            library.CanvasSize=UDim2.fromOffset(0,math.ceil(#cards/cols)*(ch+8))
        end
        fit()
    end)
end
renderHub()
local targetScale=scale.Scale
scale.Scale=targetScale*0.88
tw(scale,0.4,{Scale=targetScale})
tw(shell,0.4,{GroupTransparency=0})
