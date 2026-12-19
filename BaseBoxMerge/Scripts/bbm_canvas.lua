-- A single set of design units drives both drawing and hit testing.
local C={}
local function rgb(hex,a)
    local function channel(i) return (((hex>>i)&255)/255)^2.2 end
    return {R=channel(16),G=channel(8),B=channel(0),A=a or 1}
end
local P={
    base=rgb(0x0F1F2B),nav=rgb(0x162633,.985),well=rgb(0x192B39),card=rgb(0x2A3D4C),
    hover=rgb(0x3B596D),edge=rgb(0x40596A),active=rgb(0x19585A),edit=rgb(0x203D50),
    ink=rgb(0x092536),txt=rgb(0xF3F8FA),sub=rgb(0xC3D2DB),soft=rgb(0x9EB5C4),
    mint=rgb(0x62DBC6),light=rgb(0xB1FFEA),sky=rgb(0x94D1EA),indigo=rgb(0xB1BEE1),
    rose=rgb(0xE8988A),gold=rgb(0xECCE8C),grey=rgb(0x3D5869),disabled=rgb(0x7A94A4),
    shade=rgb(0x0B1926,.918),wash=rgb(0x07111C,.81),none=rgb(0),white=rgb(0xFFFFFF),
    rail=rgb(0x263C4B),dark=rgb(0x10212F),trace=rgb(0x3C6579),
    cyan=rgb(0x459BC0),blue=rgb(0x265774),shadow=rgb(0x020A14,.46),
    rim=rgb(0xC1E6F5,.24),tint=rgb(0xA7D9EC,.064),low=rgb(0x040F1B,.23)
}
C.palette=P
local function v(x,y) return {X=x,Y=y} end
local zero,one=v(0,0),v(1,1)
local widths,measurements={},0
local function reset() widths={} measurements=0 end
local function width(canvas,font,s)
    if not widths[s] then
        if measurements>640 then reset() end
        local result=canvas:K2_TextSize(font,s,one)
        widths[s]=result.X
        measurements=measurements+1
    end
    return widths[s]
end
local function approx(s)
    local n=0
    for _,cp in utf8.codes(s) do n=n+(cp>255 and 1 or 0.57) end
    return n
end
local function layout(w,h)
    local H=math.max(h<=540 and 730 or h<=820 and 770 or h<1300 and 808 or 850,math.ceil(958*h/w))
    local k=h/H
    local W=w/k
    local small=W<1190 or h<615
    local pad=math.max(small and 24 or 46,(W-1860)/2)
    return {H=H,W=W,k=k,x=pad,x2=W-pad,a=W-2*pad,top=small and 101 or 116,
        bottom=H-(small and 64 or 76),small=small,low=h<615,gap=small and 12 or 18}
