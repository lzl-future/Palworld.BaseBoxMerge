-- Base Box Merge. A local single-player tool with no startup inventory actions.
local World=require("bbm_world")
local Keys=require("bbm_keys")
local Controller=require("bbm_controller")
local View=require("bbm_view")
local defaults=require("bbm_config")
local function log(t) print("[BaseBoxMerge] "..tostring(t).."\n") end
local stock=require("bbm_visibility").new(log)
local HUD="/Game/Pal/Blueprint/UI/BP_PalHUD_InGame.BP_PalHUD_InGame_C:ReceiveDrawHUD"
local s,keys,hook,font,pc,session,widgets,layout,pointed
local frames,last,idle,captured,bound=0,0,0,false,false
local handle
local function nextFrame(fn)
    if ExecuteInGameThreadAfterFrames then ExecuteInGameThreadAfterFrames(1,fn) else ExecuteInGameThread(fn) end
end
local function close(reason)
    if not s then return end
    s.close()
    pointed=nil
    stock.release()
    if captured and World.valid(pc) then
        pcall(function() if World.valid(widgets) then widgets:SetInputMode_GameOnly(pc,true) end end)
        pcall(function() pc.bShowMouseCursor=false end)
    end
    captured,pc,layout,widgets=false,nil,nil,nil
    log("closed "..reason)
end
local function dispatch(action)
    ExecuteInGameThread(function()
        local ok,why=pcall(handle,action)
        if not ok then
            if captured or s.open then close("input") end
            log("input "..tostring(why))
        end
    end)
end
local function bindControls()
    if bound then return end
    bound=true
    for name,action in pairs({ESCAPE="escape",LEFT_MOUSE_BUTTON="mouse",LEFT_ARROW="left",RIGHT_ARROW="right",
        UP_ARROW="up",DOWN_ARROW="down",PAGE_UP="previous",PAGE_DOWN="next"}) do
        RegisterKeyBind(Key[name],function() if s and s.open then dispatch(action) end end)
    end
end
local function visible()
    return s and (s.open or s.job or (s.result and os.time()<s.noticeUntil))
end
local function unwrap(x) return type(x)=="number" and x or x:get() end
local function draw(context,sx,sy)
    local hud=unwrap(context)
    if not World.valid(hud) or not World.valid(hud.Canvas) or not World.valid(font) then return end
    local w,h=tonumber(unwrap(sx)),tonumber(unwrap(sy))
    if not w or w<1 or not h or h<1 then return end
    local x,y
    if s.open and captured and World.valid(pc) and World.valid(layout) then
        local pos=layout:GetMousePositionOnViewport(pc)
        local scale=layout:GetViewportScale(pc)
        x,y=pos.X*scale,pos.Y*scale
    end
    pointed=View.draw(hud.Canvas,font,w,h,s,x,y)
    if s.open then
        frames=frames+1
        if frames==1 then log("panel drawn "..w.."x"..h) end
    end
end
local function attach(ctx)
    font=World.get("/Game/Pal/Font/Ft_PalDefaultFont.Ft_PalDefaultFont") or World.get("/Engine/EngineFonts/Roboto.Roboto")
    if not font then error("游戏字体还未加载。",0) end
    local fn=World.get(HUD)
    if not fn then error("游戏 HUD 还未加载。",0) end
    session=ctx.id
    if hook and hook.id==fn:GetAddress() and World.valid(hook.fn) then return end
    if hook and World.valid(hook.fn) then pcall(UnregisterHook,HUD,hook.pre,hook.post) end
    local own={id=fn:GetAddress(),fn=fn}
    own.pre,own.post=RegisterHook(HUD,function(c,x,y)
        if not visible() or hook~=own or own.broken then return end
        local ok,why=pcall(draw,c,x,y)
        if not ok then
            own.broken=true
            log("draw "..tostring(why))
            ExecuteInGameThread(function() close("draw") own.broken=false end)
        end
    end)
    hook=own
end
local function panel(ctx)
    if not World.free(ctx) then log("open ignored while another menu is active") return end
    attach(ctx)
    bindControls()
    widgets=World.get("/Script/UMG.Default__WidgetBlueprintLibrary")
    layout=World.get("/Script/UMG.Default__WidgetLayoutLibrary")
    if not widgets or not layout then error("UMG input is unavailable") end
    pc=ctx.pc
    frames,last,idle=0,0,0
    s.open=true
    if not s.job then s.refresh(ctx) end
    widgets:SetInputMode_UIOnlyEx(pc,nil,0,true)
    captured=true
    pc.bShowMouseCursor=true
    stock.acquire(ctx)
    log("open")
end
handle=function(action)
    if action=="panel" and s.open then close("hotkey") return end
    if action=="escape" and s.open and not s.edit then close("Esc") return end
    if action~="panel" and action~="quick" and not s.open then return end
    local ctx=World.context()
    if s.open and ctx.id~=session then close("world") return end
    if action=="panel" then panel(ctx) return end
    if action=="quick" then
        if s.edit or s.job then return end
        if not s.open then
            if not World.free(ctx) then log("quick ignored while another menu is active") return end
            attach(ctx)
        end
        s.quick(ctx)
        return
    end
    if action=="mouse" then
        local hit=pointed
        pointed=nil
        if not hit then return end
        if hit.key=="close" then close("button") return end
        s.input(ctx,hit.key,hit.n)
    elseif action=="escape" then s.input(ctx,"cancel")
    elseif not s.edit then
        if action=="up" or action=="down" then s.input(ctx,"mode",(s.mode-1+(action=="down" and 1 or -1))%3+1)
        elseif action=="left" or action=="right" then s.input(ctx,"tab",(s.tab-1+(action=="right" and 1 or -1))%3+1)
        elseif action=="previous" or action=="next" then s.input(ctx,"page",s.page+(action=="next" and 1 or -1)) end
    end
end
keys=Keys.new(defaults,dispatch,log)
s=Controller.new(World,log,keys,nextFrame)
LoopInGameThreadWithDelay(450,function()
    if not s.open then stock.release() return end
    local ok,ctx=pcall(World.context)
    if not ok or ctx.id~=session or stock.changed(ctx) then close("world") return end
    idle=frames==last and idle+1 or 0
    last=frames
    if idle>=4 then close("HUD unavailable") end
end)
log("ready 1.0.0 | github.com/lzl-future | panel="..keys.panel.." quick="..keys.quick.." mode="..keys.mode)
