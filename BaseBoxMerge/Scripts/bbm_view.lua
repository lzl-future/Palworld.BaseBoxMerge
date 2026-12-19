-- HUD content is drawn from snapshots only. All actions run on the game thread.
local Canvas=require("bbm_canvas")
local Plan=require("bbm_plan")
local Keys=require("bbm_keys")
local V={}
local titles={"预计搬运","留在原箱","箱子概览"}
local descriptions={
    "先填允许种类更少的箱子。同等专精时，按容量和现有库存分配。",
    "先填允许种类更少的箱子。同等专精时，优先放进较大的箱子。",
    "先填允许种类更少的箱子。同等专精时，优先放进较小的箱子。"}
local function cmd(key,n) return {key=key,n=n} end
local function boxTitle(b)
    if b.name and b.name~="" then return b.name end
    return string.format("%02d 号 · %d 格",b.index,b.size)
end
local function slotTitle(b,i) -- planner slots are already 1-based
    if not i then return boxTitle(b) end
    local label=b.name and b.name~="" and b.name or ("%02d 号箱"):format(b.index)
    return label.." / "..i
end
local function overview(ui,s)
    local l,P=ui.L,ui.p
    local label,button=ui.label,ui.button
    local x,y,a,h=l.x,l.top,l.a,l.bottom-l.top
    local side=math.max(253,math.min(395,a*.265))
    local left,right=x+18,x+side-18
    ui.frame(x,y,side,h,P.well,P.edge)
    label("专精优先",left,y+33,21,P.txt,nil,side-100)
    local job=s.job
    local ready=s.plan and #s.plan.moves>0
    label(job and "整理中" or ready and "可执行" or "预览",right,y+33,15,ready and P.mint or P.sub,"right")
    ui.rect(left,y+60,side-36,1,P.edge)
    label("同等专精时",left,y+87,16,P.sub)
    for i,mode in ipairs(Plan.labels) do
        button(left,y+109+(i-1)*53,side-36,44,mode,not job and cmd("mode",i),s.mode==i and "active")
    end
    ui.paragraph(descriptions[s.mode],left,y+291,16,P.sub,side-36,4,24)
    ui.rect(left,y+h-180,side-36,1,P.edge)
    local status=s.result or "随游戏保存。余量留在原箱，背包不动。"
    if job then
        status=(job.stop and "正在停止" or "已核对").."  "..job.done.." / "..#job.moves.." 笔"
        ui.rect(left,y+h-133,side-36,5,P.edge)
        if job.done>0 then ui.rect(left,y+h-133,(side-36)*job.done/#job.moves,5,P.mint) end
    end
    ui.paragraph(status,left,y+h-162,15,s.warning and P.gold or (s.result or job) and P.mint or P.sub,side-36,2,20)
    button(left,y+h-113,side-36,41,"重新预览",not job and cmd("scan"),nil)
    if job then
        button(left,y+h-64,side-36,48,job.stop and "正在停止" or "停止整理",not job.stop and cmd("stop"),"warn")
    else
        button(left,y+h-64,side-36,48,(s.keys.quick=="Off" and "执行整理" or s.keys.quick.."   执行整理"),ready and cmd("execute"),ready and "primary" or nil)
    end
    local rx,w=x+side+l.gap,a-side-l.gap
    local plan=s.plan
    if not plan or #plan.boxes==0 then
        ui.frame(rx,y,w,h,P.well,P.edge)
        ui.icon("build",rx+w/2,y+h/2-85,46,P.sky)
        label("暂时无法整理",rx+w/2,y+h/2-22,23,P.txt,"center")
        local n=s.snapshot and s.snapshot.skipped or 0
        local reason=n>0 and ("已跳过 "..n.." 个箱子，未发现可用普通箱。请确认箱子没有上锁。") or "没有读到可用的普通箱，请靠近基地终端再试。"
        label(s.problem or reason,rx+w/2,y+h/2+24,17,P.sub,"center",w-32)
        return
    end
    local dx=(w+10)/3
    local stats={{"全类型箱",plan.general},{"专用箱",#plan.boxes-plan.general},{"预计搬运",plan.units.." 件"}}
    for i,v in ipairs(stats) do
        local pos=rx+(i-1)*dx
        ui.frame(pos,y,dx-10,77,P.card,P.edge)
        label(v[1],pos+16,y+38,16,P.sub)
        label(v[2],pos+dx-26,y+38,21,i==3 and P.mint or P.txt,"right",dx-125)
    end
    for i,title in ipairs(titles) do
        local d=math.min(180,(w-8)/3)
        button(rx+(i-1)*d,y+95,d-7,40,title,not job and cmd("tab",i),s.tab==i and "active")
    end
    local cols=s.tab==3 and {"箱子","允许分类","已用格数","预计格数"} or
        s.tab==2 and {"物品","原箱 / 格","未搬数量","原因"} or {"物品","来源箱 / 格","件数","目标箱 / 格"}
    local p={.021,.32,.59,.734}
    local widths={.28,.25,.134,.252}
    for j,v in ipairs(cols) do label(v,rx+p[j]*w,y+163,15,P.soft) end
    local items=s.list()
    local step=(h-254)/7
    for j=1,7 do
        local k=(s.page-1)*7+j
        local d=items[k]
        if not d then break end
        local cy=y+182+(j-1)*step
        ui.rect(rx,cy,w,step-3,j%2==1 and P.card or P.well)
        local texts
        if s.tab==3 then
            local estimated=plan.boxes[k]
            texts={boxTitle(estimated),d.general and "全部 · 只出" or d.filterLabel or "专用箱",
                (d.size-d.empty).." / "..d.size,(estimated.size-estimated.empty).." / "..estimated.size}
        else
            local merging=d.toCount and d.toCount>0
            texts={d.promote and ("归拢 · "..d.label) or merging and ("合并 · "..d.label) or d.label,slotTitle(plan.boxes[d.from],d.source),d.n,
                d.reason or slotTitle(plan.boxes[d.to],d.dest)}
        end
        for col,v in ipairs(texts) do
            label(v,rx+p[col]*w,cy+step*.46,16,col==4 and (s.tab==2 and P.gold or P.mint) or P.txt,nil,w*widths[col])
        end
    end
    if #items==0 then label(s.tab==1 and "暂无可搬运物品" or "当前没有待分配的物品",rx+w/2,y+h*.55,18,P.sub,"center") end
    local bottom=y+h-20
    local pages=math.max(1,math.ceil(#items/7))
    local note="跳过 "..s.snapshot.skipped.." 个箱子，保留 "..plan.fixed.." 个特殊物品格"
    if plan.general==#plan.boxes then note="仅箱内合并。按 V 可设置专用箱。" end
    label(note,rx,bottom,15,P.sub,nil,w-205)
    button(rx+w-181,bottom-19,43,38,"@left",not job and s.page>1 and cmd("page",s.page-1))
    label(s.page.." / "..pages,rx+w-90,bottom,16,P.txt,"center")
    button(rx+w-43,bottom-19,43,38,"@right",not job and s.page<pages and cmd("page",s.page+1))
end
local function editor(ui,s)
    local d,P,l=s.edit,ui.p,ui.L
    local wide=math.min(l.a,974)
    local x,y=(l.W-wide)/2,l.top
    local w=wide-60
    ui.frame(x,y,wide,l.bottom-y,P.well,P.edge)
    x=x+30
    ui.label("快捷键设置",x,y+34,22,P.txt)
    ui.label("选择操作、修饰键和主键",x+w,y+34,16,P.soft,"right")
    local r=(w-14)/2
    for j,entry in ipairs({{"panel","打开 / 收起面板"},{"quick","一键整理"}}) do
        local chord=d[entry[1]]
        ui.button(x+(j-1)*(r+14),y+67,r,56,entry[2].."      "..(chord=="Off" and "已停用" or chord),
            cmd("field",entry[1]),d.field==entry[1] and "active")
    end
    local mod,k=Keys.parse(d[d.field])
    local bw=(w-30)/4
    for j,v in ipairs(Keys.mods) do
        ui.button(x+(j-1)*(bw+10),y+151,bw,44,v,cmd("modifier",v),mod==v and "active")
    end
    local size=(w-11*7)/12
    for j=1,#Keys.letters do
        local letter=Keys.letters:sub(j,j)
        ui.button(x+((j-1)%12)*(size+7),y+222+((j-1)//12)*53,size,45,letter,
            cmd("letter",letter),k==letter and "active")
    end
    local off=d.quick=="Off"
    ui.button(x,y+393,218,39,off and "启用一键整理" or "停用一键整理",cmd("disableQuick"))
    ui.label(d.message or "仅检查 UE4SS 中已注册的组合，游戏本身也可能占用按键。",x+239,y+413,15,d.message and P.gold or P.sub,nil,w-239)
    local bottom=l.bottom-74
    ui.rect(x,bottom-20,w,1,P.edge)
    ui.button(x,bottom,185,48,"恢复默认",cmd("defaults"))
    ui.button(x+w-379,bottom,163,48,"取消",cmd("cancel"))
    ui.button(x+w-202,bottom,202,48,"保存并生效",cmd("save"),"primary")
end
local function toast(ui,s)
    local l,P=ui.L,ui.p
    local w=math.min(l.a-20,580)
    local x,y=(l.W-w)/2,l.H*.145
    local job=s.job
    local result=job and ("正在整理  ·  "..job.done.." / "..#job.moves.." 笔") or s.result
    if not result then return end
    local col=s.warning and P.gold or P.mint
    ui.frame(x,y,w,88,P.nav,P.edge)
    ui.rect(x,y,4,88,col)
    ui.icon("merge",x+43,y+44,38,col)
    ui.label("BASE BOX MERGE",x+82,y+24,14,col)
    ui.label(s.keys.panel.."  面板",x+w-18,y+24,14,P.soft,"right")
    ui.label(result,x+82,y+58,18,P.txt,nil,w-100)
    if job then ui.rect(x,y+84,w*job.done/#job.moves,4,col) end
end
function V.draw(canvas,font,w,h,s,mx,my)
    local ui=Canvas.new(canvas,font,w,h,s,mx,my)
    if not s.open then toast(ui,s) return end
    local l,P=ui.L,ui.p
    local x,y=l.x,(l.top-8)/2
    ui.rect(0,0,l.W,l.H,P.base)
    ui.rect(0,0,l.W,l.top-16,P.nav)
    ui.rect(0,l.top-17,l.W,1,P.edge)
    ui.icon("merge",x+24,y-4,45,P.mint)
    ui.label("Base Box Merge",x+64,y-15,25,P.txt)
    ui.label("基地储物整理",x+65,y+13,15,P.mint)
    local r=l.x2
    if not s.edit then
        ui.button(r-349,y-26,183,44,"快捷键设置",not s.job and cmd("settings"))
    end
    ui.button(r-154,y-26,154,44,s.edit and "返回" or "Esc   关闭",cmd(s.edit and "cancel" or "close"))
    if s.edit then editor(ui,s) else overview(ui,s) end
    local bottom=(l.bottom+l.H)/2+5
    ui.rect(0,l.bottom+16,l.W,1,P.edge)
    local hint=s.edit and "快捷键保存在本机。按 Esc 放弃本次修改。" or
        s.job and "点击停止或退出面板可中止后续请求。已完成的操作会保留。" or
        (s.keys.panel.."   面板      "..(s.keys.quick=="Off" and "快捷整理已停用" or s.keys.quick.."   一键整理")..
        (l.small and "     ↑↓ 方案   ←→ 明细" or "       ↑ ↓   方案       ← →   明细       PgUp / PgDn   翻页"))
    ui.label(hint,x,bottom,15,P.sub,nil,l.a-210)
    ui.label("GitHub  /  lzl-future",r,bottom,15,P.soft,"right")
    return ui.over
end
return V
