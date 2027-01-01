-- Universal GA Weather Gauge v0.5.2 Community Edition | X-Plane 12 / FlyWithLua NG+
-- Original standalone, read-only simulator instrument.
-- No telemetry, aircraft configuration, network or external library dependencies.
if not SUPPORTS_FLOATING_WINDOWS then
    logMsg("[GA Weather] Floating windows are unavailable; upgrade FlyWithLua NG+.")
    return
end
require("graphics")
local G = graphics
local prefix = "[GA Weather] "
local path = SCRIPT_DIRECTORY .. "/Universal_GA_Weather_Gauge.ini"
local defaults = {left=100, top=650, width=340, height=410, red=.17, green=.23, blue=.29, alpha=.48, visible=1, schema=3, pressure=0, temperature=0, rose=0, marker=0}
local cfg = {}
for k,v in pairs(defaults) do cfg[k]=v end
local function finite(v) return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function round(v) if v<0 then return -math.floor(-v+.5) end; return math.floor(v+.5) end
local loaded_schema=0
local function read_config(p)
    local f=io.open(p,"r")
    if not f then return false end
    for line in f:lines() do
        local k,s=line:match("^([a-z]+)=([^%s]+)$")
        local v=tonumber(s)
        if k and defaults[k]~=nil and finite(v) then cfg[k]=v end
        if k=="schema" and finite(v) then loaded_schema=v end
    end
    f:close()
    return true
end
if not read_config(path) then read_config(path..".bak") end
-- Migrate the original nearly opaque default, but keep deliberate custom settings.
if loaded_schema<2 and math.abs(cfg.alpha-.95)<.0001 then
    cfg.alpha=defaults.alpha
    if math.abs(cfg.red-.055)<.0001 and math.abs(cfg.green-.075)<.0001 and math.abs(cfg.blue-.095)<.0001 then
        cfg.red,cfg.green,cfg.blue=defaults.red,defaults.green,defaults.blue
    end
