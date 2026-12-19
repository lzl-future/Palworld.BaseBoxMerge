-- Read real adapter through an in-memory UE-style interface. No game or save.
package.path=script_dir.."/?.lua;"..package.path
local Read=require("bbm_read")
local Plan=require("bbm_plan")
local checked=0
local function eq(x,y)
    assert(x==y,tostring(x).." differs from "..tostring(y))
    checked=checked+1
end
local function val(x) return function() return x end end
local function valid(t) t.IsValid=val(true) return t end
local function guid(x) return {A=x,B=0,C=0,D=0} end
local function name(x) return {ToString=val(x)} end
local function seq(xs)
    return {ForEach=function(_,f)
        for i,x in ipairs(xs) do f(i-1,{get=val(x)}) end
    end}
end
local camp=valid({ID=guid(123),GroupIdBelongTo=guid(456)})
local manager={GetInRangedBaseCamp=val(camp)}
local function filter(a,b,e)
    return {TypeA=seq(a),TypeB=seq(b),TypeB_Except=seq(e)}
end
local rules={Material=filter({5},{},{15}),Stone=filter({5},{15},{}),Food=filter({8},{},{})}
local pref={PreferenceMap={ForEach=function(_,f)
    for id,row in pairs(rules) do f({get=val(name(id))},{get=val(row)}) end
end}}
local state={GuildBelongTo=valid({GetId=val(guid(456))})}
local ctx={id="solo",state=state,pc={GetDefaultPlayerCharacter=val({K2_GetActorLocation=val({})})},
    util={GetGameSetting=val({ItemFilterPreference=pref}),GetBaseCampManager=val(manager)}}
local seenBag=false
setmetatable(ctx,{__index=function(_,key) seenBag=true error("unexpected access "..key) end})
function FName(id) return id end
function StaticFindObject(id)
    if id:find("PalUIUtility") then
        return {GetItemName=function(_,_,item,out) out.outName=name("name/"..item) end}
    end
    local names=id:match("FilterMode$") and {[0]="Category",[1]="Individual"} or id:match("TypeA$") and {[5]="Material",[8]="Food"} or
        {[12]="MaterialWood",[15]="MaterialStone",[30]="MaterialPalEgg",[59]="Money"}
    return {ForEachName=function(_,f)
        for n,x in pairs(names) do f(name("EPalItemType::"..x),n) end
    end}
end
local records,models={},{}
local reg=valid({OwnerBaseCampId=camp.ID,ContainerInfos=seq(records)})
function FindAllOf(cls)
    if cls=="PalBaseCampModuleItemStorage" then return {reg} end
    assert(cls=="PalMapObjectItemChestModel")
    return models
end
local function stack(id,b,amount,dyn)
    local data=valid({TypeA=5,TypeB=b,HasDynamicItemClass=val(false)})
    local item={StaticId=name(id),DynamicId={LocalIdInCreatedWorld=guid(dyn or 0)}}
    return valid({IsEmpty=val(false),GetItemId=val(item),ItemId=item,
        GetStackCount=val(amount),GetMaxStack=val(100),CorruptionProgressValue=0,
        TryGetStaticItemData=function(_,out) out.OutStaticItemData=data return true end})
