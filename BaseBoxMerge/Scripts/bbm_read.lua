-- Read-only bridge for the optional chest planner. No inventory, filter or save writes.
local R=require("bbm_world")
local Read={}
local function check(x,msg) if not x then error(msg,0) end return x end
local function valid(x) return x and x:IsValid() end
local function unwrap(x)
    if type(x)=="number" or type(x)=="string" then return x end
    if x.get then return x:get() end
    return x
end
local function name(x)
    x=unwrap(x)
    return type(x)=="string" and x or x:ToString()
end
local function set(a,fn)
    local t={}
    check(a~=nil,"无法读取筛选列表。")
    local count=0
    local function add(v)
        local k=fn(v)
        check(k~=nil and k~="" and k~="None","未识别的筛选值。")
        t[k]=true
        count=count+1
    end
    if type(a)=="table" and not a.ForEach then
        for k,v in pairs(a) do
            check(type(k)=="number","列表格式不正确。")
            add(v)
        end
    else
        a:ForEach(function(i,v) add(v==nil and i or v) end)
        if type(a)~="table" then check(count==#a,"筛选列表未读完。") end
    end
    return t
end
local function number(x) return assert(tonumber(unwrap(x))) end
local function enum(which)
    local t={}
    StaticFindObject("/Script/Pal."..which):ForEachName(function(k,v)
        t[v]=name(k):gsub("^.*::","")
    end)
    return t
end
local function rules(ctx)
    local out={}
    ctx.util:GetGameSetting(ctx.pc).ItemFilterPreference.PreferenceMap:ForEach(function(k,v)
        local f=v:get()
        out[name(k)]={a=set(f.TypeA,number),b=set(f.TypeB,number),except=set(f.TypeB_Except,number)}
    end)
    check(next(out),"游戏未提供 V 键分类表。")
    return out
end
function Read.match(all,a,b)
    local key
    for id,f in pairs(all) do
        -- 1.1 provides A=Material for wood, stone, ore, etc. B narrows A.
        if (next(f.a) or next(f.b)) and (not next(f.a) or f.a[a]) and
            (not next(f.b) or f.b[b]) and not f.except[b] then
            if key then return nil end -- ambiguity stays put
            key=id
        end
    end
    return key
end
local function current(ctx)
    local pawn=ctx.pc:GetDefaultPlayerCharacter()
    local camp=ctx.util:GetBaseCampManager(ctx.pc):GetInRangedBaseCamp(pawn:K2_GetActorLocation(),0)
    check(valid(camp),"请站到自家基地终端附近再试。")
    local group=R.guild(ctx)
    check(group and R.guid(camp.GroupIdBelongTo)==group,"只能读取自己公会的基地。")
    return check(R.guid(camp.ID),"基地还没有加载完成。")
end
local function registry(campId)
    local index={}
    for _,m in ipairs(FindAllOf("PalBaseCampModuleItemStorage") or {}) do
        if valid(m) and R.guid(m.OwnerBaseCampId)==campId then
            m.ContainerInfos:ForEach(function(_,e)
                local data=e:get()
                local id=R.guid(data.OwnerMapObjectConcreteModelInstanceId)
                if id then index[id]=data.Type end
            end)
        end
    end
    return index
end
local function text(ctx,id)
    local out={}
    StaticFindObject("/Script/Pal.Default__PalUIUtility"):GetItemName(ctx.pc,FName(id),out)
    return name(out.outName or out.OutName)
end
local function readStack(ctx,slot,all,types)
    if slot:IsEmpty() then return false end
    local keep={fixed=true}
    local sid=slot.ItemId or slot:GetItemId()
    local id=name(sid.StaticId)
    if id=="None" or id=="" or R.guid(sid.DynamicId.LocalIdInCreatedWorld) then return keep end
    local data={}
    if not slot:TryGetStaticItemData(data) or not valid(data.OutStaticItemData) then return keep end
    local d=data.OutStaticItemData
    local a,b=d.TypeA,d.TypeB
    local typeA,typeB=types.a[a],types.b[b]
    if not typeA or not typeB or typeA=="None" or typeA=="Essential" or typeA=="Food" or
        typeA=="MonsterEquipWeapon" or typeB:match("^Essential") or typeB=="MaterialPalEgg" or typeB=="Money" or
        typeB=="MonsterEquipWeapon" or typeB:match("^Food") then return keep end
    local n,cap=slot:GetStackCount(),slot:GetMaxStack()
    if not n or not cap or cap<2 or n<1 or n>cap or cap>2147483647 or d:HasDynamicItemClass() then return keep end
    if slot.CorruptionProgressValue and slot.CorruptionProgressValue>0 then return keep end
    local category=Read.match(all,a,b)
    if not category then return keep end
    local label=types.labels[id]
    if not label then
        local ok,value=pcall(text,ctx,id)
        label=ok and value~="" and value~="None" and value or id
        types.labels[id]=label
    end
    return {id=id,n=n,cap=cap,label=label,category=category}
end
local filters={
    Weapon="武器",Armor="防具",Accessory="饰品",Glider="滑翔伞",PalSphere="帕鲁球",Ammo="弹药",
    Food="食材",Meal="料理",Wood="木材",Stone="石材",Monster="帕鲁素材",Ore="矿石",Palegg="帕鲁蛋",
    Proccessing="加工材料",Ingot="金属锭",MaterialOther="其他材料",Blueprint="设计图",
    WazaMachine="技能果实",ComsumeUpgrade="强化道具",ConsumeOther="其他消耗品",Essential="重要物品"}
local function same(a,b)
    for k in pairs(a) do if not b[k] then return false end end
    for k in pairs(b) do if not a[k] then return false end end
    return true
end
local function safe(f)
    local ok,result=pcall(f)
    if ok then return result end
end
local function settings(c)
    local t=safe(function() return c.FilterSettings end) or safe(function() return c:GetFilterSettings() end)
    check(t,"未读取到箱子的筛选设置。")
    local mode=safe(function() return t.ActiveMode end)
    if mode==nil then mode=safe(function() return t.Mode end) end
    return t,mode
end
function Read.filter(c,all,modes)
    local t,mode=settings(c)
    local active=modes[mode]
    if active=="Individual" then
        local items=set(t.IndividualAllowedItemStaticIds,name)
        local n=0
        for _ in pairs(items) do n=n+1 end
        return {allow={},items=items,general=false,filterLabel="单品 · "..n.." 种"}
    end
    check(active=="Category","无法确认箱子当前的筛选方式。")
    local blocked=set(t.CategoryFilterPreference.FilterOffList,name)
    local other=safe(function() return set(c:GetFilterOffList(),name) end)
        or safe(function() return set(c:GetFilterPreference().FilterOffList,name) end)
    check(other and same(blocked,other),"箱子的分类读取不一致。")
    for k in pairs(blocked) do check(all[k],"发现未知的箱子分类。") end
    local b={general=not next(blocked),allow={}}
    local n,first=0,nil
    for k in pairs(all) do
        if not blocked[k] then b.allow[k]=true n=n+1 first=k end
    end
    b.filterLabel=n==0 and "全部禁用" or n==1 and (filters[first] or first) or n.." 类"
    return b
end
local function openBox(model,index,all,types)
    local kind=model:TryGetMapObjectId():ToString():lower()
    local cls=name(model:GetClass():GetFName()):lower()
    for _,word in ipairs({"refriger","cool","icebox","fridge","food","feed","guild","shared","supply","medical","medicine","death","treasure","display","market","booth","corruption"}) do
        if kind:find(word,1,true) or cls:find(word,1,true) then return end
    end
    local reg=index[R.guid(model:GetInstanceId())]
    if reg~=0 then return nil,"unregistered" end
    if model:IsLockedPrivate()~=false then return nil,"locked" end
    local lock=model:GetPasswordLockModule()
    if valid(lock) and lock:GetLockState()~=1 then return nil,"locked" end
    local module=model:GetItemContainerModule()
    if not valid(module) or module.UsageType~=1 then return nil,"usage" end
    local c=module:GetContainer()
    if not valid(c) or c.OperationRestrictType~=0 or c.bIsGuildChestContainer==true then return nil,"restricted" end
    local id=R.guid(c:GetId().ID)
    local size=c:Num()
    if not id or size<1 or size>4096 then return end
    local ok,b=pcall(Read.filter,c,all,types.modes)
    if not ok then return nil,"filter" end
    b.id,b.size,b.empty,b.slots=id,size,0,{}
    b.owner,b.kind=R.guid(model:GetInstanceId()),kind
    return b,c
end
local function readBox(ctx,model,index,all,types)
    local b,c=openBox(model,index,all,types)
    if not b then return nil,c end
    local size,id=b.size,b.id
    pcall(function()
        local s=model:TryGetItemContainerOverrideName():ToString()
        if s~="" and s~="None" then b.name=s end
    end)
    for i=0,size-1 do
        local slot=c:Get(i)
        if not valid(slot) then return end
        local slotId=slot:GetSlotId()
        if slotId.SlotIndex~=i or R.guid(slotId.ContainerId.ID)~=id then return nil,"slot" end
        local ok,item=pcall(readStack,ctx,slot,all,types)
        if ok then b.slots[i+1]=item else b.slots[i+1]={fixed=true} end
        if b.slots[i+1]==false then b.empty=b.empty+1 end
    end
    return b
end
function Read.snapshot(ctx)
    local camp=current(ctx)
    local index=registry(camp)
    local all=rules(ctx)
    local types={a=enum("EPalItemTypeA"),b=enum("EPalItemTypeB"),modes=enum("EPalItemContainerFilterMode"),labels={}}
    local data={boxes={},skipped=0,issues={},camp=camp,session=ctx.id}
    local seen={}
    for _,model in ipairs(FindAllOf("PalMapObjectItemChestModel") or {}) do
        if valid(model) and R.guid(model:GetBaseCampIdBelongTo())==camp then
            local ok,b,why=pcall(readBox,ctx,model,index,all,types)
            if ok and b and not seen[b.id] then
                data.boxes[#data.boxes+1]=b
                seen[b.id]=true
            else
                data.skipped=data.skipped+1
                local cause=ok and (why or (b and "duplicate" or "other")) or ("read_"..(tostring(b):match("%.lua:(%d+):") or "failed"))
                data.issues[cause]=(data.issues[cause] or 0)+1
            end
        end
    end
    check(current(ctx)==camp,"位置已改变，请重新预览。")
    table.sort(data.boxes,function(a,b) return a.id<b.id end)
    return data
end
-- Re-resolve fresh UE objects only for this call. Neither snapshots nor the
-- pending queue retain a slot, container, controller or RPC handle.
local function compatible(now,before)
    return now and before and now.id==before.id and now.owner==before.owner and
        now.size==before.size and now.kind==before.kind and now.general==before.general and
        same(now.allow,before.allow) and (not now.items)==(not before.items) and
        same(now.items or {},before.items or {})
end
function Read.validate(ctx,snap,moves)
    check(ctx.id and ctx.id==snap.session and snap.camp==current(ctx),"世界或基地已改变。")
    local fresh=Read.snapshot(ctx)
    check(fresh.camp==snap.camp,"基地已改变。")
    local map={}
    for _,b in ipairs(fresh.boxes) do map[b.id]=b end
    local function verify(index,id,i)
        local prev,now=snap.boxes[index],map[id]
        check(compatible(now,prev),"箱子或 V 设置已改变，请重新预览。")
        local a,b=prev.slots[i],now.slots[i]
        check((a==false and b==false) or (a and b and not a.fixed and not b.fixed and a.id==b.id and
            a.n==b.n and a.cap==b.cap and a.category==b.category),"物品已变化，请重新预览。")
    end
    for _,op in ipairs(moves) do
        verify(op.from,op.fromId,op.source)
        verify(op.to,op.toId,op.dest)
    end
end
function Read.pair(ctx,snap,op)
    check(ctx.id and ctx.id==snap.session and current(ctx)==snap.camp,"已离开原基地。")
    local a,b=snap.boxes[op.from],snap.boxes[op.to]
    check(a and b and a.id==op.fromId and b.id==op.toId and a.owner and b.owner,"箱子标识不一致。")
    local index,all=registry(snap.camp),rules(ctx)
    local types={a=enum("EPalItemTypeA"),b=enum("EPalItemTypeB"),
        modes=enum("EPalItemContainerFilterMode"),labels={[op.id]=op.id}}
    local containers={}
    for _,model in ipairs(FindAllOf("PalMapObjectItemChestModel") or {}) do
        if valid(model) and R.guid(model:GetBaseCampIdBelongTo())==snap.camp then
            local owner=R.guid(model:GetInstanceId())
            local expected=owner==a.owner and a or owner==b.owner and b
            if expected then
                local live,c=openBox(model,index,all,types)
                check(compatible(live,expected) and not containers[owner],"箱子、锁或 V 设置发生变化。")
                containers[owner]=c
            end
        end
    end
    local function resolve(box,i)
        local c=containers[box.owner]
        check(c and math.type(i)=="integer" and i>=1 and i<=box.size,"箱子已卸载或格号失效。")
        local slot=c:Get(i-1)
        check(valid(slot),"物品格已失效。")
        local addr=slot:GetSlotId()
        check(addr.SlotIndex==i-1 and R.guid(addr.ContainerId.ID)==box.id,"物品格归属已改变。")
        local v=readStack(ctx,slot,all,types)
        if not v then return addr,0 end
        check(not v.fixed and v.id==op.id and v.cap==op.cap and v.category==op.category,"物品格内容已改变。")
        return addr,v.n
    end
    local from,n=resolve(a,op.source)
    local to,k=resolve(b,op.dest)
    return {source=from,dest=to,n=n,k=k}
end
return Read
