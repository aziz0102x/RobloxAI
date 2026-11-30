-- Roblox Lern-KI 3.0 | Offline | Adaptiver Bewegungs- und Beobachtungsagent
-- Nur in Erlebnissen verwenden, die Automatisierung erlauben.
-- Kein LLM, kein Netzwerk, keine Kauf-/Handels-/Remote-/Klickbefehle.
local Players = game:GetService("Players")
local WS = game:GetService("Workspace")
local PF = game:GetService("PathfindingService")
local Http = game:GetService("HttpService")
local GS = game:GetService("GuiService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local name = "OfflineLernKI_v2"
local old = pg:FindFirstChild(name)
if old then
    local event = old:FindFirstChild("UnloadSignal")
    if event and event:IsA("BindableEvent") then event:Fire(); task.wait(0.2) end
    if old.Parent then warn("Lern-KI: Alte Instanz zuerst entladen."); return end
end
if pg:FindFirstChild("OfflineLernKI") then
    warn("Lern-KI: v1 zuerst STOP druecken und Spiel neu betreten."); return
end
local running, dead, epoch = false, false, 0
local worker, activePath, controls, controlsDisabled
local connections = {}
local function connect(signal, callback)
    local c = signal:Connect(callback)
    connections[#connections+1] = c
    return c
end
local function char()
    local c = player.Character
    if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health > 0 then return c,h,r end
end
local function halt()
    local _,h,r = char()
    if h then pcall(function() h:MoveTo(r.Position); h:Move(Vector3.zero,false) end) end
end
local function lockControls()
    if controlsDisabled then return end
    local ok, result = pcall(function()
        local ps = player:FindFirstChild("PlayerScripts")
        local mod = ps and ps:FindFirstChild("PlayerModule")
        if not mod then return nil end
        return require(mod):GetControls()
    end)
    if ok and result then
        controls = result
        controlsDisabled = pcall(function() controls:Disable() end)
    end
end
local function releaseControls()
    if controlsDisabled and controls then pcall(function() controls:Enable() end) end
    controlsDisabled = false
end
local function destroyPath()
    if activePath then pcall(function() activePath:Destroy() end); activePath = nil end
end
local mem = {v=2, steps=0, wins=0, losses=0, cells={}, edges={}, facts={}}
local file = "OfflineLernKI_v21_"..tostring(game.PlaceId)..".json"
local storage = type(readfile)=="function" and type(writefile)=="function"
local function count(t) local n=0; for _ in pairs(t) do n=n+1 end; return n end
local function finite(x) return type(x)=="number" and x==x and math.abs(x)<1e12 end
if storage then
    local ok,d = pcall(function() return Http:JSONDecode(readfile(file)) end)
    if ok and type(d)=="table" and d.v==2 then
        for _,k in ipairs({"steps","wins","losses"}) do if finite(d[k]) then mem[k]=math.max(0,math.floor(d[k])) end end
        if type(d.cells)=="table" then
            local n=0
            for k,v in pairs(d.cells) do
                if n>=8000 then break end
                if type(k)=="string" and finite(v) then mem.cells[k]=math.clamp(v,0,10000); n=n+1 end
            end
        end
        if type(d.edges)=="table" then
            local n=0
            for k,v in pairs(d.edges) do
                if n>=10000 then break end
                if type(k)=="string" and type(v)=="table" and finite(v.n) and finite(v.q) then
                    mem.edges[k]={n=math.clamp(v.n,0,10000),q=math.clamp(v.q,-10,10)}; n=n+1
                end
            end
        end
        if type(d.facts)=="table" then
            local n=0
            for k,v in pairs(d.facts) do
                if n>=200 then break end
                if type(k)=="string" and finite(v) then mem.facts[k]=v; n=n+1 end
            end
        end
    end
end
local cellCount, edgeCount = count(mem.cells), count(mem.edges)
local function save()
    if storage then
        local ok = pcall(function() writefile(file,Http:JSONEncode(mem)) end)
        if not ok then storage=false end
    end
end
local function cell(p)
    return string.format("%d:%d:%d",math.floor(p.X/12),math.floor(p.Y/10),math.floor(p.Z/12))
end
local function mark(p)
    local k=cell(p)
    if not mem.cells[k] then
        if cellCount>=8000 then return end
        cellCount=cellCount+1
    end
    mem.cells[k]=math.min((mem.cells[k] or 0)+1,10000)
end
local function learn(a,reward,success)
    local rec=mem.edges[a.key]
    if not rec then
        if edgeCount<10000 then rec={n=0,q=0}; mem.edges[a.key]=rec; edgeCount=edgeCount+1 end
    end
    if rec then
        rec.n=math.min(rec.n+1,10000)
        rec.q=math.clamp(rec.q+math.clamp(1/math.max(1,rec.n),0.10,1)*(reward-rec.q),-10,10)
    end
    mem.steps=mem.steps+1
    if success then mem.wins=mem.wins+1 else mem.losses=mem.losses+1 end
    if mem.steps%5==0 then save() end
end
local gui=Instance.new("ScreenGui")
gui.Name=name; gui.ResetOnSpawn=false; gui.DisplayOrder=70; gui.Parent=pg
local signal=Instance.new("BindableEvent"); signal.Name="UnloadSignal"; signal.Parent=gui
local panel=Instance.new("Frame")
panel.Size=UDim2.fromOffset(290,276); panel.Position=UDim2.new(0,10,0,12)
panel.BackgroundColor3=Color3.fromRGB(20,26,36); panel.Active=true; panel.Parent=gui
local function round(obj, r) local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or 8); c.Parent=obj end
round(panel,12)
local function text(parent,t,x,y,w,h,size)
    local l=Instance.new("TextLabel"); l.BackgroundTransparency=1; l.Text=t
    l.Position=UDim2.fromOffset(x,y); l.Size=UDim2.fromOffset(w,h)
    l.TextColor3=Color3.fromRGB(228,234,245); l.Font=Enum.Font.Gotham
    l.TextSize=size; l.TextWrapped=true; l.Parent=parent; return l
end
local function button(parent,t,x,y,w,h,color)
    local b=Instance.new("TextButton"); b.Text=t; b.Position=UDim2.fromOffset(x,y); b.Size=UDim2.fromOffset(w,h)
    b.BackgroundColor3=color; b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.GothamBold
    b.TextSize=13; b.Parent=parent; round(b); return b
end
local neutral=Color3.fromRGB(49,62,82)
local title=text(panel,"LERN-KI 3.0 | OFFLINE",10,0,224,40,15); title.Active=true
local mini=button(panel,"-",244,5,36,30,neutral)
local body=Instance.new("Frame"); body.BackgroundTransparency=1; body.Size=UDim2.fromOffset(290,236); body.Position=UDim2.fromOffset(0,40); body.Parent=panel
local safeLabel=text(body,"NUR BEWEGUNG | KEINE KAUFAKTIONEN",8,0,274,20,10); safeLabel.TextColor3=Color3.fromRGB(139,219,174)
local status=text(body,"Bereit. START zum Erkunden.",8,22,274,35,13)
local stats=text(body,"",8,60,274,52,12)
local hint=text(body,"",8,114,274,36,11); hint.TextColor3=Color3.fromRGB(167,188,217)
local start=button(body,"START",8,155,86,34,Color3.fromRGB(30,113,73))
local stop=button(body,"STOP",102,155,86,34,neutral)
local unloadBtn=button(body,"UNLOAD",196,155,86,34,Color3.fromRGB(140,51,58))
local radiusBtn=button(body,"SCAN: 192",8,196,130,32,neutral)
local modeBtn=button(body,"ZIEL: AUTO",146,196,136,32,neutral)
local ranges={64,128,192,256}; local ri=3
local autoGoal=true
local miniState=false
local function show()
    if dead then return end
    stats.Text=string.format("Versuche: %d | Erfolg: %d | Fehler: %d\nOrte: %d | Routen: %d\nSpeicher: %s",mem.steps,mem.wins,mem.losses,cellCount,edgeCount,storage and "Datei" or "Sitzung")
end
local function say(t) if not dead then status.Text=t end end
show()
connect(mini.Activated,function()
    miniState=not miniState; body.Visible=not miniState
    panel.Size=UDim2.fromOffset(290,miniState and 40 or 276); mini.Text=miniState and "+" or "-"
end)
local drag, dragOrigin, panelOrigin
connect(title.InputBegan,function(i)
    if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
        drag=i; dragOrigin=i.Position; panelOrigin=panel.AbsolutePosition
    end
end)
connect(UIS.InputChanged,function(i)
    if not drag then return end
    if i~=drag and not (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then return end
    local delta=i.Position-dragOrigin
    local cam=WS.CurrentCamera; local size=cam and cam.ViewportSize or Vector2.new(800,600)
    panel.Position=UDim2.fromOffset(math.clamp(panelOrigin.X+delta.X,0,math.max(0,size.X-290)),math.clamp(panelOrigin.Y+delta.Y,0,math.max(0,size.Y-panel.AbsoluteSize.Y)))
end)
connect(UIS.InputEnded,function(i) if i==drag then drag=nil end end)
connect(radiusBtn.Activated,function() ri=ri%#ranges+1; radiusBtn.Text="SCAN: "..ranges[ri] end)
connect(modeBtn.Activated,function() autoGoal=not autoGoal; modeBtn.Text=autoGoal and "ZIEL: AUTO" or "ZIEL: ERKUNDEN" end)
-- Never interact with other GUI. Shop text is information only, not an action.
local shopWords={"robux","gamepass","game pass","purchase","checkout","payment","buy","shop","store","kauf","zahlung","trade","handel","premium","donat","spende","marketplace"}
local goalWords={"checkpoint","objective","quest","finish","goal","exit","stage","ziel","ausgang","aufgabe"}
local dangerWords={"lava","killbrick","killpart","death","damage","hazard","spike","toxic","acid","abgrund"}
local progressWords={"level","stage","checkpoint","xp","experience","quest","progress","score","punkte","wins","strength","power","muscle","distance","coins","cash","gems","kills","round","wave","laps","rebirth","blocks","ore","wood","fish","harvest","trophies","stars","points","staerke","kraft","muenzen"}
local noMetricWords={"robux","premium","purchase","price","cost","trade","shop","timer","cooldown","countdown","health","damage","speed","energy","stamina","max","required","target","best","record","multiplier","boost"}
local numericUI={}; local metricCount=0
local recentCells={}; local cooldown={}; local attempts=0; local stalls=0
local lastGain=0; local lastMetric=""; local plan="Beobachten"
local function parseNumber(t)
    local digits,suffix=t:match("^%s*([%d%.%,]+)%s*([kKmMbBtT]?)%s*$")
    if not digits then return nil end
    local multiplier=({k=1e3,m=1e6,b=1e9,t=1e12})[string.lower(suffix)] or 1
    if multiplier==1 then digits=digits:gsub(",","") else digits=digits:gsub(",",".") end
    local v=tonumber(digits)
    if v and finite(v*multiplier) then return v*multiplier end
end
-- Evidence-based hypotheses, not a language model. Unknown stays unknown.
local types={
    {id="training",label="Trainings-Simulator",goal="Staerke/Power steigern",terms={"strength","muscle","train","workout","gym","lift","punch","dumbbell","power","rebirth"},targets={"training","gym","workout","dumbbell","treadmill","exercise","practice","strength","lift"}},
    {id="obby",label="Obby/Parkour",goal="Checkpoints erreichen",terms={"obby","parkour","checkpoint","obstacle","stage","finish"},targets={"checkpoint","stage","finish","exit","platform"}},
    {id="race",label="Rennspiel",goal="Strecke absolvieren",terms={"race","racing","lap","finish line","speed","track"},targets={"checkpoint","finish","track","race start"}},
    {id="survival",label="Survival/Wellen",goal="Gefahren meiden und ueberleben",terms={"survival","survive","wave","shelter","safe zone","hunger"},targets={"shelter","safezone","safe zone","exit"}},
    {id="collect",label="Sammelspiel",goal="Ressourcen sammeln",terms={"collect","mining","mine","ore","harvest","fishing","fish","wood","resources"},targets={"resource","ore","mining","harvest","collect","fishing"}},
    {id="quest",label="Quest/Adventure",goal="Aufgaben und Ziele finden",terms={"quest","objective","mission","task","chapter","adventure"},targets={"quest","objective","mission","checkpoint","exit"}},
    {id="combat",label="Kampfspiel",goal="Kampfziel erkennen (kein Angriff)",terms={"combat","arena","enemy","boss","damage","kills","pvp","fight"},targets={"checkpoint","safezone","safe zone","practice"}},
    {id="tycoon",label="Tycoon/Aufbau",goal="Basis und Ausbau erkennen",terms={"tycoon","factory","conveyor","dropper","income","base"},targets={"base","checkpoint","factory"}}
}
local profile=nil; local certainty=0; local uiEvidence={}; local lastWorldEvidence={}
local function addEvidence(dst,t,w)
    t=string.lower(tostring(t or "")):sub(1,180)
    if t=="" then return end
    if dst[t] then dst[t]=math.max(dst[t],w)
    elseif count(dst)<240 then dst[t]=w end
end
local function matches(t,words)
    t=string.lower(t or "")
    for _,w in ipairs(words) do if string.find(t,w,1,true) then return true end end
    return false
end
local function named(obj,words)
    for _=1,4 do
        if not obj or obj==WS then break end
        if matches(obj.Name,words) then return true end
        obj=obj.Parent
    end
    return false
end
local coreChecked=-math.huge; local coreModal=false
local function menuOpen()
    local ok,v=pcall(function() return GS.MenuIsOpen end)
    if ok and v==true then return true end
    if os.clock()-coreChecked>=0.8 then
        coreChecked=os.clock(); coreModal=false
        -- Read-only, best-effort inspection; CoreGui can be inaccessible.
        pcall(function()
            local cg=game:GetService("CoreGui")
            for _,o in ipairs(cg:GetDescendants()) do
                if o:IsA("GuiObject") and matches(o.Name,{"purchaseprompt","purchase dialog","purchaseDialog","purchaseconfirm","paymentdialog"}) then
                    local node=o; local shown=true
                    while node and node~=cg do
                        if node:IsA("GuiObject") and not node.Visible then shown=false; break end
                        if node:IsA("ScreenGui") and not node.Enabled then shown=false; break end
                        node=node.Parent
                    end
                    if shown and node==cg then coreModal=true; break end
                end
            end
        end)
    end
    return coreModal
end
local function visible(obj)
    local p=obj
    while p and p~=pg do
        if p:IsA("GuiObject") and not p.Visible then return false end
        if p:IsA("ScreenGui") and not p.Enabled then return false end
        p=p.Parent
    end
    return p==pg
end
local lastUI=-math.huge; local uiShop=false; local uiHint=""; local uiModal=false
local function inspectUI()
    if os.clock()-lastUI<1 then return uiShop,uiHint,uiModal end
    lastUI=os.clock(); uiShop=false; uiHint=""; uiModal=false; uiEvidence={}; numericUI={}; local metricSeen=0
    local seen=0
    for _,o in ipairs(pg:GetDescendants()) do
        if seen>=1200 then break end
        seen=seen+1
        if not o:IsDescendantOf(gui) and (o:IsA("TextLabel") or o:IsA("TextButton")) and visible(o) then
            if matches(o.Text,shopWords) then
                uiShop=true
                -- A shop button alone is not a modal. Only detect named visible dialog ancestors.
                local p=o.Parent
                for _=1,4 do
                    if not p or p==pg then break end
                    if p:IsA("GuiObject") and matches(p.Name,{"dialog","modal","purchaseprompt","checkout","confirm"}) then uiModal=true; break end
                    p=p.Parent
                end
            else
                addEvidence(uiEvidence,o.Text,2)
                if metricSeen<40 and o:IsA("TextLabel") then
                    local label,num=o.Text:match("^%s*([%a%s_]+)%s*:%s*(.+)$")
                    if not label then label=o.Name; num=o.Text end
                    local value=parseNumber(num)
                    if value and matches(label,progressWords) and not matches(label,noMetricWords) then
                        local k="ui:"..string.lower(label):sub(1,60)
                        if numericUI[k]==nil then numericUI[k]=value; metricSeen=metricSeen+1 end
                    end
                end
                if uiHint=="" and matches(o.Text,goalWords) then uiHint=o.Text:sub(1,85) end
            end
        end
    end
    return uiShop,uiHint,uiModal
end
local function progress()
    local d={}; local n=0; local known={}
    local function put(key,value)
        local k=string.lower(key)
        if n>=60 or not finite(value) or not matches(k,progressWords) or matches(k,noMetricWords) or matches(k,shopWords) then return end
        if not known[k] then d[k]=value; known[k]=true; n=n+1 end
    end
    local ls=player:FindFirstChild("leaderstats")
    if ls then for _,o in ipairs(ls:GetChildren()) do
        if o:IsA("NumberValue") or o:IsA("IntValue") then put(o.Name,o.Value) end
    end end
    for k,v in pairs(player:GetAttributes()) do put(k,v) end
    for k,v in pairs(numericUI) do put(k:sub(4),v) end
    metricCount=n
    return d
end
local function classify(values,world)
    local scores={}
    for _,kind in ipairs(types) do
        local score=0; local unique=0
        for _,term in ipairs(kind.terms) do
            local best=0
            for t,w in pairs(uiEvidence) do if matches(t,{term}) then best=math.max(best,w) end end
            for t,w in pairs(world) do if matches(t,{term}) then best=math.max(best,w) end end
            for k in pairs(values) do if matches(k,{term}) then best=math.max(best,4) end end
            if best>0 then score=score+best; unique=unique+1 end
        end
        if unique>=2 then score=score+math.min(unique,4) end
        scores[#scores+1]={kind=kind,score=score,unique=unique}
    end
    table.sort(scores,function(a,b) return a.score>b.score end)
    local a,b=scores[1],scores[2]
    if a.score>=5 and a.unique>=2 and a.score>b.score then
        profile=a.kind; certainty=a.score-b.score
        mem.facts["type_"..profile.id]=math.max(mem.facts["type_"..profile.id] or 0,a.score)
    else profile=nil; certainty=0 end
end
local function progressReward(before,after)
    local r=0; local improved=""
    for k,v in pairs(after) do
        if before[k]~=nil then
            local delta=v-before[k]
            if delta>0 then r=r+math.min(2,1+math.log(1+delta)/8); if improved=="" then improved=k end
            elseif delta<0 then r=r-0.5 end
        end
        local key="best:"..k
        if mem.facts[key] or count(mem.facts)<180 then mem.facts[key]=math.max(mem.facts[key] or v,v) end
    end
    return math.clamp(r,-4,6),improved
end
local function rememberFact(k,v)
    if mem.facts[k] or count(mem.facts)<195 then mem.facts[k]=v end
end
local function rememberCell(k)
    recentCells[#recentCells+1]=k
    if #recentCells>12 then table.remove(recentCells,1) end
end
local function repeats(k)
    local n=0
    for _,v in ipairs(recentCells) do if v==k then n=n+1 end end
    return n
end
local function pruneCooldown()
    local now=os.clock()
    for k,v in pairs(cooldown) do if v<=now then cooldown[k]=nil end end
end
local function rayParams(c)
    local p=RaycastParams.new(); p.FilterType=Enum.RaycastFilterType.Exclude; p.FilterDescendantsInstances={c}; p.RespectCanCollide=true; return p
end
local function floorAt(p,rp)
    local ray=WS:Raycast(p+Vector3.new(0,7,0),Vector3.new(0,-30,0),rp)
    if ray and ray.Material~=Enum.Material.Water and not named(ray.Instance,dangerWords) and not named(ray.Instance,shopWords) then return ray.Position end
end
local function flat(p) return Vector3.new(p.X,0,p.Z) end
local function nearShop(p,shops)
    for _,q in ipairs(shops) do if (flat(p)-flat(q)).Magnitude<13 and math.abs(p.Y-q.Y)<15 then return true end end
    return false
end
local function nearestShop(p,shops)
    local d=math.huge
    for _,q in ipairs(shops) do if math.abs(p.Y-q.Y)<15 then d=math.min(d,(flat(p)-flat(q)).Magnitude) end end
    return d
end
local function scan(c,r,rad)
    local op=OverlapParams.new(); op.FilterType=Enum.RaycastFilterType.Exclude; op.FilterDescendantsInstances={c}; op.MaxParts=900
    local shops,goals={},{}
    local world={}; local safeParts={}
    local ok,parts=pcall(function() return WS:GetPartBoundsInRadius(r.Position,rad,op) end)
    if ok then for _,p in ipairs(parts) do
        if named(p,shopWords) then
            if #shops<240 then shops[#shops+1]=p.Position end
        elseif not named(p,dangerWords) then
            if #safeParts<900 then safeParts[#safeParts+1]=p end
            local obj=p
            for _=1,3 do if not obj or obj==WS then break end; addEvidence(world,obj.Name,1); obj=obj.Parent end
        end
    end end
    lastWorldEvidence=world; classify(progress(),world)
    for _,p in ipairs(safeParts) do
        if #goals<100 and (named(p,goalWords) or (profile and named(p,profile.targets))) then goals[#goals+1]=p.Position end
    end
    -- Touch-based purchase zones can exist; do not intentionally approach recognized shop areas.
    local rp=rayParams(c); local opts={}; local seen={}; local from=cell(floorAt(r.Position,rp) or r.Position)
    local function add(p,isGoal)
        local f=floorAt(p,rp); if not f or nearShop(f,shops) then return end
        local k=cell(f); if k==from then return end
        if seen[k] then
            if isGoal and not seen[k].goal then seen[k].goal=true; seen[k].score=seen[k].score+1.6 end
            return
        end
        local key=from..">"..k; local rec=mem.edges[key] or {q=0,n=0}
        if cooldown[key] and cooldown[key]>os.clock() then return end
        local novelty=1/(1+(mem.cells[k] or 0))
        local dist=(f-r.Position).Magnitude
        local goalBonus=isGoal and 1.4 or 0
        local score=rec.q+3*novelty+1.2/math.sqrt(1+rec.n)-1.5*math.abs(dist-22)/math.max(22,rad)+goalBonus-1.2*repeats(k)+math.random()*0.30
        if stalls>=3 then score=score-0.025*dist+2*novelty end
        if nearestShop(r.Position,shops)<13 then score=score+math.min(4,(nearestShop(f,shops)-nearestShop(r.Position,shops))/6) end
        local option={pos=f,key=key,score=score,goal=isGoal}; opts[#opts+1]=option; seen[k]=option
    end
    -- 16 directions, three distances: 48 sample points, plus named objectives.
    for _,d in ipairs({8,14,22,36,math.max(40,rad/2),rad}) do
        for i=0,15 do
            local a=i*math.pi/8
            add(r.Position+Vector3.new(math.cos(a)*d,0,math.sin(a)*d),false)
        end
    end
    if autoGoal then for _,p in ipairs(goals) do
        -- Explore toward a hint in short stages; never activate it.
        local dir=flat(p-r.Position)
        if dir.Magnitude>8 then add(r.Position+dir.Unit*math.min(32,dir.Magnitude-6),true) end
    end end
    table.sort(opts,function(a,b) return a.score>b.score end)
    return opts,shops,#goals,rp
end
local function live(g) return not dead and running and g==epoch and gui.Parent~=nil end
local function stopWorker(message)
    running=false; epoch=epoch+1
    if worker then pcall(task.cancel,worker); worker=nil end
    destroyPath(); halt(); releaseControls(); save(); say(message); show()
end
-- Fallback only on short, unobstructed, continuous safe ground.
local function directPath(c,h,r,a,shops)
    local rp=rayParams(c); local from=r.Position
    local dir=flat(a.pos-from); local distance=dir.Magnitude
    if distance<3 or distance>28 or nearShop(from,shops) then return nil end
    local lastFloor=floorAt(from,rp)
    if not lastFloor then return nil end
    local points={}; local samples=math.ceil(distance/2)
    for i=1,samples do
        local p=from+dir*(i/samples)
        local ground=floorAt(p,rp)
        if not ground or nearShop(ground,shops) or math.abs(ground.Y-lastFloor.Y)>1.8 then return nil end
        local head=ground+Vector3.new(0,math.max(2,h.HipHeight+r.Size.Y/2),0)
        local previous=lastFloor+Vector3.new(0,math.max(2,h.HipHeight+r.Size.Y/2),0)
        if WS:Raycast(previous,head-previous,rp) then return nil end
        points[#points+1]={Position=ground,Action=Enum.PathWaypointAction.Walk}
        lastFloor=ground
    end
    return points
end
local function waypoints(c,h,r,a,shops)
    destroyPath()
    local path=PF:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,AgentCanClimb=false,WaypointSpacing=4})
    activePath=path
    local lift=math.clamp(h.HipHeight+r.Size.Y/2,2,5)
    local ok=pcall(function() path:ComputeAsync(r.Position,a.pos+Vector3.new(0,lift,0)) end)
    if not ok or path.Status~=Enum.PathStatus.Success then
        local why=ok and tostring(path.Status) or "ComputeAsync"
        destroyPath(); return directPath(c,h,r,a,shops),why
    end
    local pts=path:GetWaypoints(); destroyPath()
    local escaping=nearShop(r.Position,shops); local prev=r.Position
    for _,w in ipairs(pts) do
        local length=(w.Position-prev).Magnitude
        for i=1,math.max(1,math.ceil(length/3)) do
            local p=prev:Lerp(w.Position,i/math.max(1,math.ceil(length/3)))
            if escaping then
                if nearestShop(p,shops)+0.5<nearestShop(prev,shops) then return nil,"Shop-Sicherheitsabstand" end
                if not nearShop(p,shops) then escaping=false end
            elseif nearShop(p,shops) then return nil,"Shop-Sicherheitsabstand" end
        end
        prev=w.Position
    end
    return pts
end
local function follow(g,c,h,r,pts,rp)
    local startPos=r.Position; local shopAtStart=uiModal
    local began=os.clock()
    for i,w in ipairs(pts) do
        if not live(g) then return "cancel" end
        if player.Character~=c or h.Health<=0 then return "death" end
        if (flat(r.Position)-flat(w.Position)).Magnitude>2 or math.abs(r.Position.Y-w.Position.Y)>5 then
            local deadline=os.clock()+math.clamp((r.Position-w.Position).Magnitude/math.max(6,h.WalkSpeed)*4+2,3,9)
            local nextMove=0
            local lastMove=os.clock(); local lastPos=r.Position; local jumped=false
            while live(g) do
                if player.Character~=c or h.Health<=0 then return "death" end
                local _,_,modal=inspectUI()
                if menuOpen() then halt(); return "pause" end
                -- Never click/dismiss a menu. Replan once on a new shop dialog.
                if modal and not shopAtStart then halt(); return "replan" end
                local dist=(flat(r.Position)-flat(w.Position)).Magnitude
                if dist<2.2 and math.abs(r.Position.Y-w.Position.Y)<5 then break end
                if os.clock()>deadline or os.clock()-began>30 then return "Zeitlimit" end
                local direction=flat(w.Position-r.Position)
                if direction.Magnitude>0.1 then
                    local obstacle=WS:Raycast(r.Position,direction.Unit*math.min(3,direction.Magnitude),rp)
                    if obstacle and (named(obstacle.Instance,shopWords) or named(obstacle.Instance,dangerWords)) then return "Shop/Gefahr" end
                    local ahead=r.Position+direction.Unit*math.min(4,direction.Magnitude)
                    if not floorAt(ahead,rp) and w.Action~=Enum.PathWaypointAction.Jump then return "Kein sicherer Boden" end
                    if os.clock()>=nextMove then h:MoveTo(w.Position); nextMove=os.clock()+0.6 end
                end
                if w.Action==Enum.PathWaypointAction.Jump and not jumped then h.Jump=true; jumped=true end
                if (r.Position-lastPos).Magnitude>0.8 then lastPos=r.Position; lastMove=os.clock() end
                if os.clock()-lastMove>2.0 then
                    if not jumped and floorAt(r.Position,rp) then h.Jump=true; jumped=true; nextMove=0; lastMove=os.clock() else return "Keine Bewegung" end
                end
                task.wait(0.10)
            end
            if not live(g) then return "cancel" end
            mark(floorAt(r.Position,rp) or r.Position)
        end
    end
    return (flat(r.Position)-flat(startPos)).Magnitude>2 and "success" or "blocked"
end
local function loop(g)
    while live(g) do
        pruneCooldown()
        local c,h,r=char()
        if menuOpen() then halt(); say("Roblox-Dialog: warte, KI bleibt aktiv."); task.wait(0.6)
        elseif not c then say("Warte auf Respawn ..."); task.wait(0.6)
        else
            local shop,ui=inspectUI()
            lockControls()
            hint.Text=(shop and "Shop-Hinweis ignoriert. " or "")..(ui~="" and ui or "Suche Wege und Ziele ...")
            say("Scan: "..ranges[ri].." Studs ...")
            local opts,shops,goals,rp=scan(c,r,ranges[ri])
            if not live(g) then return end
            local label=profile and (profile.label.." | "..profile.goal) or "Spieltyp unklar: sammle Hinweise"
            hint.Text=label.."\nWerte: "..metricCount..(shop and " | Shop ignoriert" or "")
            local chosen,pts
            attempts=attempts+1
            local current=floorAt(r.Position,rp) or r.Position
            local idleKey=cell(current)..">idle"
            local idle=mem.edges[idleKey]
            local shouldObserve=autoGoal and not nearShop(current,shops) and (attempts%6==0 or (idle and idle.q>1.5 and attempts%3==0))
            if shouldObserve then
                halt(); inspectUI(); local before=progress(); local hp=h.Health
                say("Teste: Warten / passiver Fortschritt")
                local deadline=os.clock()+3
                while live(g) and os.clock()<deadline and not menuOpen() and player.Character==c and h.Health>0 do task.wait(0.25) end
                if not live(g) then return end
                if not menuOpen() and player.Character==c and h.Health>0 then
                    inspectUI(); local gain,k=progressReward(before,progress())
                    local good=gain>0 and h.Health>=hp
                    learn({key=idleKey},good and gain+0.5 or -0.8,good)
                    lastGain=gain; lastMetric=k
                    if good then say("Passiver Fortschritt: "..k) else say("Warten ohne Fortschritt") end
                    show()
                end
            end
            local tries=math.min(10,#opts)
            local why="Keine sicheren Ziele"
            for i=1,tries do
                if not live(g) then return end
                if menuOpen() then break end
                local a=opts[i]; local p,reason=waypoints(c,h,r,a,shops)
                why=reason or why
                if not live(g) then return end
                if p then chosen,pts=a,p; break end
                learn(a,-2,false); cooldown[a.key]=os.clock()+20
                task.wait(0.05)
            end
            if chosen then
                inspectUI(); local before=progress(); local p0=r.Position; local hp=h.Health
                local new=not mem.cells[cell(chosen.pos)]
                say((chosen.goal and "Erkunde erkanntes Ziel" or "Erkunde neue Route").." | "..goals.." Hinweise")
                local result=follow(g,c,h,r,pts,rp); halt()
                if not live(g) then return end
                if result~="pause" and result~="replan" and result~="cancel" then
                    local moved=(flat(r.Position)-flat(p0)).Magnitude
                    local success=result=="success" and (flat(r.Position)-flat(chosen.pos)).Magnitude<6
                    local partial=not success and moved>=5 and result~="death" and h.Health>=hp
                    local reward=success and (new and 3 or 1) or (partial and 0.5 or (result=="death" and -6 or -3))
                    say(string.format("%s | %.1f Studs",success and "Ziel erreicht" or (partial and "Teilweg" or result),moved))
                    if h.Health<hp then reward=reward-2 end
                    inspectUI(); local after=progress(); local gain,metric=progressReward(before,after)
                    lastGain=gain; lastMetric=metric
                    reward=reward+gain*1.8
                    if success or partial then stalls=0; rememberCell(cell(floorAt(r.Position,rp) or r.Position)) else stalls=stalls+1; cooldown[chosen.key]=os.clock()+25 end
                    if gain>0 and profile then
                        local k="gain_"..profile.id
                        rememberFact(k,math.min(100000,(mem.facts[k] or 0)+gain))
                        say("Fortschritt: "..metric.." | "..profile.label)
                    elseif profile and profile.id=="training" and gain==0 and moved>=5 then
                        say("Training erkannt | Bewegung allein ohne Fortschritt")
                    end
                    mark(floorAt(p0,rp) or p0); if r.Parent then mark(floorAt(r.Position,rp) or r.Position) end
                    learn(chosen,reward,success)
                end
                show(); task.wait(0.8)
            else
                halt(); stalls=stalls+1; show(); say("Pfad fehlt: "..why)
                task.wait(math.min(3,1+stalls*0.2))
            end
        end
    end
end
connect(start.Activated,function()
    if dead or running then return end
    running=true; epoch=epoch+1; local g=epoch
    lockControls(); if not live(g) then if not running then releaseControls() end; return end; say("KI gestartet.")
    worker=task.spawn(function()
        local ok,err=pcall(loop,g)
        if live(g) then
            running=false; worker=nil; destroyPath(); halt(); releaseControls(); save()
            say(ok and "KI beendet." or "Fehler: "..tostring(err):sub(1,110)); show()
        end
    end)
end)
connect(stop.Activated,function() if not dead then stopWorker("Pausiert. Gedächtnis gespeichert, falls verfügbar.") end end)
local function unload(external)
    if dead then return end
    stopWorker("Entladen ..."); dead=true
    for _,c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    table.clear(connections)
    if not external and gui.Parent then gui:Destroy() end
end
connect(unloadBtn.Activated,function() unload(false) end)
connect(signal.Event,function() unload(false) end)
connect(gui.Destroying,function() if not dead then unload(true) end end)
-- No external updates, remote execution, purchases, clicks or prompt interactions.