end
local function chest(id,off,slots,kind,typ)
    local cid={ID=guid(id+50)}
    local arr=seq(off)
    local c=valid({OperationRestrictType=0,GetId=val(cid),Num=val(#slots),
        FilterSettings={ActiveMode=0,CategoryFilterPreference={FilterOffList=arr},IndividualAllowedItemStaticIds=seq({})},GetFilterOffList=val(arr)})
    for i,s in ipairs(slots) do
        if not s then s=valid({IsEmpty=val(true)}) slots[i]=s end
        s.GetSlotId=val({ContainerId=cid,SlotIndex=i-1})
    end
    c.Get=function(_,i) return slots[i+1] end
    local module=valid({UsageType=1,GetContainer=val(c)})
    local model=valid({GetInstanceId=val(guid(id)),GetBaseCampIdBelongTo=val(camp.ID),
        TryGetMapObjectId=val(name(kind or "WoodChest")),GetClass=val({GetFName=val(name("PalMapObjectItemChestModel"))}),
        IsLockedPrivate=val(false),GetPasswordLockModule=val(valid({GetLockState=val(1)})),
        GetItemContainerModule=val(module),TryGetItemContainerOverrideName=val(name("box"..id))})
    records[#records+1]={OwnerMapObjectConcreteModelInstanceId=guid(id),Type=typ or 0}
    models[#models+1]=model
    return model,c
end
local source={stack("rock",15,30),stack("wood",12,45),stack("egg",30,1),stack("gold",59,3),
    stack("other",88,7),stack("dynamic",12,3,900),stack("spoiling",12,3),false}
source[7].CorruptionProgressValue=.15
local m1,c1=chest(1,{},source)
local m2,c2=chest(2,{"Material","Food"},{stack("rock",15,90)})
local m3,c3=chest(3,{"Stone","Food"},{false})
chest(4,{}, {false},"Refrigerator")
chest(5,{}, {false},"FoodBox")
chest(6,{}, {false},"Chest",1)
local locked=chest(7,{},{false})
locked.GetPasswordLockModule=val(valid({GetLockState=val(0)}))
local private=chest(8,{},{false})
private.IsLockedPrivate=val(true)
local foreign=chest(9,{},{false})
foreign.GetBaseCampIdBelongTo=val(guid(999))
local _,other=chest(10,{},{false})
other.OperationRestrictType=1
local _,bad=chest(11,{"Stone"},{false})
bad.GetFilterOffList=val(seq({}))
chest(12,{"Unknown"},{false})
local _,invalid=chest(13,{},{false})
invalid:Get(0).GetSlotId=val({ContainerId={ID=guid(99)},SlotIndex=0})
local s=Read.snapshot(ctx)
eq(#s.boxes,3) eq(s.skipped,9)
eq(s.boxes[1].general,true) eq(s.boxes[1].empty,1)
eq(s.boxes[1].slots[1].category,"Stone")
eq(s.boxes[1].slots[2].category,"Material")
eq(s.boxes[1].slots[1].label,"name/rock")
eq(s.boxes[2].allow.Stone,true) eq(s.boxes[2].allow.Material,nil)
local p=Plan.make(s,1)
eq(p.units,55) eq(p.remaining,20) eq(p.fixed,5)
eq(p.boxes[1].slots[1].n,20) eq(p.boxes[2].slots[1].n,100)
eq(source[1]:GetStackCount(),30) eq(s.boxes[1].slots[1].n,30)
eq(s.boxes[2].filterLabel,"石材")
local modes={[0]="Category",[1]="Individual"}
local f={ActiveMode=1,IndividualAllowedItemStaticIds={ForEach=function(_,callback) callback({get=val(name("wood"))}) end}}
local ff=Read.filter({FilterSettings=f},rules,modes)
eq(ff.general,false) eq(ff.items.wood,true) eq(ff.items.rock,nil)
f.ActiveMode=0
f.CategoryFilterPreference={FilterOffList=seq({"Food"})}
eq(Read.filter({FilterSettings=f,GetFilterOffList=val({name("Food")})},rules,modes).general,false)
f.ActiveMode=2
eq(pcall(Read.filter,{FilterSettings=f},rules,modes),false)
eq(pcall(Read.filter,{FilterSettings={}},rules,modes),false)
eq(Read.match({wood={a={[5]=true},b={[26]=true},except={}}},6,26),nil)
rules.Duplicate=filter({5},{},{})
eq(Read.snapshot(ctx).boxes[1].slots[1].fixed,true)
rules.Duplicate=nil
local Engine=require("bbm_execute")
local lookup=StaticFindObject
local guidId=105
function StaticFindObject(id)
    if id=="/Script/Pal.PalItemSlotIdAndNum" then
        return valid({ForEachProperty=function(_,visit)
            for _,k in ipairs({"SlotId","Num"}) do visit({GetFName=val(name(k))}) end
        end})
    elseif id=="/Script/Engine.Default__KismetGuidLibrary" then
        return valid({NewGuid=function() guidId=guidId+1 return guid(guidId) end})
    end
    return lookup(id)
end
ctx.world={AuthorityGameMode=valid({})}
ctx.pc.IsLocalController=val(true)
ctx.util.IsMultiplayer=val(true)
eq(pcall(Engine.begin,ctx,s,p),false)
ctx.util.IsMultiplayer=val(false)
local submitted={}
local sender=valid({RequestMove_ToServer=function(_,request,to,froms)
    assert(#froms==1)
    submitted[#submitted+1]={id=request,from=froms[1].SlotId,n=froms[1].Num,to=to}
end})
ctx.util.GetNetworkTransmitter=val({GetItem=val(sender)})
local j=Engine.begin(ctx,s,p)
eq(#submitted,0)
eq(Engine.advance(j,ctx,0),false) eq(#submitted,1)
eq(submitted[1].from.ContainerId.ID.A,51) eq(submitted[1].from.SlotIndex,0)
eq(submitted[1].to.ContainerId.ID.A,52) eq(submitted[1].n,10)
eq(Engine.advance(j,ctx,1),false) eq(pcall(Engine.advance,j,ctx,4),false) eq(#submitted,1)
source[1].GetStackCount=val(29)
eq(pcall(Engine.begin,ctx,s,p),false)
source[1].GetStackCount=val(30)
local lockedJob=Engine.begin(ctx,s,p)
m2.IsLockedPrivate=val(true)
eq(pcall(Engine.advance,lockedJob,ctx,0),false) eq(#submitted,1)
m2.IsLockedPrivate=val(false)
local fjob=Engine.begin(ctx,s,p)
c2.FilterSettings.ActiveMode=1
eq(pcall(Engine.advance,fjob,ctx,0),false) eq(#submitted,1)
c2.FilterSettings.ActiveMode=0
local gone=Engine.begin(ctx,s,p)
ctx.id="other"
eq(pcall(Engine.advance,gone,ctx,0),false) eq(#submitted,1)
ctx.id="solo"
local q={}
function ExecuteInGameThreadAfterFrames(n,fn) assert(n==1) q[#q+1]=fn end
local function tick() table.remove(q,1)() end
local world={context=val(ctx),free=val(false)}
local controller=require("bbm_controller")
local keys={mode=1,quick="Alt+K",panel="Alt+J",persist=val(true)}
local st=controller.new(world,function() end,keys,function(fn) q[#q+1]=fn end)
st.quick(ctx)
eq(#submitted,1)
world.free=val(true)
st.open=true
st.refresh(ctx)
st.input(ctx,"settings")
st.quick(ctx)
eq(#submitted,1)
st.input(ctx,"cancel")
st.input(ctx,"execute")
st.input(ctx,"execute")
eq(#submitted,2) eq(#q,1)
st.close()
source[1].GetStackCount=val(20)
c2:Get(0).GetStackCount=val(100)
tick()
eq(#q,0) eq(#submitted,2)
source[1].GetStackCount=val(30)
c2:Get(0).GetStackCount=val(90)
st.quick(ctx)
st.quick(ctx)
eq(#submitted,3)
source[1].GetStackCount=val(20)
c2:Get(0).GetStackCount=val(100)
tick()
eq(st.job.done,1)
tick()
eq(#submitted,4) eq(submitted[4].from.SlotIndex,1) eq(submitted[4].n,45)
eq(submitted[4].to.ContainerId.ID.A,53)
source[2].IsEmpty=val(true)
local slot=c3:Get(0)
for k,v in pairs(stack("wood",12,45)) do slot[k]=v end
tick()
eq(st.job,nil) eq(#q,0) eq(st.plan,nil)
eq(st.result:find("整理完成")~=nil,true)
st.quick(ctx)
eq(#submitted,4)
eq(#st.plan.moves,0)
c1.GetFilterOffList=function() error("bad getter") end
eq(#Read.snapshot(ctx).boxes,2)
-- A legal stock in a wider V filter may now move to a narrower box.
-- Exercise the actual request and paired readback for a partial and an empty slot.
records,models={},{}
reg.ContainerInfos=seq(records)
local _,broad=chest(21,{"Food"},{stack("wood",12,60)})
local _,narrow=chest(22,{"Stone","Food"},{stack("wood",12,80),false})
local old=Read.snapshot(ctx)
local promote=Plan.make(old,2)
eq(#promote.moves,2) eq(promote.promoted,60) eq(promote.fromGeneral,0)
eq(promote.moves[1].merge,true) eq(promote.moves[2].merge,false)
local reverse={}
for k,v in pairs(promote.moves[1]) do reverse[k]=v end
reverse.from,reverse.to=reverse.to,reverse.from
reverse.fromId,reverse.toId=reverse.toId,reverse.fromId
reverse.fromCount,reverse.toCount=80,60
eq(pcall(Engine.begin,ctx,old,{moves={reverse}}),false)
local updated=Engine.begin(ctx,old,promote)
narrow.FilterSettings.CategoryFilterPreference.FilterOffList=seq({"Food"})
narrow.GetFilterOffList=val(seq({"Food"}))
eq(pcall(Engine.advance,updated,ctx,0),false) eq(#submitted,4)
narrow.FilterSettings.CategoryFilterPreference.FilterOffList=seq({"Stone","Food"})
narrow.GetFilterOffList=val(seq({"Stone","Food"}))
local go=Engine.begin(ctx,old,promote)
eq(Engine.advance(go,ctx,0),false) eq(#submitted,5)
eq(submitted[5].from.ContainerId.ID.A,71) eq(submitted[5].to.ContainerId.ID.A,72)
eq(submitted[5].n,20) eq(submitted[5].to.SlotIndex,0)
broad:Get(0).GetStackCount=val(40)
narrow:Get(0).GetStackCount=val(100)
eq(Engine.advance(go,ctx,1),false) eq(go.done,1)
eq(Engine.advance(go,ctx,1),false) eq(#submitted,6)
eq(submitted[6].n,40) eq(submitted[6].to.SlotIndex,1)
broad:Get(0).IsEmpty=val(true)
for k,v in pairs(stack("wood",12,40)) do narrow:Get(1)[k]=v end
eq(Engine.advance(go,ctx,2),true) eq(go.units,60)
eq(#Plan.make(Read.snapshot(ctx),2).moves,0)
camp.GroupIdBelongTo=guid(899)
eq(pcall(Read.snapshot,ctx),false)
manager.GetInRangedBaseCamp=val(nil)
eq(pcall(Read.snapshot,ctx),false)
eq(seenBag,false)
print(("Base Box Merge storage reader: %d checks passed"):format(checked))
