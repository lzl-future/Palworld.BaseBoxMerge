-- Single-player only. Send one native chest move and check both endpoints
-- before considering the next. No count setters, fallback spawns or retries.
local R=require("bbm_world")
local Read=require("bbm_read")
local Exec={}
local function check(ok,msg) if not ok then error(msg,0) end return ok end
local function valid(obj) return obj and obj:IsValid() end
local Rules=require("bbm_rules")
local allowed=Rules.accepts
local function permitted(ctx)
    check(ctx.pc:IsLocalController() and valid(ctx.world.AuthorityGameMode) and
        ctx.util:IsMultiplayer(ctx.pc)==false,"仅限单人世界。")
end
local function legal(snapshot,op)
    local a,b=snapshot.boxes[op.from],snapshot.boxes[op.to]
    check(a and b and a.id==op.fromId and b.id==op.toId and
        (a.id~=b.id or op.source~=op.dest),"来源与目标无效。")
    check(math.type(op.n)=="integer" and op.n>0 and op.n<=op.fromCount and
        op.fromCount<=op.cap and op.toCount>=0 and op.toCount+op.n<=op.cap and
        op.cap>1 and op.cap<=2147483647,"数量或堆叠上限异常。")
    if op.merge then
        check(op.toCount>0 and ((a==b and b.general) or (allowed(a,op) and allowed(b,op) and Rules.rank(b)<=Rules.rank(a))),
            "不允许在这些箱子间合并。")
    else
        check(a~=b and allowed(b,op) and (not allowed(a,op) or Rules.rank(b)<Rules.rank(a)),
            "目标不符合 V 规则或专精优先顺序。")
    end
end
local function reflected()
    local fields={}
    local t=StaticFindObject("/Script/Pal.PalItemSlotIdAndNum")
    check(valid(t),"没有找到游戏物品格数量结构。")
    t:ForEachProperty(function(p)
        local name=p:GetFName():ToString()
        fields[name:lower()]=name
    end)
    check(fields.slotid and fields.num,"游戏物品格参数不兼容。")
    return fields
end
local function send(ctx,job,op,pair)
    local sender=ctx.util:GetNetworkTransmitter(ctx.pc):GetItem()
    check(valid(sender),"当前物品组件不可用。")
    local k=StaticFindObject("/Script/Engine.Default__KismetGuidLibrary")
    check(valid(k),"无法生成本次搬运请求编号。")
    local request=k:NewGuid()
    local id=R.guid(request)
    check(id and not job.ids[id],"搬运请求编号无效。")
    job.ids[id]=true
    local row={[job.fields.slotid]=pair.source,[job.fields.num]=op.n}
    sender:RequestMove_ToServer(request,pair.dest,{row})
end
function Exec.begin(ctx,snapshot,plan)
    permitted(ctx)
    check(snapshot and plan and #plan.moves>0,"没有可执行的搬运。")
    for _,move in ipairs(plan.moves) do legal(snapshot,move) end
    Read.validate(ctx,snapshot,plan.moves)
    return {snap=snapshot,moves=plan.moves,fields=reflected(),ids={},done=0,units=0,sent=0}
end
-- Return true when finished, false while a move is still being checked.
function Exec.advance(job,ctx,now)
    if job.finished then return true end
    permitted(ctx)
    if job.stop and not job.waiting then job.finished=true return true end
    local op=job.moves[job.done+1]
    check(op,"计划已失效。")
    legal(job.snap,op)
    local pair=Read.pair(ctx,job.snap,op)
    if not job.waiting then
        check(pair.n==op.fromCount and pair.k==op.toCount,"物品数量已变化，请重新预览。")
        job.waiting=true
        job.deadline=now+4
        job.sent=job.sent+1
        send(ctx,job,op,pair)
        return false
    end
    if pair.n==op.fromCount-op.n and pair.k==op.toCount+op.n then
        job.waiting=false
        job.done,job.units=job.done+1,job.units+op.n
        if job.stop or job.done==#job.moves then job.finished=true return true end
    else
        check(pair.n==op.fromCount and pair.k==op.toCount,"物品变动与计划不符，已停止。")
        check(now<job.deadline,"游戏未确认搬运，已停止，未重发。")
    end
    return false
end
return Exec
