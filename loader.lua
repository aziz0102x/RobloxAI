-- Inxv Hub | permanent bootstrap
-- Keep this file and the user's execute URL stable. Publish future versions in hub.lua.
local HttpService=game:GetService("HttpService")
local nonce=tostring(os.time())..tostring(math.random(100000,999999999))
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local lookup={}
for i=1,#alphabet do lookup[alphabet:sub(i,i)]=i-1 end
local function decode64(input)
    local clean=input:gsub("%s","")
    assert(#clean%4==0,"Invalid base64 size")
    local out={}
    for i=1,#clean,4 do
        local a,b,c,d=clean:sub(i,i),clean:sub(i+1,i+1),clean:sub(i+2,i+2),clean:sub(i+3,i+3)
        local x,y=lookup[a],lookup[b]
        local z,w=lookup[c],lookup[d]
        assert(x and y and (z or c=="=") and (w or d=="="),"Invalid base64")
        out[#out+1]=string.char(x*4+math.floor(y/16))
        if z then out[#out+1]=string.char((y%16)*16+math.floor(z/4)) end
        if z and w then out[#out+1]=string.char((z%4)*64+w) end
    end
    return table.concat(out)
end
local function validate(source)
    assert(type(source)=="string" and source:match("^%-%- Inxv Hub v%d+%.%d+"),"Invalid hub source")
    local fn,err=loadstring(source)
    assert(fn,err)
    return fn,source:match("^[^\r\n]+")
end
local ok,fn,version=pcall(function()
    local body=game:HttpGet("https://api.github.com/repos/aziz0102x/RobloxAI/contents/hub.lua?ref=main&v="..nonce,true)
    local data=HttpService:JSONDecode(body)
    assert(data.encoding=="base64" and type(data.content)=="string","GitHub API content unavailable")
    return validate(decode64(data.content))
end)
if not ok then
    warn("[Inxv] GitHub API unavailable: "..tostring(fn).."; trying Raw (may be cached)")
    ok,fn,version=pcall(function()
        return validate(game:HttpGet("https://raw.githubusercontent.com/aziz0102x/RobloxAI/refs/heads/main/hub.lua?v="..nonce,true))
    end)
end
if not ok then error("[Inxv] Hub download failed: "..tostring(fn),0) end
print("[Inxv] Loaded "..version)
fn()
