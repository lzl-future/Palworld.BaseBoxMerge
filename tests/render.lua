local View=require("bbm_view")
local Canvas=require("bbm_canvas")
local c={DefaultTexture={}}
local function write(type_,p,size,color,extra)
    local function srgb(n) return math.floor(255*n^(1/2.2)+.5) end
    local hue=string.format("%02x%02x%02x%02x",math.floor(255*color.A+.5),srgb(color.R),srgb(color.G),srgb(color.B))
    emit(type_,p.X,p.Y,size.X,size.Y,hue,extra or "")
end
function c:K2_DrawTexture(_,p,d,_,_,col) write("rect",p,d,col) end
function c:K2_DrawPolygon(_,p,d,n,col) write(n==4 and "diamond" or "circle",p,d,col) end
function c:K2_DrawLine(a,b,t,col) write("line",a,b,col,t) end
function c:K2_TextSize(_,s)
    local w=0
    for _,cp in utf8.codes(s) do w=w+(cp>255 and 1 or .57) end
    return {X=w*24,Y=27}
end
function c:K2_DrawText(_,s,p,d,col,_,_,_,center)
    write(center and "center" or "text",p,{X=d.X*24,Y=0},col,s)
end
local Read=require("bbm_read")
function Read.snapshot()
    local boxes={}
    local function box(name,capacity,allowed,slots)
        local b={id=tostring(#boxes+1),name=name,allow=allowed or {},general=not allowed,slots=slots,size=capacity,empty=0}
        local n=0
        for _ in pairs(b.allow) do n=n+1 end
        b.filterLabel=n.." 类"
        for i=1,capacity do if not slots[i] then slots[i]=false b.empty=b.empty+1 end end
        boxes[#boxes+1]=b
    end
    local function item(id,label,n,category,cap) return {id=id,label=label,n=n,category=category,cap=cap or 999} end
    box("终端投放箱",24,nil,{item("Ore","金属矿石",420,"rock"),item("Wood","木材",720,"wood"),item("Coal","煤炭",211,"rock"),
        item("Cotton","布",50,"fiber"),item("Stone","石头",320,"rock"),item("Fruit","技能果实",1,"fruit")})
    box("木工台",12,{wood=true},{item("Wood","木材",120,"wood")})
    box("熔炉左侧",12,{rock=true},{item("Ore","金属矿石",120,"rock")})
    box("综合材料",24,{rock=true,wood=true,ingot=true},{item("Cotton","布",130,"fiber"),item("Ore","金属矿石",80,"rock")})
    box("纺织机",1,{fiber=true},{item("Cotton","布",903,"fiber")})
    return {boxes=boxes,skipped=2}
end

local cfg=require("bbm_config")
local app=require("bbm_controller").new({},function() end,cfg,function() end)
app.open=true
app.refresh({})
local function view(id,w,h,key)
    emit("view",id,w,h)
    local k=Canvas.new(c,{},w,h,app).k
    local seen={}
    app.onHit=function(x,y,a,b,cmd)
        if not cmd then return end
        assert(x>=-.001 and y>=-.001 and (x+a)*k<=w+.01 and (y+b)*k<=h+.01,"offscreen "..cmd.key)
        seen[cmd.key]=true
    end
    View.draw(c,{},w,h,app)
    if key then assert(seen[key],"missing "..key) end
    app.onHit=nil
end
view("panel",1440,810,"execute")
view("small",640,480,"settings")
view("wide",3440,1440,"settings")
app.input({},"settings")
view("keyset",1440,810,"save")
view("keysmall",640,480,"letter")
app.input({},"cancel")
app.open=false
app.notice("整理完成  ·  8 笔，共搬运 123 件",false)
view("toast",960,540)
emit("view","thumbnail",512,512)
local ui=Canvas.new(c,{},512,512,app)
local l,p=ui.L,ui.p
local x,y=l.W/2,l.H/2
ui.rect(0,0,l.W,l.H,p.base)
ui.frame(42,42,l.W-84,l.H-84,p.well,p.edge)
ui.disc(x,y-102,262,p.dark,64)
ui.icon("merge",x,y-106,329,p.mint)
ui.label("BASE BOX MERGE",x,y+256,74,p.txt,"center")
ui.label("基地储物整理",x,y+345,46,p.mint,"center")
