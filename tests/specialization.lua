-- Exercise mixed single-item and category filters. Only inspect raw V-style
-- sets and output slots here, independently of the mod's rank implementation.
local plan=require("bbm_plan").make
local ids={"oak","pine","stone","coal","iron"}
local categories={"wood","rock","ore"}
local category={oak="wood",pine="wood",stone="rock",coal="ore",iron="ore"}
local function accepts(b,s)
    if b.general then return false end
    if b.items then return b.items[s.id] end
    return b.allow[s.category]
end
local function count(b)
    local n=0
    for _,on in pairs(b.items or b.allow) do if on then n=n+1 end end
    return n
end
local function narrower(a,b)
    if a.general then return false end
    if b.general then return true end
    if (not a.items)~=(not b.items) then return a.items~=nil end
    return count(a)<count(b)
end
local function space(b,s)
    if b.empty>0 then return true end
    for _,v in ipairs(b.slots) do
        if v and v.id==s.id and v.n<v.cap then return true end
    end
end
local function inventory(boxes)
    local sums={}
    for _,b in ipairs(boxes) do
        for _,s in ipairs(b.slots) do
            if s and not s.fixed then sums[s.id]=(sums[s.id] or 0)+s.n end
        end
    end
    return sums
end
math.randomseed(32619)
for round=1,1200 do
    local boxes={}
    for i=1,9 do
        local b={id=tostring(i),size=math.random(1,5),general=i==1,allow={},slots={}}
        if i%3==0 then b.items={} end
        if not b.general then
            local keys=b.items or b.allow
            for _,key in ipairs(b.items and ids or categories) do
                if math.random(2)==1 then keys[key]=true end
            end
        end
        for j=1,b.size do
            local which=math.random(8)
            local id=ids[which]
            b.slots[j]=id and {id=id,n=math.random(1,20),cap=20,category=category[id]} or which==6 and {fixed=true} or false
        end
        boxes[i]=b
    end
    local mode=round%3+1
    local r=plan({boxes=boxes},mode)
    local pre,post=inventory(boxes),inventory(r.boxes)
    for _,id in ipairs(ids) do assert(pre[id]==post[id]) end
    for _,b in ipairs(r.boxes) do
        for _,s in ipairs(b.slots) do
            if s and not s.fixed then
                for _,d in ipairs(r.boxes) do
                    if accepts(d,s) and (not accepts(b,s) or narrower(d,b)) then
                        assert(not space(d,s),"usable narrower slot, trial "..round)
                    end
                end
            end
        end
    end
    assert(#plan(r,mode).moves==0,"unstable trial "..round)
end
print("PASS: 1200 mixed filter plans, inventory counts, strict priority and repeat sorting")
