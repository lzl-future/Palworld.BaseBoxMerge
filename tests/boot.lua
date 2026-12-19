-- Cold start without a player or another mod. Keep configuration and I/O isolated.
local regs,lines={},{}
local original=print
os.getenv=function() return nil end
io.open=function() error("no settings file expected") end
Key={J="J",K="K"}
ModifierKey={ALT=1,CONTROL=2,SHIFT=3}
function RegisterKeyBind(k,mods,fn)
    assert(k and #mods==1 and mods[1]==1 and not regs[k])
    regs[k]=fn
end
function IsKeyBindRegistered() return false end
local idle
function LoopInGameThreadWithDelay(_,fn) idle=fn end
function ExecuteInGameThread(fn) fn() end
function FindFirstOf(class) assert(class=="PalPlayerController") end
function print(s) lines[#lines+1]=s end
require("main")
assert(type(idle)=="function" and regs.J and regs.K)
assert(lines[#lines]:find("panel=Alt+J quick=Alt+K mode=1",1,true))
idle()
for _,fn in pairs(regs) do
    fn()
    assert(lines[#lines]:find("请先进入单人世界",1,true))
end
original("PASS: standalone boot, two modified shortcuts and no-world guard")
