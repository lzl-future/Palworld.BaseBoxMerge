package.path=script_dir.."/?.lua;"..package.path
local P=require("bbm_plan")
local rules=require("bbm_rules")
local checks=0
local function eq(x,y)
    assert(x==y,tostring(x).." differs from "..tostring(y))
    checks=checks+1
end
local function stack(id,n,category,cap)
    return {id=id,label=id,category=category or id,n=n,cap=cap or 100}
end
local function box(id,size,filters,slots)
    local b={id=id,size=size,allow={},general=filters==nil,slots=slots or {}}
    for _,k in ipairs(filters or {}) do b.allow[k]=true end
    for i=1,size do if b.slots[i]==nil then b.slots[i]=false end end
    return b
end
local function plan(input,mode) return P.make({boxes=input},mode or 1) end
local individual=box("B",3,{"tree"})
individual.items={pine=true}
local i=plan({box("A",2,nil,{stack("pine",19,"tree"),stack("oak",35,"tree")}),individual})
eq(i.units,19) eq(i.remaining,35) eq(i.boxes[2].slots[1].id,"pine")
-- With a slot free in each destination, splitting the first pile must not
-- strand the second material in a general-purpose box.
local shared={box("deposit",2,nil,{stack("a",18),stack("b",12)}),box("L",1,{"a","b"}),box("R",1,{"a","b"})}
for mode=1,3 do
    local split=plan(shared,mode)
    eq(split.units,30) eq(split.remaining,0) eq(split.fromGeneral,30)
end
-- With competing filters, preserve the only space that can take the second material.
local limited={box("a",2,nil,{stack("a",80),stack("b",10)}),box("b",3,{"a","b"},{{fixed=true},{fixed=true}}),
    box("c",1,{"a"},{stack("a",20)})}
