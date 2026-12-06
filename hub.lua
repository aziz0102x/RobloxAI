-- Inxv Hub v6.5 | Mobile-first module launcher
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
    bg=Color3.fromRGB(15,19,24), panel=Color3.fromRGB(23,30,37),
    card=Color3.fromRGB(34,44,51), hover=Color3.fromRGB(47,59,67),
    border=Color3.fromRGB(55,70,77), white=Color3.fromRGB(241,246,249),
    muted=Color3.fromRGB(157,174,185), purple=Color3.fromRGB(170,245,130),
    cyan=Color3.fromRGB(119,221,209), green=Color3.fromRGB(170,245,130),
    red=Color3.fromRGB(255,142,142)
}
local dead=false
local rootConnections, pageConnections={},{}
local activeCleanup
local transition=0
local page="hub"
local minimized=false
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
        Font=Enum.Font.GothamBold,TextSize=13
    })
    corner(b,12)
    local press=make("UIScale",b,{Scale=1})
    bind(b.InputBegan,function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then tw(press,0.12,{Scale=0.93}) end
    end,scope)
    bind(b.InputEnded,function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then tw(press,0.2,{Scale=1}) end
    end,scope)
    local normal=bg or C.card
    bind(b.MouseEnter,function() tw(b,0.16,{BackgroundColor3=normal:Lerp(C.white,0.08)}) end,scope)
    bind(b.MouseLeave,function() tw(b,0.16,{BackgroundColor3=normal}) end,scope)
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
    Size=UDim2.fromOffset(470,340),BackgroundColor3=C.bg,BorderSizePixel=0,GroupTransparency=1
})
corner(shell,18); stroke(shell,C.border,1)
make("UIGradient",shell,{Rotation=125,Color=ColorSequence.new(Color3.fromRGB(255,255,255),Color3.fromRGB(222,231,238))})
local scale=make("UIScale",shell,{Scale=1})
local accent=make("Frame",shell,{Position=UDim2.fromOffset(18,0),Size=UDim2.new(1,-36,0,2),BackgroundColor3=C.white,BorderSizePixel=0})
local gradient=make("UIGradient",accent,{Color=ColorSequence.new({
    ColorSequenceKeypoint.new(0,C.purple),ColorSequenceKeypoint.new(0.5,C.cyan),
    ColorSequenceKeypoint.new(1,C.purple)
})})
local shine=TS:Create(gradient,TweenInfo.new(2.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Offset=Vector2.new(0.65,0)})
shine:Play()
local head=make("Frame",shell,{Size=UDim2.new(1,0,0,68),BackgroundTransparency=1,Active=true})
local logo=make("Frame",head,{Position=UDim2.fromOffset(16,14),Size=UDim2.fromOffset(40,40),BackgroundColor3=C.purple,BorderSizePixel=0,Rotation=0})
corner(logo,12)
make("UIGradient",logo,{Rotation=40,Color=ColorSequence.new(C.purple,Color3.fromRGB(136,214,115))})
local logoText=label(logo,"X",0,0,40,40,18,C.bg,Enum.Font.GothamBlack)
logoText.TextXAlignment=Enum.TextXAlignment.Center
local title=label(head,"Inxv Hub",68,12,215,24,18,C.white,Enum.Font.GothamBold)
local subtitle=label(head,"V 6 . 5   /   READY",69,37,215,17,10,C.muted,Enum.Font.GothamMedium)
local body=make("CanvasGroup",shell,{Position=UDim2.fromOffset(12,69),Size=UDim2.fromOffset(446,258),BackgroundTransparency=1})
local footer=label(shell,"INXV  /  LOCAL SESSION                                  NO PURCHASES",18,318,434,16,10,C.muted,Enum.Font.GothamMedium)
local unloadHub,renderHub,openModule
local minBtn,closeBtn
local function viewport()
    local size=safe.AbsoluteSize
    if size.X>0 and size.Y>0 then return size end
    local camera=WS.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(800,450)
end
local function fit()
    local v=viewport()
    scale.Scale=math.clamp(math.min(1,(v.X-24)/470,(v.Y-26)/340),0.1,0.83)
end
fit()
local cameraConnection
local function watchCamera()
    if cameraConnection then cameraConnection:Disconnect(); cameraConnection=nil end
    local camera=WS.CurrentCamera
    if camera then cameraConnection=camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        fit(); shell.Position=UDim2.fromScale(0.5,0.5)
    end) end
    fit()
