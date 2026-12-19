local K=require("bbm_keys")
local defaults=require("bbm_config")
local checks,bindings,actions=0,{},{}
local function eq(x,y) assert(x==y,tostring(x).." vs "..tostring(y)) checks=checks+1 end
ModifierKey={ALT=18,CONTROL=17,SHIFT=16}
Key={ONE=49,TWO=50,THREE=51,ZERO=48}
for i=65,90 do Key[string.char(i)]=i end
local function name(k,mods) return table.concat(mods,",").."_"..k end
function IsKeyBindRegistered(k,mods) return bindings[name(k,mods)]~=nil end
function RegisterKeyBind(k,mods,cb)
    assert(type(k)=="number" and type(mods)=="table" and #mods>0)
    local n=name(k,mods)
    assert(not bindings[n])
    bindings[n]=cb
end
local function dispatch(a) actions[#actions+1]=a end
local function log() end
local current=K.new(defaults,dispatch,log,ini)
eq(current.quick,"Alt+K") eq(current.panel,"Alt+J")
bindings["18_74"]() eq(actions[1],"panel")
bindings["18_75"]() eq(actions[2],"quick")
eq(current.save("Alt+J","Alt+J"),false)
eq(current.save("F7","Alt+K"),false)
eq(current.save("Alt+J","F8"),false)
bindings["17_88"]=true
eq(current.save("Ctrl+X","Alt+K"),false)
eq(current.save("Ctrl+Alt+J","Ctrl+3"),true)
bindings["18_74"]() bindings["18_75"]() eq(#actions,2)
bindings["17,18_74"]() bindings["17_51"]() eq(#actions,4) eq(actions[4],"quick")
eq(K.load(ini).quick,"Ctrl+3")
eq(current.save("Ctrl+Alt+J","Off"),true)
bindings["17_51"]() eq(#actions,4)
bindings={}
local new=K.new(defaults,dispatch,log,ini)
eq(new.quick,"Off") eq(new.panel,"Ctrl+Alt+J")
eq(bindings["18_75"],nil)
eq(new.save("Alt+J","Alt+K"),true)
bindings={["18_74"]=true,["18_75"]=true}
local collision=K.new(defaults,dispatch,log,ini)
eq(collision.panel,"Ctrl+Alt+J") eq(collision.quick,"Off")
bindings={}
local ctrl=require("bbm_controller").new({},log,K.new(defaults,dispatch,log,ini),function() end)
ctrl.open=true
ctrl.input({},"settings")
ctrl.input({},"field","quick")
ctrl.input({},"modifier","Ctrl")
ctrl.input({},"letter","L")
ctrl.input({},"save")
eq(ctrl.edit,nil) eq(ctrl.keys.quick,"Ctrl+L")
eq(K.load(ini).quick,"Ctrl+L")
ctrl.input({},"mode",3)
eq(K.load(ini).mode,3)
ctrl.input({},"settings")
ctrl.input({},"disableQuick")
ctrl.input({},"cancel")
eq(K.load(ini).quick,"Ctrl+L")
local f=assert(io.open(ini,"w")) f:write("not a settings file") f:close()
eq(K.load(ini),nil) eq(ctrl.keys.persist(),false)
print("PASS: "..checks.." hotkey and persistence checks")
