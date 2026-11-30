-- Inxv Hub v4.4 | Mobile-first module launcher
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
    bg=Color3.fromRGB(10,13,12), panel=Color3.fromRGB(19,25,22),
    card=Color3.fromRGB(31,39,34), hover=Color3.fromRGB(44,55,46),
    border=Color3.fromRGB(62,77,65), white=Color3.fromRGB(237,244,236),
    muted=Color3.fromRGB(146,164,151), purple=Color3.fromRGB(201,255,111),
    cyan=Color3.fromRGB(175,220,193), green=Color3.fromRGB(201,255,111),
    red=Color3.fromRGB(255,142,126)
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
corner(shell,26); stroke(shell,C.border,1)
make("UIGradient",shell,{Rotation=125,Color=ColorSequence.new(Color3.fromRGB(255,255,255),Color3.fromRGB(135,169,143))})
local scale=make("UIScale",shell,{Scale=1})
local accent=make("Frame",shell,{Position=UDim2.fromOffset(18,0),Size=UDim2.new(1,-36,0,2),BackgroundColor3=C.white,BorderSizePixel=0})
local gradient=make("UIGradient",accent,{Color=ColorSequence.new({
    ColorSequenceKeypoint.new(0,C.purple),ColorSequenceKeypoint.new(0.5,C.cyan),
    ColorSequenceKeypoint.new(1,C.purple)
})})
local shine=TS:Create(gradient,TweenInfo.new(2.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Offset=Vector2.new(0.65,0)})
shine:Play()
local head=make("Frame",shell,{Size=UDim2.new(1,0,0,68),BackgroundTransparency=1,Active=true})
local logo=make("Frame",head,{Position=UDim2.fromOffset(16,14),Size=UDim2.fromOffset(40,40),BackgroundColor3=C.purple,BorderSizePixel=0,Rotation=-6})
corner(logo,15)
make("UIGradient",logo,{Rotation=40,Color=ColorSequence.new(C.purple,Color3.fromRGB(136,214,115))})
local logoText=label(logo,"X",0,0,40,40,18,C.bg,Enum.Font.GothamBlack)
logoText.TextXAlignment=Enum.TextXAlignment.Center
local title=label(head,"Inxv Hub",68,12,210,24,21,C.white,Enum.Font.GothamBold)
local subtitle=label(head,"P L A Y   /   0 4 . 4",69,37,215,17,10,C.muted,Enum.Font.GothamMedium)
local body=make("CanvasGroup",shell,{Position=UDim2.fromOffset(12,69),Size=UDim2.fromOffset(446,258),BackgroundTransparency=1})
local footer=label(shell,"INXV SYSTEMS    /    LOCAL SESSION    /    NO PURCHASES",18,318,434,16,10,C.muted,Enum.Font.GothamMedium)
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
    scale.Scale=math.clamp(math.min(0.83,(v.X-32)/470,(v.Y-40)/340),0.1,0.83)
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
        local function uiEvidence()
            local found={}; local examined=0; local shop=false
            for _,o in ipairs(pg:GetDescendants()) do
                examined=examined+1
                if examined>1600 then break end
                if not o:IsDescendantOf(gui) and (o:IsA("TextButton") or o:IsA("TextLabel")) and visible(o) then
                    local t=o.Text
                    if blocked(t) then shop=true
                    else
                        for _,f in ipairs(features) do
                            if not found[f.key] and (exact(f,t) or exact(f,o.Name)) then found[f.key]=true end
                        end
                    end
                end
            end
            return found,shop
        end
        local fields,rows={},{}
        local first,latest,seen={}, {}, {}
        label(body,"TITAN COMMAND   /   LIVE MONITOR",9,0,420,20,10,C.green,Enum.Font.GothamBold)
        for i,k in ipairs({"power","wins","rebirth"}) do
            local card=make("Frame",body,{Position=UDim2.fromOffset(8+(i-1)*145,24),Size=UDim2.fromOffset(138,54),BackgroundColor3=C.panel,BorderSizePixel=0})
            corner(card,12); stroke(card)
            label(card,string.upper(k),10,2,118,18,10,C.muted,Enum.Font.GothamBold)
            fields[k]=label(card,"—",10,19,118,30,20,C.green,Enum.Font.GothamBold)
        end
        local state=label(body,"Spielwerte werden gesucht ...",10,81,426,19,11,C.muted)
        local list=make("ScrollingFrame",body,{
            Position=UDim2.fromOffset(8,104),Size=UDim2.fromOffset(428,99),BackgroundTransparency=1,
            BorderSizePixel=0,ScrollBarThickness=3,ScrollBarImageColor3=C.green,
            CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollingDirection=Enum.ScrollingDirection.Y
        })
        make("UIListLayout",list,{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
        for i,f in ipairs(features) do
            local card=make("Frame",list,{Size=UDim2.new(1,-5,0,45),BackgroundColor3=C.panel,BorderSizePixel=0,LayoutOrder=i})
            corner(card,9)
            label(card,f.title,9,2,130,19,12,C.white,Enum.Font.GothamBold)
            local v=label(card,"Nicht erkannt",137,2,270,19,11,C.muted)
            v.TextXAlignment=Enum.TextXAlignment.Right
            label(card,f.hint,9,20,398,20,10,C.muted)
            rows[f.key]=v
        end
        local alive=true
        local farmOpen=false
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
        local farmStatus
        local function message(t)
            if farmStatus and farmStatus.Parent then farmStatus.Text=t end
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
        local function stopFarm(t,keepSpeed)
            if not keepSpeed then
                setClick(false)
                setRebirth(false)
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
        local monitorChildren={}
        for _,o in ipairs(body:GetChildren()) do monitorChildren[#monitorChildren+1]=o end
        local farm=make("Frame",body,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false})
        label(farm,"TITAN COMMAND / ROUTEN-LERNMODUS",9,0,420,20,10,C.green,Enum.Font.GothamBold)
        local pointsLabel=label(farm,"Auto-Scan bereit | Wandpunkte: 0",9,25,420,24,14,C.white,Enum.Font.GothamBold)
        farmStatus=label(farm,"Auto Power sucht kostenlose Plätze.",9,53,420,24,12,C.muted)
        local function updatePoints()
            pointsLabel.Text="Training: "..(trainingSpot and "gemerkt" or "—").." | Wandpunkte: "..#route
        end
        ctx.button(farm,"Plätze scannen",8,83,208,34,function()
            if farmMode then return end
            stopFarm(nil,true)
            local token=farmToken
            farmMode="scan"
            farmWorker=task.spawn(function()
                local ok,err=pcall(function()
                    message("Scanne Trainingsplätze ...")
                    local candidates,n,unknown=discoverTraining()
                    if not alive or token~=farmToken then return end
                    trainingReport=string.format("%d erkannt | %d frei | %d unklar",#candidates,n,unknown)
                    pointsLabel.Text=trainingReport
                    local best="—"
                    for _,q in ipairs(candidates) do if q.free and q.pos and not q.paid then best="x"..tostring(q.mult); break end end
                    message("Bester bestätigter Platz: "..best)
                end)
                if token==farmToken then
                    farmMode=nil; farmWorker=nil
                    if not ok then message("Scan: "..tostring(err):sub(1,70)) end
                end
            end)
        end,pageConnections,C.card)
        ctx.button(farm,"Wandpunkt hinzufügen",228,83,208,34,function()
            if farmMode then return end
            local _,_,r=character()
            if r and #route<32 then
                if #route==0 or (r.Position-route[#route]).Magnitude>=5 then
                    route[#route+1]=r.Position; updatePoints(); message("Wandpunkt gemerkt (Sitzung).")
                else message("Mindestens 5 Studs Abstand.") end
            end
        end,pageConnections,C.card)
        ctx.button(farm,"Auto Power",8,123,208,34,function() beginFarm("power") end,pageConnections,C.green,C.bg)
        ctx.button(farm,"Wandroute starten",228,123,208,34,function() beginFarm("wins") end,pageConnections,C.green,C.bg)
        speedBtn=ctx.button(farm,"SPEED x3: AUS",8,163,101,34,function()
            speedEnabled=not speedEnabled
            if speedEnabled then
                local _,h=character()
                applySpeed(h)
                if speedRecord then
                    message(string.format("Speed x3: %.1f -> %.1f",speedRecord.base,speedRecord.target))
                else
                    speedEnabled=false; restoreSpeed(); message("Tempo nicht verfügbar.")
                end
            else
                restoreSpeed(); message("Normales Lauftempo.")
            end
            speedBtn.Text=speedEnabled and "SPEED x3: AN" or "SPEED x3: AUS"
            speedBtn.TextColor3=speedEnabled and C.green or C.white
        end,pageConnections,C.card)
        clickBtn=ctx.button(farm,"SERVERCLICK: AUS",114,163,116,34,function()
            setClick(not clickEnabled)
            clickCount=0
            if clickEnabled then message("Suche eindeutiges Click-Event ...")
            else message("ServerClick aus.") end
        end,pageConnections,C.card)
        clickBtn.TextSize=11
        ctx.button(farm,"STOP",235,163,75,34,function() stopFarm() end,pageConnections,C.card)
        ctx.button(farm,"Route löschen",315,163,121,34,function()
            stopFarm(); table.clear(route); updatePoints(); message("Wandroute gelöscht.")
        end,pageConnections,C.card)
        local function setFarm(v)
            farmOpen=v; farm.Visible=v
            for _,o in ipairs(monitorChildren) do if o:IsA("GuiObject") then o.Visible=not v end end
        end
        rebirthBtn=ctx.button(farm,"REBIRTH: AUS",8,207,143,34,function()
            setRebirth(not rebirthEnabled)
            message(rebirthEnabled and "Auto Rebirth: warte auf 100%." or "Auto Rebirth aus.")
        end,pageConnections,C.card)
        rebirthBtn.TextSize=12
        ctx.button(farm,"Zum Monitor",156,207,135,34,function() setFarm(false) end,pageConnections,C.card)
        ctx.button(farm,"Zur Bibliothek",296,207,140,34,function() renderHub() end,pageConnections,C.card)
        local farmBtn=ctx.button(body,"Farm",8,210,100,33,function() setFarm(true) end,pageConnections,C.green,C.bg)
        local scanBtn=ctx.button(body,"Power-Scan",113,210,104,33,function()
            local rs=game:GetService("ReplicatedStorage")
            local matches={}
            for _,o in ipairs(rs:GetDescendants()) do
                if o:IsA("RemoteEvent") or o:IsA("RemoteFunction") then
                    local n=normalize(o.Name)
                    local full=o:GetFullName()
                    if not blocked(full) and (n:find("power",1,true) or n:find("strength",1,true) or n:find("train",1,true) or n:find("click",1,true) or n:find("tap",1,true)) then
                        matches[#matches+1]=o.ClassName.." | "..full
                    end
                end
            end
            table.sort(matches)
            print("[Inxv] Power-Scan (read only): "..#matches.." Treffer")
            for i=1,math.min(#matches,50) do print("[Inxv] "..matches[i]) end
            if #matches>50 then print("[Inxv] Ausgabe auf 50 Treffer begrenzt.") end
            state.Text="Power-Scan: "..#matches.." Treffer | Konsole öffnen"
        end,pageConnections,C.card)
        scanBtn.TextSize=11
        local bagTesting=false
        local bagBtn
        local bagResult=nil
        bagBtn=ctx.button(body,"Remote-Test",222,210,107,33,function()
            if bagTesting then return end
            if clickEnabled or rebirthEnabled or farmMode or modal() then
                state.Text="Remote-Test: erst alle Farm-Modi ausschalten."
                return
            end
            bagTesting=true
            bagResult=nil
            bagBtn.Text="Prüfe ..."
            local token=farmToken
            local function active()
                return alive and not dead and token==farmToken and not clickEnabled and not rebirthEnabled and not farmMode and not modal()
            end
            local function result(t)
                print("[Inxv] Remote-Bag-Test: "..t)
                bagResult=t
                if alive and state.Parent then state.Text=t end
                if alive and bagBtn.Parent then bagBtn.Text="Remote-Test" end
                bagTesting=false
            end
            task.spawn(function()
                local ok,err=pcall(function()
                    local c=character()
                    if not c then result("Kein Charakter."); return end
                    local rs=game:GetService("ReplicatedStorage")
                    local folder=rs:FindFirstChild("Remotes")
                    local event=folder and folder:FindFirstChild("BagClick")
                    if not event or not event:IsA("RemoteEvent") then result("BagClick nicht gefunden."); return end
                    local candidates=discoverTraining(math.huge)
                    if not active() or character()~=c then result("Remote-Test abgebrochen."); return end
                    local selected
                    for _,q in ipairs(candidates) do
                        if q.free and not q.paid and (q.mult==40 or q.mult==75 or q.mult==100 or q.mult==150) and q.object and q.object:IsDescendantOf(WS) then
                            selected=q; break
                        end
                    end
                    if not selected then result("Kein freigeschalteter Sack geladen. Streaming prüfen."); return end
                    local object=selected.object
                    local args={}
                    local seenArgs={}
                    local model=object:IsA("Model") and object or object:FindFirstAncestorWhichIsA("Model")
                    if not model or not model:IsDescendantOf(WS) or blocked(model.Name) then result("Sack-Modell nicht eindeutig."); return end
                    local count=0
                    for _,q in ipairs(candidates) do
                        if q.object and (q.object==model or q.object:IsDescendantOf(model)) then count=count+1 end
                    end
                    if count~=1 then result("Sack-Modell nicht eindeutig."); return end
                    local function addArg(value,source)
                        local kind=type(value)
                        if kind~="string" and kind~="number" then return end
                        if kind=="string" and (#value==0 or #value>100 or blocked(value)) then return end
                        if kind=="number" and (not valid(value) or value<0 or value%1~=0) then return end
                        local key=kind..":"..tostring(value)
                        if seenArgs[key] or #args>=4 then return end
                        seenArgs[key]=true
                        args[#args+1]={value=value,source=source}
                    end
                    local idNames={bagid=true,bagkey=true,bagname=true,trainingbagid=true}
                    for _,node in ipairs({model,object}) do
                        for k,v in pairs(node:GetAttributes()) do
                            if idNames[normalize(k)] then addArg(v,node.Name.."."..k) end
                        end
                        for _,v in ipairs(node:GetChildren()) do
                            if idNames[normalize(v.Name)] and (v:IsA("StringValue") or v:IsA("IntValue") or v:IsA("NumberValue")) then
                                addArg(v.Value,node.Name.."."..v.Name)
                            end
                        end
                    end
                    addArg(model.Name,"Modellname")
                    print("[Inxv] Remote-Bag-Test: x"..selected.mult.." | "..model:GetFullName().." | "..#args.." Kennungen")
                    for _,entry in ipairs(args) do
                        local arg=entry.value
                        if not active() or character()~=c or not model:IsDescendantOf(WS) then result("Remote-Test abgebrochen."); return end
                        local before=localValues().power
                        if before==nil then result("Power nicht lesbar."); return end
                        task.wait(1.5)
                        if not active() or character()~=c then result("Remote-Test abgebrochen."); return end
                        if localValues().power~=before then result("Power steigt bereits. Test am Spawn wiederholen."); return end
                        print("[Inxv] BagClick-Argument: "..entry.source.." | "..type(arg).." | "..tostring(arg))
                        local fired=pcall(function() event:FireServer(arg) end)
                        if not fired then print("[Inxv] BagClick-Aufruf fehlgeschlagen.")
                        else
                            local deadline=os.clock()+3
                            repeat
                                task.wait(0.2)
                                if not active() or character()~=c then result("Remote-Test abgebrochen."); return end
                                local now=localValues().power
                                if now and now>before then
                                    result("BagClick x"..selected.mult..": +"..format(now-before).." Power")
                                    return
                                end
                            until os.clock()>=deadline
                        end
                    end
                    result("BagClick mit Kennung: kein Power-Zuwachs bestätigt.")
                end)
                if not ok then result("Remote-Test Fehler: "..tostring(err):sub(1,70)) end
            end)
        end,pageConnections,C.card)
        bagBtn.TextSize=11
        local backBtn=ctx.button(body,"Bibliothek",334,210,102,33,function() renderHub() end,pageConnections,C.card)
        backBtn.TextSize=11
        monitorChildren[#monitorChildren+1]=farmBtn; monitorChildren[#monitorChildren+1]=scanBtn; monitorChildren[#monitorChildren+1]=bagBtn; monitorChildren[#monitorChildren+1]=backBtn
        local function refresh()
            local stats=localValues()
            local ui,shop=uiEvidence()
            local total=0
            for _,f in ipairs(features) do
                local k=f.key
                local value=stats[k]
                if value~=nil then
                    if first[k]==nil then first[k]=value end
                    latest[k]=value
                    local delta=value-first[k]
                    rows[k].Text=format(value).."  |  Δ "..(delta>=0 and "+" or "")..format(delta)
                    rows[k].TextColor3=C.green
                    total=total+1
                elseif ui[k] then
                    seen[k]=true; rows[k].Text="Menü sichtbar"; rows[k].TextColor3=C.cyan
                    total=total+1
                elseif seen[k] then rows[k].Text="Menü zuvor erkannt"; rows[k].TextColor3=C.muted
                else rows[k].Text="Nicht erkannt"; rows[k].TextColor3=C.muted end
                if fields[k] then fields[k].Text=format(value) end
            end
            state.Text=bagResult or (tostring(total).."/10 erkannt | Nur Beobachtung"..(shop and " | Shop ignoriert" or ""))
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
            local free,exit,ready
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
                            free,exit,ready=btn,close,full
                            break
                        end
                        scope=scope.Parent
                    end
                end
            end
            return free,exit,ready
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
            local x,y=math.floor(p.X),math.floor(p.Y)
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
                        free,close,ready=menuInfo()
                        if not free or not ready then return end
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
                            success=(before~=nil and current~=nil and current>before) or (f~=nil and not r)
                        until success or os.clock()>=deadline
                        if success then
                            rebirthCount=rebirthCount+1
                            rbStatus("REBIRTH: "..rebirthCount)
                            print("[Inxv] Free rebirth: progress changed.")
                            local _,exit=menuInfo()
                            if exit and active() and not modal() then tapFreeButton(exit) end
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
        return function()
            alive=false; stopFarm()
            pcall(task.cancel,worker); pcall(task.cancel,speedWorker); pcall(task.cancel,clickWorker); pcall(task.cancel,rebirthWorker)
        end
    end
}
table.insert(modules,titan)
local demo={
    id="interface-demo",title="The Lab",description="Interaktive Design-Demo",demo=true,
    build=function(ctx)
        label(ctx.body,"MODUL / DESIGN TEST",10,4,420,18,11,C.cyan,Enum.Font.GothamBold)
        label(ctx.body,"Dein Spiel-Script",10,28,420,32,24,C.white,Enum.Font.GothamBold)
        label(ctx.body,"Einheitliche Oberflaeche fuer alle Module.",10,64,420,23,13,C.muted)
        local p=make("Frame",ctx.body,{Position=UDim2.fromOffset(10,99),Size=UDim2.fromOffset(426,70),BackgroundColor3=C.panel,BorderSizePixel=0})
        corner(p,12); stroke(p)
        label(p,"Modulstatus",14,8,210,20,13,C.muted)
        local state=label(p,"Bereit - keine Spielaktionen",14,29,390,25,15,C.green,Enum.Font.GothamBold)
        local on=false
        ctx.button(ctx.body,"Animation testen",10,184,208,44,function()
            on=not on
            state.Text=on and "Animation aktiv" or "Bereit - keine Spielaktionen"
            tw(p,0.35,{BackgroundColor3=on and C.hover or C.panel})
        end,pageConnections,C.card)
        ctx.button(ctx.body,"Zur Spielauswahl",228,184,208,44,function() renderHub() end,pageConnections,C.purple,C.bg)
    end
}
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
        title.Text=m.title; subtitle.Text="INXV HUB  /  MODULE"
        activeCleanup=m.build({body=body,button=button,label=label,make=make,colors=C,back=renderHub})
    end)
end
renderHub=function()
    swap("hub",function()
        title.Text="Inxv Hub"; subtitle.Text="P L A Y   /   0 4 . 4"
        local hero=make("Frame",body,{Position=UDim2.fromOffset(5,0),Size=UDim2.fromOffset(436,105),BackgroundColor3=C.panel,BorderSizePixel=0,ClipsDescendants=true})
        corner(hero,18); stroke(hero,C.border)
        make("UIGradient",hero,{Rotation=15,Color=ColorSequence.new(Color3.fromRGB(149,181,154),Color3.fromRGB(255,255,255))})
        local dot=make("Frame",hero,{Position=UDim2.fromOffset(13,14),Size=UDim2.fromOffset(6,6),BackgroundColor3=C.green,BorderSizePixel=0})
        corner(dot,8)
        label(hero,"SYSTEM READY",25,7,225,20,10,C.green,Enum.Font.GothamBold)
        label(hero,"Find your game.",13,29,280,34,25,C.white,Enum.Font.GothamBlack)
        label(hero,"Deine Bibliothek. Dein Spiel.",14,66,260,24,12,C.muted)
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
            local letter=label(art,m.icon or (m.demo and "X" or string.upper(string.sub(m.title,1,1))),0,0,58,58,29,C.white,Enum.Font.GothamBlack)
            letter.TextXAlignment=Enum.TextXAlignment.Center
            label(r,m.demo and "PREVIEW" or (available and "AVAILABLE" or "NOT IN THIS GAME"),79,6,232,16,9,available and C.green or C.muted,Enum.Font.GothamBold)
            label(r,m.title,79,23,257,24,17,C.white,Enum.Font.GothamBold)
            label(r,m.description or "",79,48,242,18,11,C.muted)
            button(r,available and ">" or "–",361,17,52,42,function() if available then openModule(m) end end,pageConnections,available and C.green or C.card,available and C.bg or C.muted)
        end
        for i,m in ipairs(modules) do row(m,i) end
        row(demo,#modules+1)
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