end
bind(WS:GetPropertyChangedSignal("CurrentCamera"),watchCamera)
bind(safe:GetPropertyChangedSignal("AbsoluteSize"),function()
    fit(); shell.Position=UDim2.fromScale(0.5,0.5)
end)
watchCamera()
local drag,origin,startPos
bind(head.InputBegan,function(i)
    if i.UserInputType~=Enum.UserInputType.Touch and i.UserInputType~=Enum.UserInputType.MouseButton1 then return end
    if i.Position.X>head.AbsolutePosition.X+head.AbsoluteSize.X-184*scale.Scale then return end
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
    body.Visible=not minimized; footer.Visible=not minimized
    fit()
    tw(shell,0.28,{Size=UDim2.fromOffset(470,minimized and 68 or 340),Position=minimized and UDim2.fromScale(0.5,0.16) or UDim2.fromScale(0.5,0.5)})
end
local consoleBtn
local consoleOpening=false
consoleBtn=button(head,"Console",292,17,66,34,function()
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
            if not dead and consoleBtn.Parent then consoleBtn.Text="Console" end
        end
        consoleOpening=false
    end)
end,rootConnections,C.card)
consoleBtn.TextSize=11
minBtn=button(head,"−",365,17,38,34,toggleMin,rootConnections,C.card)
closeBtn=button(head,"×",410,17,44,34,function() unloadHub(false) end,rootConnections,Color3.fromRGB(49,32,30),C.red)
local function clearPage()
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
        for i,k in ipairs({"power","wins","rebirth"}) do
            local tile=make("Frame",main,{Position=UDim2.fromOffset(8+(i-1)*145,3),Size=UDim2.fromOffset(138,56),BackgroundColor3=C.panel,BorderSizePixel=0})
            corner(tile,11); stroke(tile)
            label(tile,string.upper(k),10,4,118,17,10,C.muted,Enum.Font.GothamBold)
            fields[k]=label(tile,"—",10,22,118,28,22,k=="power" and C.green or C.white,Enum.Font.GothamBold)
        end
        local rateLabel=label(main,"POWER/S  —",9,65,210,18,12,C.cyan,Enum.Font.GothamBold)
        local bagLabel=label(main,"TRAINING  —",224,65,212,18,11,C.muted,Enum.Font.GothamMedium)
        bagLabel.TextXAlignment=Enum.TextXAlignment.Right
        local state=label(main,"Bereit",9,86,427,19,11,C.muted)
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
        label(main,"AUTOMATIK",9,111,420,15,10,C.muted,Enum.Font.GothamBold)
        clickBtn=ctx.button(main,"SERVERCLICK: AUS",8,130,138,36,function()
            setClick(not clickEnabled)
            clickCount=0
            message(clickEnabled and "Prüfe Click-Event ..." or "ServerClick aus.")
        end,pageConnections,C.card)
        rebirthBtn=ctx.button(main,"REBIRTH: AUS",154,130,136,36,function()
            setRebirth(not rebirthEnabled)
            message(rebirthEnabled and "Warte auf 100% Wiedergeburt." or "Auto Rebirth aus.")
        end,pageConnections,C.card)
        clickBtn.TextSize=11
        rebirthBtn.TextSize=11
        auraBtn=ctx.button(main,"KILLAURA: AUS",298,130,138,36,function()
            setAura(not auraEnabled)
            message(auraEnabled and "PvE-Aura: Gegner suchen. Hub minimieren." or "KillAura aus.")
        end,pageConnections,C.card)
        auraBtn.TextSize=11
        speedBtn=ctx.button(main,"SPEED x3: AUS",8,172,208,36,function()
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
        local autoBtn=ctx.button(main,"AUTO POWER",228,172,208,36,function()
            if farmMode=="power" then stopFarm("Auto Power gestoppt.",true)
            else beginFarm("power") end
        end,pageConnections,C.card)
        ctx.button(main,"STOP",8,217,138,32,function() stopFarm() end,pageConnections,Color3.fromRGB(70,38,43),C.red)
        ctx.button(main,"Wandroute",154,217,136,32,function() setRoute(true) end,pageConnections,C.card)
        ctx.button(main,"Bibliothek",298,217,138,32,function() renderHub() end,pageConnections,C.card)
        label(routePage,"WANDROUTE",9,4,420,24,17,C.white,Enum.Font.GothamBold)
        local pointsLabel=label(routePage,"0 Wegpunkte",9,34,426,23,13,C.green,Enum.Font.GothamBold)
        routeStatus=label(routePage,"Markiere die gewünschten Wandpositionen.",9,65,426,25,12,C.muted)
        local function updatePoints()
            pointsLabel.Text=tostring(#route).." Wegpunkte"
        end
        ctx.button(routePage,"Wandpunkt hinzufügen",8,103,208,42,function()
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
        ctx.button(routePage,"Route löschen",8,153,208,42,function()
            stopFarm(nil,true); table.clear(route); updatePoints(); message("Wandroute gelöscht.")
        end,pageConnections,C.card)
        ctx.button(routePage,"STOP",228,153,208,42,function() stopFarm() end,pageConnections,Color3.fromRGB(70,38,43),C.red)
        ctx.button(routePage,"Zur Übersicht",8,217,428,32,function() setRoute(false) end,pageConnections,C.card)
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
        for i,k in ipairs({"water","money","treasures","capacity"}) do
            local x=8+((i-1)%2)*220
            local y=4+math.floor((i-1)/2)*56
            local tile=make("Frame",body,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(208,50),BackgroundColor3=C.panel,BorderSizePixel=0})
            corner(tile,11); stroke(tile)
            local names={water="WASSER",money="GELD",treasures="SCHÄTZE",capacity="KAPAZITÄT"}
            label(tile,names[k],10,2,188,17,10,C.muted,Enum.Font.GothamBold)
            tiles[k]=label(tile,"—",10,19,188,28,21,k=="water" and waterColor or C.white,Enum.Font.GothamBold)
        end
        local rate=label(body,"WASSER/S  —",9,119,426,21,12,waterColor,Enum.Font.GothamBold)
        local panel=make("Frame",body,{Position=UDim2.fromOffset(8,145),Size=UDim2.fromOffset(428,59),BackgroundColor3=C.panel,BorderSizePixel=0})
        corner(panel,11); stroke(panel)
        label(panel,"SPIELABLAUF",10,3,408,16,10,C.muted,Enum.Font.GothamBold)
        label(panel,"Wasser sammeln  >  See leeren  >  Schätze bergen",10,20,408,19,12,C.white,Enum.Font.GothamBold)
        local status=label(panel,"Live-Monitor | Nicht lesbare Werte: —",10,39,408,16,10,C.muted)
        local pickupEnabled=false
        local pickupEpoch=0
        local pickupCount=0
        local pickupBtn
        local pickupStatus=label(panel,"Pickup Aura aus",10,39,408,16,10,C.muted)
        status.Visible=false
        pickupBtn=ctx.button(body,"PICKUP AURA: AUS",8,215,208,34,function()
            pickupEnabled=not pickupEnabled
            pickupEpoch=pickupEpoch+1
            pickupBtn.Text=pickupEnabled and "PICKUP AURA: AN" or "PICKUP AURA: AUS"
            pickupBtn.TextColor3=pickupEnabled and waterColor or C.white
            pickupStatus.Text=pickupEnabled and "Suche Sammelobjekte ..." or "Pickup Aura aus"
        end,pageConnections,C.card)
        ctx.button(body,"Bibliothek",228,215,208,34,function() renderHub() end,pageConnections,C.card)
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
        local function pickupName(n)
            n=normalizeStat(n)
            return pickupWords[n]==true
        end
        local function treasureContext(o)
            local p=o
            local known=false
            while p and p~=WS and p~=pg do
                if forbiddenName(p.Name) then return false end
                local n=normalizeStat(p.Name)
                if n:find("treasure",1,true) or n:find("pickup",1,true) or n:find("collectible",1,true) or n:find("loot",1,true) or n:find("drop",1,true) or n:find("schatz",1,true) then known=true end
                p=p.Parent
            end
            return known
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
        local function track(o)
            if o:IsA("ProximityPrompt") or o:IsA("ClickDetector") then tracked[o]=true end
        end
        for _,o in ipairs(WS:GetDescendants()) do track(o) end
        bind(WS.DescendantAdded,track,pageConnections)
        bind(WS.DescendantRemoving,function(o) tracked[o]=nil end,pageConnections)
        local heldPrompt=nil
        local lastAttempt=setmetatable({},{__mode="k"})
        local pickupWorker=task.spawn(function()
            local nextLog=0
            while alive and not dead do
                task.wait(0.25)
                if not alive or dead then break end
                if pickupEnabled and not GS.MenuIsOpen and not UIS:GetFocusedTextBox() then
                    local epoch=pickupEpoch
                    local ok,err=pcall(function()
                        local c=player.Character
                        local r=c and c:FindFirstChild("HumanoidRootPart")
                        local cam=WS.CurrentCamera
                        if not r or not cam then return end
                        local chosen,best,part,pos=nil,math.huge,nil,nil
                        local candidates,nearby=0,0
                        for o in pairs(tracked) do
                            if o:IsDescendantOf(WS) then
                                local at,owner=positionOf(o)
                                if at then
                                    local d=(at-r.Position).Magnitude
                                    if d<=60 then nearby=nearby+1 end
                                    local allowed=treasureContext(o)
                                    if o:IsA("ProximityPrompt") then
                                        allowed=o.Enabled and not forbiddenName(o.ActionText) and not forbiddenName(o.ObjectText) and (pickupName(o.ActionText) or (allowed and pickupName(o.Name)))
                                    end
                                    if allowed and d<=math.min(60,o.MaxActivationDistance) then
                                        candidates=candidates+1
                                        if d<best and os.clock()-(lastAttempt[o] or -math.huge)>=1.25 then chosen,best,part,pos=o,d,owner,at end
                                    end
                                end
                            end
                        end
                        local sent=false
                        if chosen then
                            lastAttempt[chosen]=os.clock()
                            if chosen:IsA("ProximityPrompt") and chosen.HoldDuration<=2 then
                                heldPrompt=chosen
                                chosen:InputHoldBegin()
                                task.wait(math.max(0.1,chosen.HoldDuration+0.08))
                                chosen:InputHoldEnd()
                                heldPrompt=nil
                                sent=true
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
                        elseif minimized then
                            for _,o in ipairs(pg:GetDescendants()) do
                                if o:IsA("GuiButton") and not o:IsDescendantOf(gui) and o.Active and visibleUI(o) and treasureContext(o) and (pickupName(o.Name) or (o:IsA("TextButton") and pickupName(o.Text))) and os.clock()-(lastAttempt[o] or -math.huge)>=1.25 then
                                    lastAttempt[o]=os.clock()
                                    local p=o.AbsolutePosition+o.AbsoluteSize/2
                                    sent=safeTap(p,o)
                                    break
                                end
                            end
                        end
                        if not alive or dead or epoch~=pickupEpoch then return end
                        if sent then pickupCount=pickupCount+1 end
                        pickupStatus.Text=string.format("Pickup: %d Versuche | %d passende Objekte",pickupCount,candidates)
                        if os.clock()>=nextLog then
                            print(string.format("[Inxv] Pickup Aura: %d Interaktionen in 60 Studs | %d passend | %d Versuche",nearby,candidates,pickupCount))
                            nextLog=os.clock()+4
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
        print("[Inxv] Drain Water module loaded | Pickup Aura")
        return function()
            alive=false; pickupEnabled=false; pickupEpoch=pickupEpoch+1
            if heldPrompt then pcall(function() heldPrompt:InputHoldEnd() end); heldPrompt=nil end
            pcall(task.cancel,worker); pcall(task.cancel,pickupWorker)
        end
    end
}
table.insert(modules,water)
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
        title.Text=m.title; subtitle.Text="V 6 . 5   /   "..(m.id=="drain-water" and "WATER" or "TITAN")
        activeCleanup=m.build({body=body,button=button,label=label,make=make,colors=C,back=renderHub})
    end)
end
renderHub=function()
    swap("hub",function()
        title.Text="Inxv Hub"; subtitle.Text="V 6 . 5   /   READY"
        local hero=make("Frame",body,{Position=UDim2.fromOffset(5,0),Size=UDim2.fromOffset(436,105),BackgroundColor3=C.panel,BorderSizePixel=0,ClipsDescendants=true})
        corner(hero,18); stroke(hero,C.border)
        make("UIGradient",hero,{Rotation=15,Color=ColorSequence.new(Color3.fromRGB(149,181,154),Color3.fromRGB(255,255,255))})
        local dot=make("Frame",hero,{Position=UDim2.fromOffset(13,14),Size=UDim2.fromOffset(6,6),BackgroundColor3=C.green,BorderSizePixel=0})
        corner(dot,8)
        label(hero,"SYSTEM READY",25,7,225,20,10,C.green,Enum.Font.GothamBold)
        label(hero,"Game Library",13,29,280,34,25,C.white,Enum.Font.GothamBlack)
        label(hero,"Wähle dein Spielmodul.",14,66,260,24,12,C.muted)
        -- Decorative orbital rings, lightweight independent of frame rate.
        local orbit=make("Frame",hero,{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(360,52),Size=UDim2.fromOffset(104,104),BackgroundTransparency=1,Rotation=-20})
        for i=1,3 do
            local ring=make("Frame",orbit,{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(28+i*24,12+i*18),BackgroundTransparency=1,Rotation=i*35})
            corner(ring,100); local line=stroke(ring,C.green,1); line.Transparency=0.35+i*0.12
        end
        local core=make("Frame",orbit,{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(24,24),BackgroundColor3=C.green,BorderSizePixel=0,Rotation=45})
        corner(core,6)
        local pulse=TS:Create(core,TweenInfo.new(1.5,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{BackgroundTransparency=0.5})
        pulse:Play()
        local spin=TS:Create(orbit,TweenInfo.new(14,Enum.EasingStyle.Linear,Enum.EasingDirection.InOut,-1,false),{Rotation=340})
        spin:Play()
        activeCleanup=function() pulse:Cancel(); spin:Cancel() end
        label(body,"LIBRARY",9,114,160,20,11,C.muted,Enum.Font.GothamBold)
        local countLabel=label(body,string.format("%02d  MODULES",#modules),300,114,135,20,10,C.green,Enum.Font.GothamBold)
        countLabel.TextXAlignment=Enum.TextXAlignment.Right
        local list=make("ScrollingFrame",body,{
            Position=UDim2.fromOffset(5,139),Size=UDim2.fromOffset(436,107),
            BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,
            ScrollBarImageColor3=C.green,CanvasSize=UDim2.fromOffset(0,0),
            AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y
        })
        make("UIListLayout",list,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
        local function row(m,order)
            local available=supported(m)
            local r=make("Frame",list,{Size=UDim2.new(1,-5,0,76),BackgroundColor3=C.panel,BorderSizePixel=0,LayoutOrder=order})
            corner(r,16); stroke(r)
            local art=make("Frame",r,{Position=UDim2.fromOffset(9,9),Size=UDim2.fromOffset(58,58),BackgroundColor3=C.card,BorderSizePixel=0,ClipsDescendants=true})
            corner(art,12)
            make("UIGradient",art,{Rotation=45,Color=ColorSequence.new(C.green,C.muted)})
            local letter=label(art,m.icon or string.upper(string.sub(m.title,1,1)),0,0,58,58,29,C.white,Enum.Font.GothamBlack)
            letter.TextXAlignment=Enum.TextXAlignment.Center
            label(r,available and "VERFÜGBAR" or "NICHT IN DIESEM SPIEL",79,6,232,16,9,available and C.green or C.muted,Enum.Font.GothamBold)
            label(r,m.title,79,23,274,24,m.id=="drain-water" and 14 or 17,C.white,Enum.Font.GothamBold)
            label(r,m.description or "",79,48,242,18,11,C.muted)
            button(r,available and ">" or "–",361,17,52,42,function() if available then openModule(m) end end,pageConnections,available and C.green or C.card,available and C.bg or C.muted)
        end
        local ordered=table.clone(modules)
        table.sort(ordered,function(a,b) if supported(a)~=supported(b) then return supported(a) end return a.id<b.id end)
        for i,m in ipairs(ordered) do row(m,i) end
        if #modules==0 then
            local empty=make("Frame",list,{Size=UDim2.new(1,-5,0,26),BackgroundTransparency=1,LayoutOrder=1000})
            label(empty,"Neue Spielmodule erscheinen hier.",10,0,410,22,11,C.muted)
        end
    end)
end
renderHub()
local targetScale=scale.Scale
scale.Scale=targetScale*0.88
tw(scale,0.4,{Scale=targetScale})
tw(shell,0.4,{GroupTransparency=0})