end
cfg.schema=3
cfg.pressure=cfg.pressure==1 and 1 or 0
cfg.temperature=clamp(round(cfg.temperature),0,2)
cfg.rose=cfg.rose==1 and 1 or 0
cfg.marker=cfg.marker==1 and 1 or 0
cfg.left=round(clamp(cfg.left,-32000,32000)); cfg.top=round(clamp(cfg.top,-32000,32000))
cfg.width=round(clamp(cfg.width,180,2000)); cfg.height=round(clamp(cfg.height,195,2000))
for _,k in ipairs({"red","green","blue","alpha"}) do cfg[k]=clamp(cfg[k],0,1) end
cfg.visible=cfg.visible==0 and 0 or 1
local keys={"left","top","width","height","red","green","blue","alpha","visible","schema","pressure","temperature","rose","marker"}
local function serialise()
    local lines={"# Universal GA Weather Gauge v0.5.2"}
    for _,k in ipairs(keys) do lines[#lines+1]=string.format("%s=%.5f",k,cfg[k]) end
    return table.concat(lines,"\n").."\n"
end
local last_saved=nil
local warned=false
local function save_config()
    local body=serialise()
    if last_saved==body then return end
    local f=io.open(path..".tmp","w")
    if not f then
        if not warned then logMsg(prefix.."Cannot write preferences."); warned=true end
        return
    end
    local wrote=f:write(body)
    local closed=f:close()
    if not wrote or not closed then os.remove(path..".tmp"); return end
    -- Windows cannot rename over an existing destination. Keep a recovery copy.
    os.remove(path..".bak")
    local previous=io.open(path,"r")
    if previous then
        previous:close()
        if not os.rename(path,path..".bak") then os.remove(path..".tmp"); return end
    end
    if os.rename(path..".tmp",path) then last_saved=body; warned=false
    else os.rename(path..".bak",path); logMsg(prefix.."Could not replace preferences.") end
end
-- FlyWithLua read-only bindings. All five are scalar floats, native XP12 datarefs.
dataref("UGWX041_heading", "sim/flightmodel/position/true_psi", "readonly")
dataref("UGWX041_winddir", "sim/weather/aircraft/wind_now_direction_degt", "readonly")
dataref("UGWX041_windms", "sim/weather/aircraft/wind_now_speed_msc", "readonly")
dataref("UGWX041_oat", "sim/weather/aircraft/temperature_ambient_deg_c", "readonly")
dataref("UGWX041_qnh", "sim/weather/aircraft/qnh_pas", "readonly")
-- Optional icing refs must not break the core gauge if unavailable.
-- FWL's dataref_table is only read here; no dataref writes.
local function optional_ref(name)
    local ok,ref=pcall(XPLMFindDataRef,name)
    if not ok or ref==nil or ref==false or ref==0 then return nil end
    local success,t=pcall(dataref_table,name)
    if success then return t end
end
local function value(t,i)
    if not t then return nil end
    local ok,v=pcall(function() return t[i or 0] end)
    if ok and finite(v) then return v end
end
-- Optional read-only navigation inputs. Do not write through dataref_table proxies.
local magnetic_heading=optional_ref("sim/flightmodel/position/mag_psi")
local ap_heading=optional_ref("sim/cockpit2/autopilot/heading_dial_deg_mag_pilot")
local hsi_source=optional_ref("sim/cockpit2/radios/actuators/HSI_source_select_pilot")
local hsi_obs=optional_ref("sim/cockpit2/radios/actuators/hsi_obs_deg_mag_pilot")
local engine_count=optional_ref("sim/aircraft/engine/acf_num_engines")
local engine_type=optional_ref("sim/aircraft/prop/acf_en_type")
local carb_ice=optional_ref("sim/flightmodel/engine/ENGN_crbice")
local surface_refs={}
for _,n in ipairs({"frm_ice","frm_ice2","tail_ice","tail_ice2"}) do
    surface_refs[#surface_refs+1]=optional_ref("sim/flightmodel/failures/"..n) or false
end
local function ice_state(tc, readings, low, high)
    local complete=#readings>0
    for _,v in ipairs(readings) do
        if finite(v) and v>=0 and v<=1 then
            if v>.001 then return "red" end
        else complete=false end
    end
    -- Temperature-only advisory: moisture/power not established. Not a forecast.
    if finite(tc) and tc>=low and tc<=high then return "amber" end
    return complete and finite(tc) and "grey" or "unknown"
end
local function icing(tc)
    local surfaces={}
    for i=1,4 do surfaces[i]=value(surface_refs[i]) or false end
    local air=ice_state(tc,surfaces,-40,2)
    local n=value(engine_count)
    if not n or n<0 or n>16 or n~=math.floor(n) then return "unknown",air end
    local carbs={};local unknown=false
    for i=0,n-1 do
        local et=value(engine_type,i)
        if et==0 then carbs[#carbs+1]=value(carb_ice,i) or false
        elseif et==nil or et<0 then unknown=true end
    end
    if #carbs==0 then return unknown and "unknown" or "hidden",air end
    if unknown then carbs[#carbs+1]=false end
    return ice_state(tc,carbs,-10,35),air
end
local function pressure_text(q,mode)
    if mode==1 then return q and string.format("%.2f",q/33.8638866667) or "--.--","INHG" end
    return q and string.format("%.1f",q) or "----.-","HPA"
end
local function temperature_text(tc,mode)
    local c=tc and string.format("%d*C",round(tc)) or "--*C"
    local f=tc and string.format("%d*F",round(tc*9/5+32)) or "--*F"
    if mode==1 then return c,nil elseif mode==2 then return f,nil end
    return c,f
end
local function direction(v)
    if finite(v) then return v%360 end
end
-- Use the aircraft's simultaneous true and magnetic heading to derive variation.
-- CRS is the native pilot HSI selected OBS, not GPS desired track or bearing.
local function selected_true(hdg)
    local mag=direction(value(magnetic_heading))
    if not hdg or not mag then return nil end
    local selected
    if cfg.marker==0 then selected=direction(value(ap_heading))
    else
        local source=value(hsi_source)
        if source~=0 and source~=1 and source~=2 and source~=3 then return nil end
        selected=direction(value(hsi_obs))
    end
    if selected then return direction(selected+hdg-mag) end
end
local function rose_offset(hdg)
    return cfg.rose==1 and hdg or 0
end
-- Gauge design-space hit rectangles, also used by the renderer.
local buttons={{70,23,122,40,"rose"},{198,23,250,40,"marker"}}
local function button_at(x,y,w,h)
    local s=math.min(w/320,h/390)
    local ox,oy=(w-320*s)/2,(h-390*s)/2
    local dx,dy=(x-ox)/s,(h-y-oy)/s
    for _,b in ipairs(buttons) do
        if dx>=b[1] and dx<=b[3] and dy>=b[2] and dy<=b[4] then return b[5] end
    end
end
local function weather()
    local speed = finite(UGWX041_windms) and UGWX041_windms>=0 and UGWX041_windms*1.94384449244 or nil
    local t = finite(UGWX041_oat) and UGWX041_oat>-273.15 and UGWX041_oat<100 and UGWX041_oat or nil
    local q = finite(UGWX041_qnh) and UGWX041_qnh>50000 and UGWX041_qnh<120000 and UGWX041_qnh/100 or nil
    return direction(UGWX041_heading),direction(UGWX041_winddir),speed,t,q
end
local function wind_components(hdg,wd,ws)
    if not finite(ws) or ws<0 then return nil,nil end
    if ws<.5 then return 0,0 end
    if not finite(hdg) or not finite(wd) then return nil,nil end
    local relative=math.rad((wd-hdg)%360)
    return ws*math.cos(relative),ws*math.sin(relative)
end
-- Compact original monoline vector alphabet. Coordinates form independent stroke paths.
-- Drawing all lettering as geometry avoids fixed-size bitmap font scaling.
local font={
 ["0"]="10 30 41 45 36 16 05 01 10",["1"]="01 20 26|06 46",
 ["2"]="01 10 30 41 42 04 06 46",["3"]="00 30 41 42 23|23 43 45 36 06",
 ["4"]="30 03 43|30 36",["5"]="40 00 03 33 44 45 36 06",
 ["6"]="40 10 01 05 16 36 45 44 33 03",["7"]="00 40 16",
 ["8"]="10 30 41 42 33 13 02 01 10|13 04 05 16 36 45 44 33",
 ["9"]="46 36 45 41 30 10 01 02 13 43",
 A="06 20 46|14 34",B="06 00 30 41 42 33 03|33 44 45 36 06",C="40 10 01 05 16 46",D="06 00 20 41 45 26 06",E="40 00 06 46|03 33",
 F="40 00 06|03 33",G="40 10 01 05 16 46 43 23",
 H="00 06|40 46|03 43",I="00 40|20 26|06 46",
 K="00 06|40 03 46",L="00 06 46",M="06 00 23 40 46",
 N="06 00 46 40",O="10 30 41 45 36 16 05 01 10",
 P="06 00 30 41 42 33 03",Q="10 30 41 45 36 16 05 01 10|34 46",
 R="06 00 30 41 42 33 03|23 46",S="40 10 01 02 13 33 44 45 36 06",
 T="00 40|20 26",U="00 05 16 36 45 40",V="00 26 40",
 W="00 16 23 36 40",X="00 46|40 06",Y="00 23 40|23 26",
 ["-"]="03 43",["."]="25 26",["/"]="06 40",["*"]="10 20 31 32 23 13 02 01 10",[" "]=""
}
local glyph={}
for ch,def in pairs(font) do
    local segments={}
    for stroke in def:gmatch("[^|]+") do
        local px,py
        for x,y in stroke:gmatch("(%d)(%d)") do
            x,y=tonumber(x),tonumber(y)
            if px then segments[#segments+1]={px,py,x,y} end
            px,py=x,y
        end
    end
    glyph[ch]=segments
end
local white={.97,.99,1}; local muted={.81,.87,.92}; local cyan={.32,.88,.98}; local pink={.96,.33,.86}; local border={.66,.75,.82}
local function colour(c,a) G.set_color(c[1],c[2],c[3],a or 1) end
local function layout(w,h)
    local s=math.min(w/320,h/390)
    return s,(w-320*s)/2,(h-390*s)/2
end
-- Screen-independent label geometry. Text remains upright, on either side of
-- the pointer; check its padded bounds against the aircraft and every rose label.
local function wind_label_position(wd,str)
    local a=math.rad(wd)
    local ux,uy=math.sin(a),-math.cos(a)
    local tx,ty=math.cos(a),math.sin(a)
    local function overlaps(x,y,hx,hy,bx,by,bhx,bhy)
        return math.abs(x-bx)<hx+bhx and math.abs(y-by)<hy+bhy
    end
    for _,height in ipairs({13,12,11,10,9,8}) do
        local hx=(#str*6-2)*height/12+2
        local hy=height/2+2
        local tangent=math.abs(tx)*hx+math.abs(ty)*hy+13.5
        for _,radius in ipairs({49,55,43,61,37,67,31,35,39,41,45,47,51,53,57,59,63,65,69}) do
            for _,side in ipairs({1,-1}) do
                local x=160+ux*radius+tx*tangent*side
                local y=141+uy*radius+ty*tangent*side
                local safe=(math.abs(x-160)+hx)^2+(math.abs(y-141)+hy)^2<=96^2
                safe=safe and not overlaps(x,y,hx,hy,160,139,23,23)
                if safe then
                    for b=0,330,30 do
                        local p=math.rad(b)
                        local bx,by=160+81*math.sin(p),141-81*math.cos(p)
                        if overlaps(x,y,hx,hy,bx,by,b%90==0 and 8 or 11,b%90==0 and 9 or 7) then
                            safe=false;break
                        end
                    end
                end
                if safe then return x,y-height/2,height end
            end
        end
    end
end
-- Cache the latest exact wind angle and string; pointer remains continuous.
local last_label_angle,last_label_string,last_label_x,last_label_y,last_label_size
local function label_position(wd,str)
    if wd~=last_label_angle or str~=last_label_string then
        last_label_angle,last_label_string=wd,str
        last_label_x,last_label_y,last_label_size=wind_label_position(wd,str)
    end
    return last_label_x,last_label_y,last_label_size
end
local wnd,settings,gesture
-- Hidden, session-only Northern Lights tribute. Uses wall-clock seconds,
-- independent of simulated time, aircraft data and the saved preferences.
local title_clicks,title_first,tribute_until=0,nil,nil
local function reset_title_clicks()
    title_clicks,title_first=0,nil
end
local function title_hit(x,y,w,h)
    local s,ox,oy=layout(w,h)
    local dx,dy=(x-ox)/s,(h-y-oy)/s
    return dx>=105 and dx<=215 and dy>=7 and dy<=22
end
local function count_title_click()
    local now=os.time()
    if not title_first or now<title_first or now-title_first>2 then
        title_clicks,title_first=0,now
    end
    title_clicks=title_clicks+1
    if title_clicks==3 then
        tribute_until=now+5
        reset_title_clicks()
    end
end
local function tribute_visible()
    if not tribute_until then return false end
    local now=os.time()
    if now>=tribute_until or now<tribute_until-5 then
        tribute_until=nil
        return false
    end
    return true
end
local function clear_tribute()
    reset_title_clicks()
    tribute_until=nil
end
local function geometry(handle)
    local l,t,r,b=float_wnd_get_geometry(handle)
    if finite(l) and finite(t) and finite(r) and finite(b) and r>l and t>b then return l,t,r,b end
end
local function capture()
    if not wnd then return end
    local l,t,r,b=geometry(wnd)
    if l then cfg.left=l;cfg.top=t;cfg.width=r-l;cfg.height=t-b end
end
local function set_bounds(l,t,w,h)
    if wnd then float_wnd_set_geometry(wnd,round(l),round(t),round(l+w),round(t-h)) end
end
-- Native undecorated window so there is no opaque X-Plane backing behind our alpha.
-- Native callback coordinates are bottom-left; gauge design is top-left.
function UGWX041_draw(handle,x,y)
    local l,t,r,b=geometry(handle)
    if not l then return end
    local w,h=r-l,t-b
    local s,ox,oy=layout(w,h)
    local white,muted,cyan,pink,border=white,muted,cyan,pink,border
    if .2126*cfg.red+.7152*cfg.green+.0722*cfg.blue>.48 then
        white={.05,.08,.12};muted={.15,.20,.26};cyan={.0,.30,.42};pink={.58,.04,.43};border={.27,.32,.36}
    end
    local function X(a) return x+ox+a*s end
    local function Y(a) return y+h-oy-a*s end
    local function line(a,b1,c,d,col,width)
        colour(col); G.set_width(math.max(1,width*s)); G.draw_line(X(a),Y(b1),X(c),Y(d))
    end
    local function poly(points,col,width)
        for i=1,#points-2,2 do line(points[i],points[i+1],points[i+2],points[i+3],col,width) end
    end
    local function tri(a,b1,c,d,e,f,col)
        colour(col); G.draw_triangle(X(a),Y(b1),X(c),Y(d),X(e),Y(f))
    end
    -- Restore the simulator-proven v0.3 line glyph renderer. Preserve scale.
    local function txt(str,cx,top,height,col,align)
        local k=height/6; local span=(#str*6-2)*k
        local start=align=="left" and cx or (align=="right" and cx-span or cx-span/2)
        colour(col); G.set_width(math.max(1,height*.12*s))
        for i=1,#str do
            local g=glyph[str:sub(i,i)] or glyph["-"]
            for _,v in ipairs(g) do
                local px=start+(i-1)*6*k
                G.draw_line(X(px+v[1]*k),Y(top+v[2]*k),X(px+v[3]*k),Y(top+v[4]*k))
            end
        end
    end
    local function circle(cx,cy,rad,col,width)
        local px,py=cx,cy-rad
        for a=3,360,3 do
            local theta=math.rad(a)
            local nx,ny=cx+rad*math.sin(theta),cy-rad*math.cos(theta)
            line(px,py,nx,ny,col,width); px,py=nx,ny
        end
    end
    local hdg,wd,ws,tc,q=weather()
    local offset=rose_offset(hdg)
    local function polar(a,radius)
        local theta=math.rad(a-offset)
        return 160+radius*math.sin(theta),141-radius*math.cos(theta)
    end
    XPLMSetGraphicsState(0,0,0,1,1,0,0)
    -- Frosted-glass approximation: single-layer translucent gradient, no scene blur.
    -- No stacked translucent fills; each strip uses the requested alpha exactly.
    local bands=48
    for i=0,bands-1 do
        local f=i/(bands-1)
        local lift=.105*f
        colour({clamp(cfg.red+lift,0,1),clamp(cfg.green+lift,0,1),clamp(cfg.blue+lift,0,1)},cfg.alpha)
        G.draw_rectangle(x,y+h*i/bands,x+w,y+h*(i+1)/bands)
    end
    -- Fine rim catches the light; alpha zero disables the rim as well.
    colour({.82,.91,.97},cfg.alpha*.72)
    G.set_width(math.max(1,s))
    G.draw_line(x,y+h-1,x+w,y+h-1)
    G.draw_line(x+1,y,x+1,y+h)
    colour({.56,.67,.77},cfg.alpha*.46)
    G.draw_line(x+w-1,y,x+w-1,y+h)
    G.draw_line(x,y+1,x+w,y+1)
    -- Fixed aspect compass; unused space remains the selected background.
    if tribute_visible() then
        -- Same title area, with small original four-point stars and a contrasting
        -- aurora tint. No changes below the header; no extra hit targets.
        local aurora=.2126*cfg.red+.7152*cfg.green+.0722*cfg.blue>.48
            and {.04,.37,.32} or {.36,1,.77}
        txt("NORTHERN LIGHTS EDITION",160,12,7.5,aurora)
        for _,cx in ipairs({65,255}) do
            poly({cx,7,cx+1.5,13,cx+6,15,cx+1.5,16.5,cx,22,
                  cx-1.5,16.5,cx-6,15,cx-1.5,13,cx,7},aurora,1)
        end
    else
        txt("GA WEATHER",160,11,10,white)
    end
    local amber=cfg.red*.2126+cfg.green*.7152+cfg.blue*.0722>.48 and {.55,.29,.02} or {1,.70,.18}
    txt(cfg.rose==1 and (hdg and "HDG TRUE" or "TN FALLBACK") or "NORTH TRUE",160,26,7,muted)
    for _,b in ipairs(buttons) do
        local x1,y1,x2,y2,key=b[1],b[2],b[3],b[4],b[5]
        local col=key=="marker" and amber or border
        poly({x1,y1,x2,y1,x2,y2,x1,y2,x1,y1},col,1)
        local label=key=="rose" and (cfg.rose==0 and "TN" or "HDG") or (cfg.marker==0 and "AP HDG" or "CRS")
        txt(label,(x1+x2)/2,y1+4,8,col)
    end
    circle(160,141,106,border,1.4)
    for a=0,355,5 do
        local len=a%30==0 and 10 or (a%10==0 and 6 or 3)
        local x1,y1=polar(a,104); local x2,y2=polar(a,104-len)
        line(x1,y1,x2,y2,white,a%30==0 and 1.5 or .8)
    end
    local card={[0]="N",[90]="E",[180]="S",[270]="W"}
    for a=0,330,30 do
        local px,py=polar(a,81)
        local label=card[a] or string.format("%02d",a/10)
        local height=card[a] and 13 or 9
        txt(label,px,py-height/2,height,white)
    end
    local carb,air=icing(tc)
    local palette={amber={1,.70,.18},red={1,.23,.22},grey={.50,.57,.63},unknown={.45,.50,.55}}
    local function ice_symbol(state,cx,carburettor)
        if state=="hidden" then return end
        local c=palette[state] or palette.unknown
        local cy=34
        local function stroke(x1,y1,x2,y2)
            line(cx+x1,cy+y1,cx+x2,cy+y2,c,1.8)
        end
        if carburettor then
            -- Venturi and butterfly valve.
            stroke(-13,-15,13,-15);stroke(-13,15,13,15)
            for _,side in ipairs({-1,1}) do
                stroke(side*10,-15,side*10,-7);stroke(side*10,-7,side*5,-1)
                stroke(side*5,-1,side*5,4);stroke(side*5,4,side*10,10)
                stroke(side*10,10,side*10,15)
            end
            stroke(-9,11,9,5)
        else
            for i=0,5 do
                local a=math.rad(i*60)
                local ux,uy=math.sin(a),-math.cos(a)
                local px,py=-uy,ux
                stroke(0,0,ux*15,uy*15)
                stroke(ux*10,uy*10,ux*6+px*5,uy*6+py*5)
                stroke(ux*10,uy*10,ux*6-px*5,uy*6-py*5)
            end
        end
        if state=="unknown" then stroke(-15,15,15,-15) end
    end
    ice_symbol(carb,34,true)
    ice_symbol(air,286,false)
    if hdg then
        local function bug(p,q1)
            local a=math.rad(hdg-offset)
            return 160+p*math.cos(a)-q1*math.sin(a),141+p*math.sin(a)+q1*math.cos(a)
        end
        local ax,ay=bug(-8,-106);local bx,by=bug(8,-106);local cx,cy=bug(8,-99)
        local dx,dy=bug(0,-91);local ex,ey=bug(-8,-99)
        tri(ax,ay,bx,by,cx,cy,pink);tri(ax,ay,cx,cy,ex,ey,pink);tri(ex,ey,cx,cy,dx,dy,pink)
    end
    -- Selected HDG outline or CRS arrow, distinct from the filled actual-heading bug.
    local selected=selected_true(hdg)
    if selected then
        local a=math.rad(selected-offset)
        local ca,sa=math.cos(a),math.sin(a)
        local function marker_poly(points)
            for i=1,#points,2 do
                local dx,dy=points[i],points[i+1]
                points[i],points[i+1]=160+dx*ca-dy*sa,141+dx*sa+dy*ca
            end
            poly(points,amber,1.7)
        end
        if cfg.marker==0 then
            marker_poly({-12,-106,12,-106,12,-98,0,-88,-12,-98,-12,-106})
        else
            -- Wider arrow shoulders retain shape even at the same bearing as actual HDG.
            marker_poly({-12,-94,0,-107,12,-94})
            marker_poly({0,-107,0,-88})
        end
    end
    -- Tail in the FROM sector, point inward (direction of airflow).
    if wd and ws and ws>=.5 then
        local px,py=polar(wd,29)
        local ax,ay=polar(wd-9,72)
        local bx,by=polar(wd+9,72)
        local shade={.03,.08,.12}
        poly({ax,ay,px,py,bx,by,ax,ay},shade,4)
        tri(ax,ay,bx,by,px,py,cyan)
        local str=string.format("%d KT",round(ws))
        local lx,ly,lh=label_position((wd-offset)%360,str)
        if lx then txt(str,lx,ly,lh,cyan)
        else
            -- Rare extreme-value fallback: fixed lower inner rose, no overlap
            -- with the aircraft marker; no numeric truncation.
            txt(str,160,189,10,cyan)
        end
    elseif ws and ws<.5 then
        txt("0 KT",160,184,12,cyan)
    elseif ws then
        txt(string.format("%d KT",round(ws)),160,184,12,cyan)
    end
    -- Rotate the original aircraft strokes about the fixed true-north rose centre.
    -- No heading available: omit the directional symbol, as with the heading bug.
    if hdg then
        local a=math.rad(hdg-offset)
        local c,sin_a=math.cos(a),math.sin(a)
        local function aircraft_poly(points,width)
            for i=1,#points,2 do
                local dx,dy=points[i]-160,points[i+1]-141
                points[i],points[i+1]=160+dx*c-dy*sin_a,141+dx*sin_a+dy*c
            end
            poly(points,white,width)
        end
        aircraft_poly({160,119,160,157},2.7)
        aircraft_poly({141,145,160,135,179,145},3)
        aircraft_poly({151,155,160,151,169,155},2.2)
    end
    -- Pressure display below the aircraft symbol, not pilot altimeter.
    line(18,255,302,255,border,1)
    txt("QNH",18,271,11,muted,"left")
    local qtext,qunit=pressure_text(q,cfg.pressure)
    txt(qtext,160,263,20,white)
    txt(qunit,302,271,10,muted,"right")
    line(18,297,302,297,border,1)
    local head,cross=wind_components(hdg,wd,ws)
    local along_label,along_value="HEAD/TAIL","-- KT"
    local cross_label,cross_value="XWIND","-- KT"
    if head then
        local n=round(head)
        along_label=n<0 and "TAILWIND" or (n>0 and "HEADWIND" or "HEAD/TAIL")
        along_value=string.format("%d KT",math.abs(n))
    end
    if cross then
        local n=round(cross)
        cross_label=n>0 and "XWIND R" or (n<0 and "XWIND L" or "XWIND")
        cross_value=string.format("%d KT",math.abs(n))
    end
    txt(along_label,18,306,9,muted,"left")
    txt(along_value,18,320,14,cyan,"left")
    txt(cross_label,18,343,9,muted,"left")
    txt(cross_value,18,357,14,cyan,"left")
    txt("OAT",302,306,9,muted,"right")
    local ta,tb=temperature_text(tc,cfg.temperature)
    txt(ta,302,322,tb and 12 or 17,cyan,"right")
    if tb then txt(tb,302,343,12,cyan,"right") end
    if head==nil or cross==nil or not tc or not q then txt("DATA N/A",160,378,7,pink)
    elseif ws and ws<.5 then txt("CALM",160,378,7,muted) end
    -- Resize grip always follows the actual window corner, even with letterboxing.
    colour(muted);G.set_width(1)
    local grip=math.min(18,math.max(10,15*s))
    for i=1,3 do local a=grip*i/3;G.draw_line(x+w-a,y+2,x+w-2,y+a) end
    G.set_width(1);G.set_color(1,1,1,1)
end
function UGWX041_click(handle,x,y,state)
    local l,t,r,b=geometry(handle)
    if not l then return end
    if state==1 then
        local w,h=r-l,t-b
        local button=button_at(x,y,w,h)
        if button then
            reset_title_clicks()
            gesture={kind="button",key=button}
            return
        end
        local title=title_hit(x,y,w,h)
        if not title then reset_title_clicks() end
        gesture={kind=(x>=w-22 and y<=22) and "resize" or "move",
                 sx=l+x,sy=b+y,l=l,t=t,r=r,b=b,title=title}
    elseif state==2 and gesture then
        if gesture.kind=="button" then return end
        local dx=l+x-gesture.sx;local dy=b+y-gesture.sy
        if gesture.title and (dx~=0 or dy~=0) then
            gesture.title=false
            reset_title_clicks()
        end
        if gesture.kind=="resize" then
            set_bounds(gesture.l,gesture.t,clamp(gesture.r-gesture.l+dx,180,2000),clamp(gesture.t-gesture.b-dy,195,2000))
        else set_bounds(gesture.l+dx,gesture.t+dy,gesture.r-gesture.l,gesture.t-gesture.b) end
    elseif state==3 then
        if gesture and gesture.kind=="button" and button_at(x,y,r-l,t-b)==gesture.key then
            cfg[gesture.key]=1-cfg[gesture.key]
        elseif gesture and gesture.kind=="move" and gesture.title then
            if title_hit(x,y,r-l,t-b) and l+x==gesture.sx and b+y==gesture.sy then
                count_title_click()
            else
                reset_title_clicks()
            end
        end
        gesture=nil;capture();save_config()
    end
end
function UGWX041_closed()
    clear_tribute()
    wnd=nil;gesture=nil;cfg.visible=0;save_config()
end
local function open_gauge()
    if wnd then return end
    wnd=float_wnd_create(cfg.width,cfg.height,2,false)
    if not wnd then logMsg(prefix.."Cannot create gauge."); return end
    set_bounds(cfg.left,cfg.top,cfg.width,cfg.height)
    float_wnd_set_ondraw(wnd,"UGWX041_draw")
    float_wnd_set_onclick(wnd,"UGWX041_click")
    float_wnd_set_onclose(wnd,"UGWX041_closed")
    cfg.visible=1
end
function UGWX041_toggle()
    if wnd then
        clear_tribute()
        capture();local old=wnd;wnd=nil;gesture=nil;cfg.visible=0
        float_wnd_destroy(old)
    else open_gauge() end
    save_config()
end
function UGWX041_reset_position()
    local screen_h=finite(SCREEN_HIGHT) and SCREEN_HIGHT or 800
    cfg.left=50;cfg.top=math.min(650,screen_h-30);cfg.width=340;cfg.height=410
    if not wnd then open_gauge() else set_bounds(cfg.left,cfg.top,cfg.width,cfg.height) end
    capture();save_config()
end
-- Separate native-decorated settings window; the instrument remains uncluttered.
function UGWX041_settings_build()
    imgui.TextUnformatted("Frosted glass tint and opacity")
    local changed,v
    for _,k in ipairs({"red","green","blue","alpha"}) do
        changed,v=imgui.SliderFloat(k,cfg[k],0,1,"%.2f")
        if changed then cfg[k]=clamp(v,0,1) end
    end
    if imgui.Button("QNH: "..(cfg.pressure==0 and "hPa" or "inHg").." (switch)") then
        cfg.pressure=1-cfg.pressure
    end
    local modes={[0]="Celsius + Fahrenheit",[1]="Celsius",[2]="Fahrenheit"}
    if imgui.Button("OAT: "..modes[cfg.temperature].." (switch)") then
        cfg.temperature=(cfg.temperature+1)%3
    end
    if imgui.Button("Default colours") then
        for _,k in ipairs({"red","green","blue","alpha"}) do cfg[k]=defaults[k] end
    end
    if imgui.Button("Reset gauge position and size") then UGWX041_reset_position() end
    imgui.TextUnformatted("Click TN/HDG and AP HDG/CRS on the gauge to change display modes.")
    imgui.TextUnformatted("Drag gauge to move; bottom-right grip to resize.")
    imgui.TextUnformatted("Components use actual heading. L/R = wind from left/right.")
    imgui.TextUnformatted("Amber: temperature caution. Red: simulated ice.")
    imgui.TextUnformatted("Grey slash: unknown. Carb hidden if not applicable.")
    imgui.TextUnformatted("Preferences save automatically.")
end
function UGWX041_settings_closed() settings=nil;save_config() end
function UGWX041_settings()
    if settings then return end
    settings=float_wnd_create(440,325,1,true)
    if settings then
        float_wnd_set_title(settings,"GA Weather - Settings")
        float_wnd_set_imgui_builder(settings,"UGWX041_settings_build")
        float_wnd_set_onclose(settings,"UGWX041_settings_closed")
    end
end
local pending=nil
function UGWX041_tick()
    capture()
    local body=serialise()
    if body==pending and not gesture then save_config() end
    pending=body
end
add_macro("GA Weather: Show / hide","UGWX041_toggle()")
add_macro("GA Weather: Settings","UGWX041_settings()")
add_macro("GA Weather: Reset position","UGWX041_reset_position()")
create_command("universal_ga/weather/toggle","GA Weather: Show / hide","UGWX041_toggle()","","")
create_command("universal_ga/weather/settings","GA Weather: Settings","UGWX041_settings()","","")
do_often("UGWX041_tick()")
if cfg.visible==1 then open_gauge() end
logMsg(prefix.."v0.5.2 loaded; read-only XP12 local weather.")
