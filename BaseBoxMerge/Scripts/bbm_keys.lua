-- Only active combinations are dispatched. UE4SS 4 does not expose a
-- single-binding removal API; old callbacks stay inert until mod unload.
local K={}
K.mods={"Alt","Ctrl","Ctrl+Alt","Ctrl+Shift"}
K.letters="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
local names={["0"]="ZERO",["1"]="ONE",["2"]="TWO",["3"]="THREE",["4"]="FOUR",["5"]="FIVE",
    ["6"]="SIX",["7"]="SEVEN",["8"]="EIGHT",["9"]="NINE"}
function K.parse(chord)
    if type(chord)~="string" then return end
    local mod,k=chord:match("^([A-Za-z+]+)%+([A-Z0-9])$")
    for _,v in ipairs(K.mods) do if mod==v then return mod,k end end
end
local function args(chord)
    local mod,k=K.parse(chord)
    if not mod then return end
    local mods={}
    if mod:find("Ctrl") then mods[#mods+1]=ModifierKey.CONTROL end
    if mod:find("Alt") then mods[#mods+1]=ModifierKey.ALT end
    if mod:find("Shift") then mods[#mods+1]=ModifierKey.SHIFT end
    return Key[names[k] or k],mods
end
local function path()
    local home=os.getenv("LOCALAPPDATA")
    if home and home~="" then return home.."\\Pal\\Saved\\Config\\BaseBoxMerge.ini" end
end
local function valid(v)
    return K.parse(v.panel) and (v.quick=="Off" or K.parse(v.quick)) and
        v.quick~=v.panel and (v.mode==1 or v.mode==2 or v.mode==3)
end
function K.load(p)
    if not p then return end
    local f=io.open(p,"rb")
    if not f then return end
    local text=f:read(1024) or ""
    f:close()
    text=text:gsub("\r","")
    local panel,quick,mode=text:match("^%[BaseBoxMerge%]\nPanel=([^\n]+)\nQuick=([^\n]+)\nMode=([123])%s*$")
    local t={panel=panel,quick=quick,mode=tonumber(mode)}
    if valid(t) then return t end
end
function K.write(p,t)
    if not p or not valid(t) then return false end
    local old=io.open(p,"rb")
    if old then
        local header=old:read("*l")
        old:close()
        if not header or header:gsub("\r","")~="[BaseBoxMerge]" then return false end
    end
    local f=io.open(p,"wb")
    if not f then return false end
    local wrote=f:write(("[BaseBoxMerge]\nPanel=%s\nQuick=%s\nMode=%d\n"):format(t.panel,t.quick,t.mode))
    local closed=f:close()
    return not not (wrote and closed)
end
function K.new(defaults,dispatch,log,p)
    if p==nil then
        local ok,value=pcall(path)
        p=ok and value or nil
    end
    local ok,value=pcall(K.load,p)
    local saved=ok and value or nil
    if not valid(defaults) then defaults={panel="Alt+J",quick="Alt+K",mode=1} end
    local t=saved or defaults
    local bound={}
    local current={mode=t.mode,quick="Off",defaults=defaults}
    local function available(chord)
        if chord=="Off" or bound[chord] then return true end
        local key,mods=args(chord)
        if not key then return false end
        if IsKeyBindRegistered then
            local pass,used=pcall(IsKeyBindRegistered,key,mods)
            if not pass or used then return false end
        end
        return true
    end
    local function register(chord)
        if chord=="Off" or bound[chord] then return end
        local key,mods=args(chord)
        assert(key and #mods>0)
        RegisterKeyBind(key,mods,function()
            if current.panel==chord then dispatch("panel")
            elseif current.quick==chord then dispatch("quick") end
        end)
        bound[chord]=true
    end
    function current.persist()
        local success,written=pcall(K.write,p,current)
        return success and written
    end
    function current.save(panel,quick)
        if panel==quick then return false,"两个操作不能使用相同组合键。" end
        if not K.parse(panel) or (quick~="Off" and not K.parse(quick)) then return false,"请选择修饰键和主键。" end
        if not available(panel) or not available(quick) then return false,"该组合已在 UE4SS 注册，请换一个。" end
        local success=pcall(function() register(panel) register(quick) end)
        if not success then return false,"快捷键注册失败，原设置已保留。" end
        current.panel,current.quick=panel,quick
        local kept=current.persist()
        log("bindings updated panel="..panel.." quick="..quick.." saved="..tostring(kept))
        return true,kept and "已保存，新的快捷键立即生效。" or "新键已生效，配置写入失败，仅本次有效。"
    end
    for _,chord in ipairs({t.panel,defaults.panel,"Ctrl+Alt+J","Ctrl+Shift+J","Alt+U","Ctrl+Alt+U"}) do
        if available(chord) then register(chord) current.panel=chord break end
    end
    if not current.panel then error("No free panel hotkey. Edit bbm_config.lua.",0) end
    if t.quick~=current.panel and available(t.quick) then register(t.quick) current.quick=t.quick
    else log("quick key occupied, quick sort disabled") end
    return current
end
return K
