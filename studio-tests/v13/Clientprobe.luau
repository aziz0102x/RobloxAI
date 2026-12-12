-- offline.py prefixes this file with mountClient(), containing the exact LocalScript.
-- This fixture supplies event objects and two observed camera views, without Roblox.
local listeners = {}
local function signal()
    local callbacks = {}
    local event = {}
    function event:Connect(fn)
        local link = {}
        function link:Disconnect() callbacks[link] = nil end
        callbacks[link] = fn
        return link
    end
    function event:fire(...)
        for _, fn in pairs(table.clone(callbacks)) do fn(...) end
    end
    table.insert(listeners, callbacks)
    return event
end
local levels = {Touch = "Touch", MouseButton1 = "MouseButton1"}
local states = {End = {Name = "End"}, Cancel = {Name = "Cancel"}}
local destroy = signal()
local gui, button
local instances = {}
function instances.new(class)
    if class == "ScreenGui" then
        gui = {Destroy = function(self) self.destroyed = true end}
        return gui
    end
    assert(class == "TextButton")
    button = {InputBegan = signal()}
    return button
end
local render = signal()
local uis = {InputEnded = signal(), WindowFocusReleased = signal()}
local gs = {MenuOpened = signal()}
local player = {CharacterRemoving = signal(), WaitForChild = function() return {} end}
local services = {
    RunService = {IsStudio = function() return true end, IsClient = function() return true end, RenderStepped = render},
    Players = {LocalPlayer = player}, UserInputService = uis, GuiService = gs,
}
local function constant() return 0 end
local enums = {UserInputType = levels, UserInputState = states, Font = {GothamMedium = 0}}
local function direction(x, z)
    return table.freeze({x = x, z = z, Dot = function(a, b) return a.x * b.x + a.z * b.z end})
end
local look = direction(1, 0)
local cframe = table.freeze(setmetatable({}, {__index = function(_, key)
    assert(key == "LookVector") return look
end}))
local camera = table.freeze({CFrame = cframe, CameraType = {Name = "Custom"}})
local world = {CurrentCamera = camera}
local log = {}
mountClient({GetService = function(_, key) return assert(services[key]) end},
    {Destroying = destroy}, world, instances, enums, {new = constant},
    {fromScale = constant, fromOffset = constant}, {new = constant, fromRGB = constant},
    function(line) table.insert(log, line) end)

local function touch()
    local changed = signal()
    local obj = {UserInputType = levels.Touch, GetPropertyChangedSignal = function() return changed end}
    button.InputBegan:fire(obj)
    return obj, changed
end
local idle = "Zum Test gedrückt halten"
local pressed = "Testtaste gehalten"
local function complete(name, f)
    local obj, changed = touch()
    assert(button.Text == pressed, name)
    local before = #log
    f(obj, changed)
    assert(button.Text == idle and #log == before + 1, name)
    uis.InputEnded:fire(obj)
    assert(#log == before + 1, name .. " duplicate release")
end
complete("Touch-End", function(obj) uis.InputEnded:fire(obj) end)
complete("Cancel", function(obj, event) obj.UserInputState = states.Cancel event:fire() end)
complete("Menü", function() gs.MenuOpened:fire() end)
complete("Fokus", function() uis.WindowFocusReleased:fire() end)
complete("Respawn", function() player.CharacterRemoving:fire() end)
complete("Zweiter Finger", function(obj)
    local other = touch()
    uis.InputEnded:fire(other)
    assert(button.Text == pressed)
    uis.InputEnded:fire(obj)
end)
render:fire(1)
look = direction(0, 1)
render:fire(1)
world.CurrentCamera = nil
render:fire(1)
world.CurrentCamera = table.freeze({CFrame = cframe, CameraType = {Name = "Scriptable"}})
for _ = 1, 5 do render:fire(1) end
assert(string.find(log[#log], "7 Frames | letzter Typ Scriptable | größte Drehung 90.0", 1, true))
local count = #log
render:fire(1)
assert(#log == count, "Camera sampler exceeded observation window")
touch()
destroy:fire()
assert(gui.destroyed and button.Text == idle)
-- Every subscription owned by the client script must be disconnected.
for _, callbacks in ipairs(listeners) do
    for _ in pairs(callbacks) do
        assert(false, "Test listener still registered after shutdown")
    end
end
print("Clientprobe bestanden: Eingabeende, Cancel, Menü, Fokus, Respawn, zweiter Finger, Kamerawechsel und Abbau")