end
function C.new(canvas,font,w,h,m,mx,my)
    local L=layout(w,h)
    local k,x0,y0=L.k,0,0
    local ui={k=k,x=x0,y=y0,p=P,L=L}
    local tex=canvas.DefaultTexture
    function ui.dim()
        canvas:K2_DrawTexture(tex,zero,v(w,h),zero,one,P.shade,2,0.0,zero)
    end
    mx,my=((mx or -500)-x0)/k,((my or -500)-y0)/k
    local useShape=canvas.K2_DrawPolygon~=nil
    local useLine=canvas.K2_DrawLine~=nil
    local metric=canvas.K2_TextSize~=nil
    local em=metric and width(canvas,font,"国") or 27
    if em<6 or em>120 then metric=false em=27 end
    function ui.hit(x,y,a,b,cmd)
        if m.onHit then m.onHit(x,y,a,b,cmd) end
        if mx>=x and mx<x+a and my>=y and my<y+b then
            ui.over=cmd
            return true
        end
        return false
    end
    function ui.rect(x,y,a,b,c)
        if a<=0 or b<=0 then return end
        canvas:K2_DrawTexture(tex,v(x0+x*k,y0+y*k),v(a*k,b*k),zero,one,c,2,0.0,zero)
    end
    function ui.disc(x,y,r,c,sides)
        if useShape then
            canvas:K2_DrawPolygon(tex,v(x0+x*k,y0+y*k),v(r*k,r*k),sides or 20,c)
        else ui.rect(x-r,y-r,r*2,r*2,c) end
    end
    -- The light comes from above. Keep the bevel within the click bounds.
    function ui.box(x,y,a,b,c,r)
        if a<9 or b<11 or (r or 0)<4 then ui.rect(x,y,a,b,c) return end
        ui.rect(x,y+1,a,b-1,c)
        ui.rect(x+1,y,a-2,1.2,P.rim)
        ui.rect(x,y+b-2,a,2,P.low)
    end
    function ui.raised(x,y,a,b,c,edge)
        ui.rect(x+1,y+3,a-1,b,P.shadow)
        ui.rect(x,y,a,b,edge or P.edge)
        ui.rect(x+1,y+1,a-2,b-2,c)
        ui.rect(x+1,y+1,a-2,1.2,P.rim)
        ui.rect(x+1,y+2,a-2,math.min(9,b*.14),P.tint)
        ui.rect(x+1,y+b-3,a-2,2,P.low)
    end
    function ui.frame(x,y,a,b,c,edge,cut)
        if c~=P.well and c~=P.edit then
            ui.raised(x,y,a,b,c,edge)
            return
        end
        ui.rect(x,y,a,b,edge or P.edge)
        ui.rect(x+1,y+1,a-2,b-2,c)
        ui.rect(x+1,y+1,a-2,3,P.low)
        ui.rect(x+1,y+b-1,a-2,1,P.rim)
    end
    function ui.line(x,y,u,t,c,n)
        if useLine then
            canvas:K2_DrawLine(v(x0+x*k,y0+y*k),v(x0+u*k,y0+t*k),(n or 2)*k,c)
        end
    end
    function ui.paragraph(s,x,y,size,color,limit,lines,spacing)
        if not s or s=="" then return end
        size=math.max(size,L.low and 17.4 or 0)
        local n=utf8.len(s)
        if not n then return end
        local start=1
        for line=1,lines do
            if start>n then return end
            local used=0
            local stop=start
            while stop<=n do
                local cp=utf8.codepoint(s,utf8.offset(s,stop))
                local span=cp<=255 and 0.58 or 1
                if used+span>limit/size-0.5 then break end
                used=used+span
                stop=stop+1
            end
            local t=s:sub(utf8.offset(s,start),utf8.offset(s,stop)-1)
            if line==lines and stop<=n then t=t.."…" end
            ui.label(t,x,y+(line-1)*spacing,size,color,nil,limit)
            start=stop
        end
    end
    function ui.label(s,x,y,size,c,align,limit)
        size=math.max(size,L.low and 17.4 or 0)
        s=tostring(s):gsub("[%c]"," ")
        if s=="" then return end
        local function extent(str)
            return size*(metric and width(canvas,font,str)/em or approx(str))
        end
        if limit and extent(s)>limit then
            local lo,hi=0,utf8.len(s) or 0
            while lo<hi do
                local n=math.ceil((lo+hi)/2)
                if extent(s:sub(1,utf8.offset(s,n+1)-1).."…")<=limit then lo=n else hi=n-1 end
            end
            s=s:sub(1,utf8.offset(s,lo+1)-1).."…"
        end
        if align=="right" then x=x-extent(s) end
        local f=size*k/em
        canvas:K2_DrawText(font,s,v(x0+x*k,y0+y*k),v(f,f),c or P.txt,0.0,P.none,zero,
            align=="center",true,false,P.none)
    end
    -- Line symbols use a 24 x 24 grid. They remain crisp at UI scale changes.
    function ui.icon(id,x,y,size,c)
        local z=size/24
        local ox,oy=x-size/2,y-size/2
        local function path(...)
            local q={...}
            for i=3,#q,2 do ui.line(ox+q[i-2]*z,oy+q[i-1]*z,ox+q[i]*z,oy+q[i+1]*z,c,math.max(1.6,1.85*z)) end
        end
        if id=="build" then path(2,11,12,3,22,11) path(5,9,5,21,10,21,10,14,14,14,14,21,19,21,19,9)
        elseif id=="merge" then
            path(3,9,12,14,21,9,21,18,12,23,3,18,3,9)
            path(3,9,7,7) path(17,7,21,9) path(12,14,12,23)
            path(12,1,12,10) path(8,6,12,10,16,6)
        elseif id=="x" then path(5,5,19,19) path(5,19,19,5)
        elseif id=="left" then path(15,5,8,12,15,19)
        elseif id=="right" then path(9,5,16,12,9,19)
        elseif id=="plus" then path(5,12,19,12) path(12,5,12,19)
        elseif id=="minus" then path(5,12,19,12)
        elseif id=="check" then path(3,12,9,18,21,5)
        end
    end
    function ui.button(x,y,a,b,s,cmd,style,focus)
        local hover=cmd and ui.hit(x,y,a,b,cmd)
        local solid=style=="primary" or style=="warn"
        local chosen=style=="active"
        local fill=not cmd and P.well or hover and (solid and P.light or P.hover)
            or solid and (style=="warn" and P.gold or P.mint) or chosen and P.active or P.card
        local fg=not cmd and P.disabled or solid and P.ink or chosen and P.mint or hover and P.light or P.txt
        if cmd then
            ui.raised(x,y,a,b,fill,(chosen or hover or focus) and P.mint or solid and fill or P.edge)
            if chosen then ui.rect(x+1,y+b-3,a-2,3,P.mint) end
        else ui.box(x,y,a,b,fill,4) end
        if s:sub(1,1)=="@" then ui.icon(s:sub(2),x+a/2,y+b/2,18,fg)
        else ui.label(s,x+a/2,y+b/2,b>=48 and 18 or 16,fg,"center",a-10) end
        return hover
    end
    return ui
end
return C
