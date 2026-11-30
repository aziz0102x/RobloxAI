-- Inxv Hub v1.1 | Mobile-first module launcher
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
    bg=Color3.fromRGB(13,15,24), panel=Color3.fromRGB(20,24,37),
    card=Color3.fromRGB(29,34,51), hover=Color3.fromRGB(40,47,69),
    border=Color3.fromRGB(51,59,83), white=Color3.fromRGB(240,244,255),
    muted=Color3.fromRGB(153,166,190), purple=Color3.fromRGB(154,113,255),
    cyan=Color3.fromRGB(72,217,236), green=Color3.fromRGB(110,226,174),
    red=Color3.fromRGB(255,130,151)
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
    corner(b,10)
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
corner(shell,17); stroke(shell,C.border)
local scale=make("UIScale",shell,{Scale=1})
local accent=make("Frame",shell,{Size=UDim2.new(1,0,0,3),BackgroundColor3=C.white,BorderSizePixel=0})
local gradient=make("UIGradient",accent,{Color=ColorSequence.new({
    ColorSequenceKeypoint.new(0,C.purple),ColorSequenceKeypoint.new(0.5,C.cyan),
    ColorSequenceKeypoint.new(1,C.purple)
})})
local shine=TS:Create(gradient,TweenInfo.new(2.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Offset=Vector2.new(0.65,0)})
shine:Play()
local head=make("Frame",shell,{Size=UDim2.new(1,0,0,68),BackgroundTransparency=1,Active=true})
local logo=make("Frame",head,{Position=UDim2.fromOffset(16,14),Size=UDim2.fromOffset(40,40),BackgroundColor3=C.purple,BorderSizePixel=0})
corner(logo,12)
make("UIGradient",logo,{Rotation=40,Color=ColorSequence.new(C.purple,C.cyan)})
local logoText=label(logo,"IX",0,0,40,40,18,C.bg,Enum.Font.GothamBlack)
logoText.TextXAlignment=Enum.TextXAlignment.Center
local title=label(head,"Inxv Hub",68,12,210,24,21,C.white,Enum.Font.GothamBold)
local subtitle=label(head,"MODULE LAUNCHER  /  V1.1",69,37,230,17,10,C.muted,Enum.Font.GothamMedium)
local body=make("CanvasGroup",shell,{Position=UDim2.fromOffset(12,69),Size=UDim2.fromOffset(446,258),BackgroundTransparency=1})
local footer=label(shell,"LOCAL  /  FREE  /  NO PURCHASE ACTIONS",18,318,434,16,10,C.muted,Enum.Font.GothamMedium)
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
    minBtn.Text=minimized and "+" or "-"
    body.Visible=not minimized; footer.Visible=not minimized
    fit()
    tw(shell,0.28,{Size=UDim2.fromOffset(470,minimized and 68 or 340),Position=UDim2.fromScale(0.5,0.5)})
end
minBtn=button(head,"-",365,17,38,34,toggleMin,rootConnections,C.card)
closeBtn=button(head,"X",410,17,44,34,function() unloadHub(false) end,rootConnections,Color3.fromRGB(62,34,50),C.red)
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
    id="interface-demo",title="Interface-Demo",description="Design und Modulwechsel testen",demo=true,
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
        title.Text="Inxv Hub"; subtitle.Text="MODULE LAUNCHER  /  V1.1"
        label(body,"SPIELAUSWAHL",10,1,426,18,11,C.cyan,Enum.Font.GothamBold)
        label(body,"Waehle dein Spiel",10,22,426,29,22,C.white,Enum.Font.GothamBold)
        label(body,"Place ID: "..tostring(game.PlaceId).."  |  "..#modules.." Spielmodule",10,54,426,20,12,C.muted)
        local list=make("ScrollingFrame",body,{
            Position=UDim2.fromOffset(8,84),Size=UDim2.fromOffset(430,158),
            BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,
            ScrollBarImageColor3=C.purple,CanvasSize=UDim2.fromOffset(0,0),
            AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y
        })
        make("UIListLayout",list,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
        local function row(m,order)
            local available=supported(m)
            local r=make("Frame",list,{Size=UDim2.new(1,-5,0,65),BackgroundColor3=C.panel,BorderSizePixel=0,LayoutOrder=order})
            corner(r,12); stroke(r)
            label(r,m.title,12,7,276,25,15,C.white,Enum.Font.GothamBold)
            label(r,m.description or "",12,31,276,22,11,C.muted)
            button(r,available and "OEFFNEN  >" or "ANDERES SPIEL",291,15,124,35,
                function() if available then openModule(m) end end,pageConnections,
                available and C.purple or C.card,available and C.bg or C.muted)
        end
        if #modules==0 then
            local empty=make("Frame",list,{Size=UDim2.new(1,-5,0,66),BackgroundColor3=C.panel,BorderSizePixel=0,LayoutOrder=0})
            corner(empty,12); stroke(empty)
            label(empty,"Noch keine Spielmodule",12,7,399,23,15,C.white,Enum.Font.GothamBold)
            label(empty,"Weitere Spiele erscheinen hier nach der Entwicklung.",12,32,399,22,11,C.muted)
        end
        for i,m in ipairs(modules) do row(m,i) end
        row(demo,#modules+1)
    end)
end
renderHub()
tw(shell,0.4,{GroupTransparency=0})