eq(plan(limited,2).units,90)
local priority={box("a",1,nil,{stack("z",11)}),box("b",1,{"x"},{stack("a",15)}),box("c",1,{"z","a"})}
eq(plan(priority,2).fromGeneral,11)
local leftovers=plan({box("1",2,nil,{stack("x",10),stack("x",60)}),box("2",1,nil,{stack("x",20)})})
eq(leftovers.remaining,90) eq(leftovers.fromGeneral,0) eq(leftovers.merged,10)
eq(leftovers.boxes[1].slots[2].n,70) eq(leftovers.boxes[2].slots[1].n,20)
eq(#leftovers.pending,2)
local function mergeCase(mode)
    local drop=box("1",1,nil,{stack("ore",75)})
    local dst=box("2",2,{"wood","ore"},{stack("wood",30),stack("wood",60)})
    local other=box("3",1,{"wood"},{stack("wood",40)})
    local r=plan({drop,dst,other},mode)
    eq(r.fromGeneral,75) eq(r.merged>=30,true) eq(r.moves[1].merge,true)
    eq(r.moves[1].from,r.moves[1].to)
    eq(r.boxes[3].slots[1].n+r.boxes[2].slots[2].n,130)
    eq(math.max(r.boxes[3].slots[1].n,r.boxes[2].slots[2].n),100)
    eq(plan(r.boxes,mode).units,0)
    local same=box("2",1,{"ore","wood"},{stack("wood",54)})
    r=plan({drop,same,other},mode)
    eq(r.merged,54) eq(r.fromGeneral,75) eq(r.boxes[3].slots[1].n,94)
    eq(r.moves[1].from,2) eq(r.moves[1].to,3) eq(r.moves[2].from,1)
    local full=box("3",1,{"wood"},{stack("wood",52)})
    r=plan({drop,same,full},mode)
    eq(r.merged,48) eq(r.fromGeneral,0) eq(r.remaining,75)
    eq(r.boxes[3].slots[1].n,100) eq(r.boxes[2].slots[1].n,6)
    local last=box("4",1,{"wood"},{stack("wood",90)})
    r=plan({drop,same,full,last},mode)
    eq(r.merged,54) eq(r.fromGeneral,75) eq(#r.moves,3)
    eq(r.boxes[3].slots[1].n,96) eq(r.boxes[4].slots[1].n,100)
    local packed=plan({dst,other},mode)
    eq(packed.units>0,true) eq(packed.units,packed.merged)
    eq(packed.boxes[1].empty+packed.boxes[2].empty,1)
    eq(plan(packed.boxes,mode).units,0)
    eq(plan({drop,same,box("3",1,nil,{stack("wood",11)})},mode).fromGeneral,11)
    eq(plan({drop,same,box("3",1,{"x"},{stack("wood",11)})},mode).fromGeneral,0)
    local free=plan({drop,same,box("4",2,{"ore"},{false,{fixed=true}}),other},mode)
    eq(free.merged,54) eq(free.fromGeneral,75) eq(free.boxes[3].slots[1].n,94)
end
for mode=1,3 do mergeCase(mode) end
-- Narrow filters outrank stack merging and all allocation modes.
for mode=1,3 do
    local one=box("1",1,{"wood"})
    local three=box("3",40,{"wood","stone","ore"},{stack("wood",35)})
    local all=box("0",3,nil,{stack("wood",85)})
    local p=plan({three,all,one},mode)
    eq(p.boxes[2].slots[1].n,100) eq(p.boxes[3].slots[1].n,20)
    eq(p.fromGeneral,85) eq(p.promoted,15) eq(p.moves[1].to,2)
    p=plan({three,one},mode)
    eq(p.boxes[1].slots[1].n,35) eq(p.boxes[2].empty,40) eq(p.promoted,35)
    local generic=box("5",1,{"wood","ore","stone"},{stack("wood",90)})
    local big=box("2",48,{"wood"})
    p=plan({generic,big},mode)
    eq(p.boxes[1].slots[1].n,90) eq(p.boxes[2].empty,1)
    local two=box("2",1,{"wood","ore"})
    local lot=box("0",3,nil,{stack("wood",100),stack("wood",100),stack("wood",12)})
    p=plan({three,lot,two,one},mode)
    eq(p.boxes[2].slots[1].n,100) eq(p.boxes[3].slots[1].n,100)
    eq(p.boxes[4].slots[1].n,47) eq(p.remaining,0)
    local named=box("8",1,{}) named.items={wood=true}
    p=plan({one,three,named},mode)
    eq(p.boxes[3].slots[1].n,35) eq(p.boxes[1].empty,1)
    local exact=box("6",3,{}) exact.items={wood=true,ore=true,stone=true}
    p=plan({all,exact,named},mode)
    eq(p.boxes[3].slots[1].n,85) eq(p.boxes[2].empty,3)
end
local deposit=box("a",4,nil,{stack("stone",90),stack("ore",52),{fixed=true},stack("milk",6)})
local other=box("b",4)
local small=box("c",2,{"stone","ore"},{stack("ore",80)})
local large=box("d",4,{"stone"},{stack("stone",15)})
local probe={deposit,other,small,large}
local r=plan(probe)
eq(r.units,142) eq(r.fixed,1) eq(r.remaining,6)
eq(r.boxes[1].slots[4].n,6)
eq(r.boxes[2].empty,4)
eq(r.boxes[3].slots[1].n,100)
eq(r.boxes[3].slots[2].n,32)
eq(r.boxes[4].slots[1].n,100) eq(r.boxes[4].slots[2].n,5)
eq(deposit.slots[1].n,90) eq(small.slots[1].n,80)
local a=box("a",1,nil,{stack("wood",90)})
local b=box("b",1,{"wood"})
local c=box("c",2,{"wood"})
eq(plan({a,b,c},1).boxes[2].slots[1],false)
eq(plan({a,b,c},1).boxes[3].slots[1].n,90)
local bulk=box("a",3,nil,{stack("wood",100),stack("wood",100),stack("wood",70)})
local apportioned=plan({bulk,b,c},1)
eq(apportioned.boxes[2].slots[1].n,100)
eq(apportioned.boxes[3].slots[1].n,100)
eq(apportioned.boxes[3].slots[2].n,70)
eq(plan({a,b,c},2).boxes[3].slots[1].n,90)
eq(plan({a,b,c},3).boxes[2].slots[1].n,90)
b.slots[1]=stack("wood",30)
eq(plan({a,b,c}).boxes[2].slots[1].n,100)
eq(plan({a,b,c}).boxes[3].slots[1].n,20)
r=plan({a,b})
eq(r.units,70) eq(r.remaining,20) eq(r.boxes[1].slots[1].n,20)
eq(plan(r.boxes).units,0)
eq(plan({a,box("other",9)}).units,0)
eq(plan({a,box("empty",2,{})}).remaining,90)
eq(plan({box("1",2,{"rock"},{stack("ore",5)}),box("2",1,{"ore"})}).units,5)
eq(plan({box("1",1,{"rock"},{stack("ore",5)}),box("2",1,{"ore"},{stack("rock",6)})}).units,0)
eq(plan({box("1",1,{"rock"},{stack("ore",5)}),box("2",1,{"ore"},{stack("rock",6)}),box("3",1,{"rock"})}).units,11)
eq(plan({box("1",1,nil,{stack("ore",2000000000,nil,2147483647)}),box("2",2,{"ore"}),box("3",1,{"ore"})}).units,2000000000)
eq(pcall(plan,{a,a}),false)
eq(pcall(plan,{box("1",1,nil,{stack("ore",-1)})}),false)
eq(pcall(plan,{{id="x",size=1,allow={},general=true,slots={}}}),false)
-- Replay diverse plans against separate slot counts. No operation may leave its
-- source negative, exceed its destination, or feed a catch-all container.
math.randomseed(235)
local patterns={{"a","b"},{"a"},{"b","c"},{"c"},{}}
for t=1,5000 do
    local input={}
    for j=1,8 do
        local slots={}
        local size=math.random(1,7)
        for k=1,size do
            local item=math.random(1,8)
            if item<=4 then slots[k]=stack(("abcd"):sub(item,item),math.random(1,100))
            elseif item==5 then slots[k]={fixed=true} end
        end
        input[j]=box(tostring(j),size,j>2 and patterns[math.random(#patterns)] or nil,slots)
    end
    local mode=1+t%3
    local tested=plan(input,mode)
    local total=0
    for _,move in ipairs(tested.moves) do
        local src,dst=input[move.from],input[move.to]
        local s,d=src.slots[move.source],dst.slots[move.dest]
        local localOnly=move.merge and src==dst and src.general
        assert(localOnly or (not dst.general and dst.allow[s.category]))
        if not src.general and src.allow[s.category] then assert(rules.rank(dst)<=rules.rank(src)) end
        if move.merge then
            assert((localOnly or (not src.general and src.allow[s.category])) and d and d.id==s.id)
            assert(src~=dst or move.source~=move.dest)
        else
            assert(src.general or not src.allow[s.category] or (move.promote and rules.rank(dst)<rules.rank(src)))
        end
        assert(move.id==s.id and (not d or d.id==s.id) and move.n>0 and move.n<=s.n)
        assert(s.n==move.fromCount and (d and d.n or 0)==move.toCount)
        if not d then d=stack(s.id,0) dst.slots[move.dest]=d end
        d.n=d.n+move.n
        assert(d.n<=d.cap)
        s.n=s.n-move.n
        if s.n==0 then src.slots[move.source]=false end
        total=total+move.n
    end
    eq(total,tested.units)
    eq(plan(tested.boxes,mode).units,0)
    local partial={}
    for j,b0 in ipairs(input) do
        for k,s in ipairs(b0.slots) do
            local res=tested.boxes[j].slots[k]
            if res and not res.fixed and res.n<res.cap and not b0.general and b0.allow[res.category] then
                assert(not partial[res.id],"multiple legal partial stacks")
                partial[res.id]=true
            end
            assert((s and s.id)==(res and res.id) and (s and s.n)==(res and res.n) and (s and s.fixed)==(res and res.fixed))
        end
    end
end
print("PASS: "..checks.." storage planner checks, including 5000 independent move replays")
