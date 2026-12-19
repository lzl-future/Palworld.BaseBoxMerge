-- Pure planner. Input consists of primitive snapshots. This file cannot call the game.
local M={labels={"按容量比例","大箱优先","小箱优先"}}
local min,max=math.min,math.max
local Rules=require("bbm_rules")
local accepts=Rules.accepts
local function number(x) return math.type(x)=="integer" and x>0 and x<=2147483647 end
local function copy(books)
    local result,seen,caps,kinds={}, {}, {},{}
    for _,b in ipairs(books) do
        assert(type(b.id)=="string" and b.id~="" and not seen[b.id],"箱子重复")
        assert(number(b.size) and b.size<=4096 and type(b.general)=="boolean" and type(b.allow)=="table","箱子信息不全")
        seen[b.id]=true
        local c={id=b.id,name=b.name,size=b.size,allow=b.allow,items=b.items,general=b.general,slots={},empty=0}
        c.rank=Rules.rank(c)
        for i=1,b.size do
            local s=b.slots[i]
            if s==false then c.empty=c.empty+1 c.slots[i]=false
            elseif s and s.fixed then c.slots[i]={fixed=true}
            else
                assert(s and type(s.id)=="string" and s.id~="" and number(s.n) and number(s.cap) and s.n<=s.cap and s.category,"物品信息不全")
                assert(not caps[s.id] or caps[s.id]==s.cap,"同类物品的堆叠上限不一致")
                assert(not kinds[s.id] or kinds[s.id]==s.category,"同物品的分类不一致")
                caps[s.id],kinds[s.id]=s.cap,s.category
                c.slots[i]={id=s.id,n=s.n,cap=s.cap,label=s.label,category=s.category}
            end
        end
        result[#result+1]=c
    end
    table.sort(result,function(a,b) return a.id<b.id end)
    for i,b in ipairs(result) do b.index=i end
    return result
end
local function target(b,item)
    local held,gap=0,0
    for _,s in ipairs(b.slots) do
        if s and not s.fixed and s.id==item.id then
            held=held+s.n
            gap=gap+max(0,min(s.cap,item.cap)-s.n)
        end
    end
    return {box=b,held=held,gap=gap,free=gap+b.empty*item.cap,take=0}
end
-- Fill compatible stacks before opening slots. In proportional mode, place
-- whole stacks using capacity-weighted shares. A final remainder uses one
-- slot; it is never split into extra fragments purely to meet a ratio.
local function allocate(list,demand,mode,cap,compact)
    table.sort(list,function(a,b)
        if mode~=1 and a.box.size~=b.box.size then
            if mode==3 then return a.box.size<b.box.size end
            return a.box.size>b.box.size
        end
        if a.held~=b.held then return a.held>b.held end
        if a.box.size~=b.box.size then return a.box.size>b.box.size end
        return a.box.index<b.box.index
    end)
    for _,v in ipairs(list) do
        v.take=min(demand,v.gap)
        demand=demand-v.take
    end
    if mode~=1 or compact then
        for _,v in ipairs(list) do
            local n=min(demand,v.free-v.take)
            v.take,demand=v.take+n,demand-n
        end
        return
    end
    -- Weighted smallest next load. Iterations are bounded by empty slots,
    -- independent of the number of units in a stack.
    while demand>0 do
        local n=min(demand,cap)
        local pick,best
        for _,v in ipairs(list) do
            if v.free>v.take then
                local load=(v.held+v.take+n*.5)/v.box.size
                if not pick or load<best then pick,best=v,load end
            end
        end
        if not pick then break end
        assert(pick.free-pick.take>=n)
        pick.take,demand=pick.take+n,demand-n
    end
end
local function nextSlot(b,s)
    local empty
    for i,t in ipairs(b.slots) do
        if not t then empty=empty or i
        elseif not t.fixed and t.id==s.id and t.n<t.cap then return i end
    end
    return empty
end
-- Record one legal, replayable slot-to-slot change in the private snapshot.
local function step(plan,b,i,to,j,n,merge)
    local s,t=b.slots[i],to.slots[j]
    assert(s and t and s~=t and s.id==t.id and s.category==t.category and s.cap==t.cap)
    local localDeposit=merge and b==to and b.general
    assert(n>0 and n<=s.n and t.n+n<=t.cap and (localDeposit or accepts(to,s)))
    local promote=b~=to and accepts(b,s) and to.rank<b.rank
    if merge then
        assert((localDeposit or (accepts(b,s) and to.rank<=b.rank)) and t.n>0)
        plan.merged=plan.merged+n
    else
        assert(b~=to and (not accepts(b,s) or promote))
        if b.general then plan.fromGeneral=plan.fromGeneral+n end
    end
    if promote then plan.promoted=plan.promoted+n end
    plan.moves[#plan.moves+1]={promote=promote,from=b.index,source=i,to=to.index,dest=j,id=s.id,label=s.label or s.id,n=n,
        fromCount=s.n,toCount=t.n,merge=merge,cap=s.cap,category=s.category,fromId=b.id,toId=to.id}
    plan.units=plan.units+n
    t.n,s.n=t.n+n,s.n-n
    if s.n==0 then b.slots[i]=false b.empty=b.empty+1 end
end
local function transfer(plan,src,to,n)
    local b,i=src.box,src.slot
    local s=b.slots[i]
    assert(b~=to and accepts(to,s) and (not accepts(b,s) or to.rank<b.rank) and n<=s.n)
    while n>0 do
        local j=assert(nextSlot(to,s),"目标箱没有可用格")
        local t=to.slots[j]
        if not t then
            t={id=s.id,label=s.label,n=0,cap=s.cap,category=s.category}
            to.slots[j]=t
            to.empty=to.empty-1
        end
        local delta=min(n,t.cap-t.n)
        step(plan,b,i,to,j,delta,accepts(b,s) and t.n>0)
        n=n-delta
    end
end
-- Only release slots in boxes which accept the blocked material. Never start
-- a merge without room for the entire donor. Prefer an in-box merge, then
-- the smallest eligible donor. No temporary empty slot or item swap required.
local function freeSlots(out,g,missing,mode,rank)
    local needed=(missing+g.sample.cap-1)//g.sample.cap
    local candidates,partial={},{}
    for _,b in ipairs(out.boxes) do
        if b.rank==rank then
            local relevant=accepts(b,g.sample)
            for i,s in ipairs(b.slots) do
                if s and not s.fixed and s.id~=g.id and s.n<s.cap and accepts(b,s) then
                    local t=partial[s.id]
                    if not t then t={slots={},gap=0,localGap={}} partial[s.id]=t end
                    local gap=s.cap-s.n
                    t.localGap[b]=(t.localGap[b] or 0)+gap
                    t.gap=t.gap+gap
                    local entry={box=b,i=i,n=s.n,group=t}
                    t.slots[#t.slots+1]=entry
                    if relevant then candidates[#candidates+1]=entry end
                end
            end
        end
    end
    table.sort(candidates,function(a,b)
        if a.n~=b.n then return a.n<b.n end
        if a.box.size~=b.box.size then
            if mode==3 then return a.box.size<b.box.size end
            return a.box.size>b.box.size
        end
        if a.box.index~=b.box.index then return a.box.index<b.box.index end
        return a.i<b.i
    end)
    local start=needed
    for scope=1,2 do
        for _,src in ipairs(candidates) do
            if needed==0 then return true end
            local b,t=src.box,src.group
            local s=b.slots[src.i]
            if s and s.n<s.cap and t.gap>=s.cap and (scope==2 or t.localGap[b]>=s.cap) then
                local cap=s.cap
                t.localGap[b]=t.localGap[b]-(cap-s.n)
                for pass=1,scope do
                    for _,dst in ipairs(t.slots) do
                        local d=dst.box.slots[dst.i]
                        if d and s~=d and d.n<cap and (pass==1)==(b==dst.box) then
                            local n=min(s.n,cap-d.n)
                            step(out,b,src.i,dst.box,dst.i,n,true)
                            t.localGap[dst.box]=t.localGap[dst.box]-n
                            if s.n==0 then break end
                        end
                    end
                    if s.n==0 then break end
                end
                assert(s.n==0,"无法完整合并同种物品")
                t.gap=t.gap-cap
                needed=needed-1
            end
        end
    end
    return needed<start
end
-- Pack the remaining legal, compatible stocks even when the deposit is empty.
-- Keep each deposit separate. Remainders can share a slot in the original
-- chest, but never move to another general-purpose chest.
local function mergeRest(out,mode)
    local groups,byId={},{}
    for _,b in ipairs(out.boxes) do
        local pool=b.general and {} or byId
        for i,s in ipairs(b.slots) do
            if s and not s.fixed and s.n<s.cap and (b.general or accepts(b,s)) then
                local g=pool[s.id]
                if not g then g={} pool[s.id]=g groups[#groups+1]=g end
                g[#g+1]={box=b,i=i,s=s}
            end
        end
    end
    for _,g in ipairs(groups) do
        table.sort(g,function(a,b)
            if a.box.rank~=b.box.rank then return a.box.rank<b.box.rank end
            if mode~=1 and a.box.size~=b.box.size then
                if mode==3 then return a.box.size<b.box.size end
                return a.box.size>b.box.size
            end
            if a.s.n~=b.s.n then return a.s.n>b.s.n end
            if a.box.index~=b.box.index then return a.box.index<b.box.index end
            return a.i<b.i
        end)
        local lo,hi=1,#g
        while lo<hi do
            local dest,src=g[lo],g[hi]
            local n=min(src.s.n,dest.s.cap-dest.s.n)
            step(out,src.box,src.i,dest.box,dest.i,n,true)
            if src.s.n==0 then hi=hi-1 end
            if dest.s.n==dest.s.cap then lo=lo+1 end
        end
    end
end
-- A slot can be selected as a source only when it is unclassified,
-- disallowed, or strictly broader than the destination tier. Rebuild this
-- list for each tier, since earlier moves may have consumed a stack.
local function distribute(out,g,tier,mode,compact)
    local sources,demand={},0
    for _,b in ipairs(out.boxes) do
        local correct=accepts(b,g.sample)
        if not correct or b.rank>tier.rank then
            for i,s in ipairs(b.slots) do
                if s and s.id==g.id then
                    local priority=b.general and 1 or not correct and 2 or 3
                    sources[#sources+1]={box=b,slot=i,priority=priority,n=s.n}
                    demand=demand+s.n
                end
            end
        end
    end
    if demand==0 then return end
    table.sort(sources,function(a,b)
        if a.priority~=b.priority then return a.priority<b.priority end
        if a.box.rank~=b.box.rank then return a.box.rank>b.box.rank end
        if a.n~=b.n then return a.n<b.n end
        if a.box.id~=b.box.id then return a.box.id<b.box.id end
        return a.slot<b.slot
    end)
    local candidates,room={},0
    for i,b in ipairs(tier.boxes) do
        local t=target(b,g.sample)
        candidates[i],room=t,room+t.free
    end
    if room<demand and freeSlots(out,g,demand-room,mode,tier.rank) then
        for i,b in ipairs(tier.boxes) do candidates[i]=target(b,g.sample) end
    end
    allocate(candidates,demand,mode,g.sample.cap,compact)
    local idx=1
    for _,dst in ipairs(candidates) do
        while dst.take>0 do
            local src=sources[idx]
            local s=src.box.slots[src.slot]
            assert(s and s.id==g.id,"来源物品不一致")
            local n=min(dst.take,s.n)
            transfer(out,src,dst.box,n)
            dst.take=dst.take-n
            if s.n==0 then idx=idx+1 end
        end
    end
end
local function plan(snapshot,mode,compact)
    assert(M.labels[mode],"分配方式无效")
    local boxes=copy(snapshot.boxes)
    local out={boxes=boxes,moves={},pending={},units=0,fromGeneral=0,promoted=0,merged=0,general=0,fixed=0,remaining=0,mode=mode}
    local groups,map={},{}
    for _,b in ipairs(boxes) do
        if b.general then out.general=out.general+1 end
        for _,s in ipairs(b.slots) do
            if s and s.fixed then out.fixed=out.fixed+1
            elseif s then
                local g=map[s.id]
                if not g then
                    g={id=s.id,sample=s,tiers={},targets=0,deposit=false}
                    local byRank={}
                    for _,to in ipairs(boxes) do
                        if accepts(to,s) then
                            local t=byRank[to.rank]
                            if not t then t={rank=to.rank,boxes={}} byRank[to.rank]=t g.tiers[#g.tiers+1]=t end
                            t.boxes[#t.boxes+1]=to
                            g.targets=g.targets+1
                        end
                    end
                    table.sort(g.tiers,function(a,b) return a.rank<b.rank end)
                    map[s.id]=g
                    groups[#groups+1]=g
                end
                if b.general then g.deposit=true end
            end
        end
    end
    table.sort(groups,function(a,b)
        if a.deposit~=b.deposit then return a.deposit end
        if a.targets~=b.targets then return a.targets<b.targets end
        return a.id<b.id
    end)
    -- Unblocking a narrow box may release space for another item. Never
    -- swap or stage through a catch-all chest. All tiers finish in order.
    for _=1,#boxes+1 do
        local before=out.units
        for _,g in ipairs(groups) do
            for _,tier in ipairs(g.tiers) do distribute(out,g,tier,mode,compact) end
        end
        if before==out.units then break end
    end
    mergeRest(out,mode)
    for _,b in ipairs(boxes) do
        for i,s in ipairs(b.slots) do
            if s and not s.fixed and not accepts(b,s) then
                local possible=map[s.id].targets>0
                if possible then out.crowded=true end
                out.remaining=out.remaining+s.n
                out.pending[#out.pending+1]={from=b.index,source=i,n=s.n,label=s.label or s.id,
                    reason=possible and "可用空间不足" or "没有匹配的专用箱"}
            end
        end
    end
    return out
end
-- For crowded proportional plans, try concentrating new stacks in fewer
-- boxes. Keep that result only if it clears more inventory or saves work.
function M.make(snapshot,mode)
    local r=plan(snapshot,mode,false)
    if (r.crowded or r.merged>0) and mode==1 then
        local alt=plan(snapshot,mode,true)
        if alt.fromGeneral>r.fromGeneral or (alt.fromGeneral==r.fromGeneral and
            (alt.remaining<r.remaining or (alt.remaining==r.remaining and alt.merged<r.merged))) then
            return alt
        end
    end
    return r
end
return M
