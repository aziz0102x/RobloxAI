-- Inxv Hub v2.0 | Mobile-first module launcher
-- Only use game modules in experiences that permit their functionality.
-- No purchase, trading, remote interaction or external AI services.
local Players=game:GetService("Players")
local TS=game:GetService("TweenService")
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
local subtitle=label(head,"P L A Y   /   0 2",69,37,230,17,10,C.muted,Enum.Font.GothamMedium)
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
    if i.Position.X>head.AbsolutePosition.X+head.AbsoluteSize.X-96*scale.Scale then return end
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
local function supported(m) return m.demo==true or (m.places and m.places[game.PlaceId]==true) end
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
        title.Text="Inxv Hub"; subtitle.Text="P L A Y   /   0 2"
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
            local letter=label(art,m.demo and "X" or string.upper(string.sub(m.title,1,1)),0,0,58,58,29,C.white,Enum.Font.GothamBlack)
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
