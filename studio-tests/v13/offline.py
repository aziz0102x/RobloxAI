"""Reproduce the fixture checks with Python 3 and the official Luau CLI tools."""
import argparse
import hashlib
import pathlib
import subprocess
import tempfile
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent


def legacy_trace(path, replay):
    data = path.read_bytes()
    blob = hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()
    if blob != "260989f05ae692139ef87e26bfd2bd0255b2c65f":
        raise ValueError("Für den Altvergleich wird exakt hub.lua aus V12.0 benötigt")
    # Only the seven lines of the historical passive position sample enter the VM.
    snippet = "\n".join(data.decode("utf-8").splitlines()[2825:2832])
    return "local replay = (function()\n" + replay + "\nend)()\n" + """
local Vector3 = {}
local meta = {}
function Vector3.new(x,y,z)
    return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},meta)
end
function meta.__sub(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
local auto = {}
local function sample(x,z,now)
    local r = {Position=Vector3.new(x,0,z)}
""" + snippet + """
end
sample(0,0,0)
local new = replay.newMeter(0,0)
for i = 1, 60 do
    local cycle = i % 30
    local distance = math.min(cycle, 30 - cycle) / 6
    sample(distance, 0, i / 60)
    new:sample(distance, 0, 1 / 60)
end
assert(auto.speedMeasured == 0)
assert(math.abs(new:speed() - 10) < 0.00001)
print("Same trace | V12:", auto.speedMeasured, "Studs/s | fixture:", new:speed(), "Studs/s")
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--luau", default="luau")
    parser.add_argument("--compiler", default="luau-compile")
    parser.add_argument("--benchmark", action="store_true", help="Replay-Lasttest ohne Roblox-Engine")
    parser.add_argument("--v12", type=pathlib.Path, help="Pfad zur ursprünglichen hub.lua für den Messvergleich")
    args = parser.parse_args()
    place = ET.parse(ROOT / "Pruefstand.rbxlx")
    scripts = {}
    for item in place.iter("Item"):
        source = item.find("Properties/ProtectedString[@name='Source']")
        if source is not None:
            scripts[item.findtext("Properties/string[@name='Name']")] = source.text
    if set(scripts) != {"Pruefstand", "Replay", "Beobachtung"}:
        raise ValueError("Unerwartete Skripte im Studio-Projekt")
    with tempfile.TemporaryDirectory() as tmp:
        folder = pathlib.Path(tmp)
        for name, source in scripts.items():
            path = folder / (name + ".luau")
            path.write_text(source, encoding="utf-8")
            subprocess.run([args.compiler, "--null", str(path)], check=True)
        replay = "local r = (function()\n" + scripts["Replay"] + "\nend)()\nprint('Bestanden:', r.run(print))\n"
        if args.benchmark:
            replay += """
local function discard() end
local start = os.clock()
local initial, peak = gcinfo(), gcinfo()
for i = 1, 2000 do
    r.run(discard)
    peak = math.max(peak, gcinfo())
end
print(string.format("2000 Replay-Durchläufe | %.3f s | Lua-Heap Start %.0f, max. Stichprobe %.0f, Ende %.0f KiB",
    os.clock() - start, initial, peak, gcinfo()))
"""
        signature = "game, script, workspace, Instance, Enum, Vector2, UDim2, Color3, print"
        client = "local function mountClient(" + signature + ")\n" + scripts["Beobachtung"] + "\nend\n"
        client += (ROOT / "Clientprobe.luau").read_text(encoding="utf-8")
        cases = [("Replay.spec.luau", replay), ("Client.spec.luau", client)]
        if args.v12:
            cases.append(("V12-Messung.spec.luau", legacy_trace(args.v12, scripts["Replay"])))
        for filename, code in cases:
            path = folder / filename
            path.write_text(code, encoding="utf-8")
            subprocess.run([args.luau, str(path)], check=True)


if __name__ == "__main__":
    main()
