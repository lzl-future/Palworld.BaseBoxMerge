-- One controller for the independent panel and the no-menu shortcut.
local Read=require("bbm_read")
local Plan=require("bbm_plan")
local Exec=require("bbm_execute")
local Keys=require("bbm_keys")
local Controller={}
local function message(err)
    local t=tostring(err)
    if t:find("%.lua:") or not t:find("[\128-\255]") then return "读取或搬运失败，请查看 UE4SS 日志。" end
    return t
end
function Controller.new(world,log,keys,defer)
    local s={mode=Plan.labels[keys.mode] and keys.mode or 1,tab=1,page=1,open=false,
        keys=keys,noticeUntil=0}
    local function info(text,warn)
        s.result,s.warning,s.noticeUntil=text,warn,os.time()+5
    end
    function s.notice(text,warn) info(text,warn) end
    function s.list()
        if not s.plan then return {} end
        return s.tab==1 and s.plan.moves or s.tab==2 and s.plan.pending or s.snapshot.boxes
    end
    local function compute()
        s.page,s.tab=1,1
        s.plan=Plan.make(s.snapshot,s.mode)
        if #s.plan.moves==0 then s.tab=#s.plan.pending>0 and 2 or 3 end
    end
    function s.refresh(ctx)
        if s.job then return end
        s.snapshot,s.plan,s.problem,s.result,s.warning=nil,nil,nil,nil,nil
        s.page,s.tab=1,1
        local ok,err=pcall(function()
            s.snapshot=Read.snapshot(ctx)
            compute()
        end)
        if not ok then
            s.snapshot,s.plan,s.problem=nil,nil,message(err)
            info(s.problem,true)
            log("scan stopped "..tostring(err))
            return
        end
        local n=0
        for _,v in ipairs(s.plan.moves) do if v.toCount>0 then n=n+1 end end
        log(("scan boxes=%d general=%d actions=%d merge=%d held=%d skipped=%d fixed=%d promoted=%d"):format(
            #s.snapshot.boxes,s.plan.general,#s.plan.moves,n,#s.plan.pending,s.snapshot.skipped,s.plan.fixed,s.plan.promoted))
        return true
    end
    local function finish(job,ctx,err)
        if s.job~=job then return end
        s.job=nil
        log(("end sent=%d verified=%d total=%d stopped=%s error=%s"):format(
            job.sent,job.done,#job.moves,tostring(job.stop==true),tostring(err or "none")))
        if ctx and ctx.id==job.snap.session and s.open then s.refresh(ctx)
        else s.plan,s.snapshot=nil,nil end
        if err then info(("已核对 %d/%d 笔。"):format(job.done,#job.moves)..message(err),true)
        elseif job.stop and job.done<#job.moves then info(("已停止。已完成 %d/%d 笔。"):format(job.done,#job.moves),true)
        else info(("整理完成  ·  %d 笔，共搬运 %d 件"):format(job.done,job.units),false) end
    end
    local function start(ctx,source)
        if s.job then return end
        if not s.plan or #s.plan.moves==0 then
            if s.problem then info(s.problem,true)
            elseif not s.plan or #s.plan.boxes==0 then info("当前基地没有可整理的普通箱。",true)
            elseif #s.plan.pending>0 then info("无可搬运物品，检查专用箱的 V 分类和余量。",true)
            else info("已整理好，无需搬运。",false) end
            return
        end
        local ok,job=pcall(Exec.begin,ctx,s.snapshot,s.plan)
        if not ok then
            log("refused "..tostring(job))
            if s.open then s.refresh(ctx) end
            info(message(job),true)
            return
        end
        s.job,s.result,s.warning=job,nil,nil
        log(("start via=%s mode=%d actions=%d"):format(source,s.mode,#job.moves))
        local function tick()
            if s.job~=job then return end
            local live
            local pass,done=pcall(function()
                live=world.context()
                if not s.open and not world.free(live) then job.stop=true end
                local verified=job.done
                local finished=Exec.advance(job,live,os.time())
                if verified~=job.done then log("verified "..job.done.."/"..#job.moves) end
                if not finished then defer(tick) end
                return finished
            end)
            if not pass then finish(job,live,done)
            elseif done then finish(job,live) end
        end
        tick()
    end
    function s.quick(ctx)
        if s.job or s.edit then return end
        if not s.open then
            if not world.free(ctx) then info("请先关闭背包、终端或其他菜单。",true) return end
            if not s.refresh(ctx) then return end
        end
        start(ctx,"hotkey")
    end
    function s.close()
        if s.job then s.job.stop=true end
        s.open,s.edit=false,nil
        s.snapshot,s.plan,s.result,s.problem=nil,nil,nil,nil
        s.noticeUntil=0
    end
    local function editKey(key,n)
        local d=s.edit
        local k=s.keys
        local mod,letter=Keys.parse(d[d.field])
        d.message=nil
        if key=="field" then d.field=n
        elseif key=="modifier" then d[d.field]=n.."+"..(letter or "K")
        elseif key=="letter" then d[d.field]=(mod or "Alt").."+"..n
        elseif key=="disableQuick" then
            d.quick=d.quick=="Off" and k.defaults.quick or "Off"
        elseif key=="defaults" then d.panel,d.quick=k.defaults.panel,k.defaults.quick
        elseif key=="cancel" then s.edit=nil
        elseif key=="save" then
            local ok,msg=k.save(d.panel,d.quick)
            if ok then s.edit=nil info(msg,false) else d.message=msg end
        end
    end
    function s.input(ctx,key,n)
        if not s.open then return end
        if s.job then
            if key=="stop" then s.job.stop=true end
            return
        end
        if s.edit then return editKey(key,n) end
        if key=="settings" then
            s.edit={field="panel",panel=keys.panel,quick=keys.quick}
        elseif key=="execute" then start(ctx,"panel")
        elseif key=="scan" then s.refresh(ctx)
        elseif key=="mode" and Plan.labels[n] then
            s.mode=n
            s.result,s.warning=nil,nil
            if s.snapshot then compute() end
            keys.mode=n
            if not keys.persist() then info("本次设置已生效，无法保存到本机。",true) end
            log("mode="..n)
        elseif key=="tab" and n>=1 and n<=3 then s.tab,s.page=n,1
        elseif key=="page" then s.page=math.max(1,math.min(math.ceil(#s.list()/7),n)) end
    end
    return s
end
return Controller
