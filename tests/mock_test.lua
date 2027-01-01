-- Standalone Lua mock test. Not a simulator or graphics driver test.
local root=arg[1] or "."
SUPPORTS_FLOATING_WINDOWS=true
SCRIPT_DIRECTORY=assert(os.getenv("UGWX_TEST_DIR"))
SCREEN_HIGHT=900
local refs,windows,macros,commands={},{},{},{}
local messages={}
local vals={true_psi=45,wind_now_direction_degt=309,wind_now_speed_msc=9.774,temperature_ambient_deg_c=-10,qnh_pas=101320}
local ice_refs={
 ["sim/flightmodel/position/mag_psi"]={[0]=35},
 ["sim/cockpit2/autopilot/heading_dial_deg_mag_pilot"]={[0]=90},
 ["sim/cockpit2/radios/actuators/HSI_source_select_pilot"]={[0]=0},
 ["sim/cockpit2/radios/actuators/hsi_obs_deg_mag_pilot"]={[0]=180},

 ["sim/aircraft/engine/acf_num_engines"]={[0]=2},
 ["sim/aircraft/prop/acf_en_type"]={[0]=0,[1]=0},
 ["sim/flightmodel/engine/ENGN_crbice"]={[0]=0,[1]=0},
 ["sim/flightmodel/failures/frm_ice"]={[0]=0},
 ["sim/flightmodel/failures/frm_ice2"]={[0]=0},
 ["sim/flightmodel/failures/tail_ice"]={[0]=0},
 ["sim/flightmodel/failures/tail_ice2"]={[0]=0}
}
function XPLMFindDataRef(name) return ice_refs[name] and name or nil end
function dataref_table(name) return assert(ice_refs[name]) end
function logMsg(s) messages[#messages+1]=s end
function dataref(k,p,mode)
    assert(mode=="readonly")
    local tail=p:match("/([^/]+)$");assert(vals[tail]~=nil)
    refs[k]=p;_G[k]=vals[tail]
end
local draws,lines=0,0
local function coord(...) for _,v in ipairs({...}) do assert(type(v)=="number" and v==v and math.abs(v)<100000) end;draws=draws+1 end
graphics={set_color=coord,set_width=coord,draw_line=function(...) lines=lines+1;coord(...) end,draw_triangle=coord,draw_rectangle=coord}
package.preload.graphics=function() return graphics end
function XPLMSetGraphicsState(...) end
function float_wnd_create(w,h,d,i)
    local o={l=0,t=h,r=w,b=0,d=d,i=i};windows[#windows+1]=o;return o
end
function float_wnd_get_geometry(o) assert(not o.destroyed);return o.l,o.t,o.r,o.b end
function float_wnd_set_geometry(o,l,t,r,b) assert(not o.destroyed and r>l and t>b);o.l,o.t,o.r,o.b=l,t,r,b end
function float_wnd_set_ondraw(o,s) o.draw=s end
function float_wnd_set_onclick(o,s) o.click=s end
function float_wnd_set_onclose(o,s) o.close=s end
function float_wnd_set_imgui_builder(o,s) o.builder=s end
function float_wnd_set_title(o,s) o.title=s end
function float_wnd_destroy(o) o.destroyed=true;if o.close then _G[o.close]() end end
function add_macro(n,s) macros[n]=s end
function create_command(n,d,b,c,e) commands[n]=b end
function do_often(s) assert(s=="UGWX041_tick()") end
imgui={TextUnformatted=function() end,SliderFloat=function(k,v) return false,v end,Button=function() return false end}
local oldfile=assert(io.open(SCRIPT_DIRECTORY.."/Universal_GA_Weather_Gauge.ini","w"))
oldfile:write("alpha=0.95000\nred=0.05500\ngreen=0.07500\nblue=0.09500\n")
oldfile:close()
dofile(root.."/Universal_GA_Weather_Gauge_v0.5.2.lua")
local function upvalue(fn,name)
    for i=1,50 do local k,v=debug.getupvalue(fn,i);if not k then break end;if k==name then return v end end
    error("missing upvalue "..name)
end
local label=upvalue(UGWX041_draw,"label_position")
local place=upvalue(label,"wind_label_position")
local min,max=99,0
for a=0,359 do
    for _,str in ipairs({"1 KT","25 KT","100 KT","999 KT"}) do
        local x,y,h=place(a,str)
        assert(x and y and h,"no speed label: "..a.." "..str)
        assert(x>64 and x<256 and y>45 and y<237)
        min=math.min(min,h);max=math.max(max,h)
    end
end
print("PASS: 1,440 wind-angle/label geometry cases, label heights "..min.."–"..max)
local ice=upvalue(UGWX041_draw,"icing")
local function checkice(temp,expected_carb,expected_air)
    local carb,air=ice(temp);assert(carb==expected_carb and air==expected_air,carb.."/"..air)
end
checkice(7,"amber","grey")
checkice(-5,"amber","amber")
checkice(40,"grey","grey")
ice_refs["sim/flightmodel/engine/ENGN_crbice"][1]=.02
ice_refs["sim/flightmodel/failures/tail_ice2"][0]=.01
checkice(40,"red","red")
ice_refs["sim/flightmodel/engine/ENGN_crbice"][1]=0
ice_refs["sim/flightmodel/failures/tail_ice2"][0]=nil
checkice(40,"grey","unknown")
ice_refs["sim/aircraft/prop/acf_en_type"][0]=1
ice_refs["sim/aircraft/prop/acf_en_type"][1]=9
checkice(7,"hidden","unknown")
ice_refs["sim/aircraft/prop/acf_en_type"][0]=0
ice_refs["sim/flightmodel/failures/tail_ice2"][0]=0
local pressure=upvalue(UGWX041_draw,"pressure_text")
local temp=upvalue(UGWX041_draw,"temperature_text")
local q,u=pressure(1013.25,1);assert(q=="29.92" and u=="INHG")
q,u=pressure(1013.2,0);assert(q=="1013.2" and u=="HPA")
local a,b=temp(-10,0);assert(a=="-10*C" and b=="14*F")
a,b=temp(-10,1);assert(a=="-10*C" and b==nil)
a,b=temp(-10,2);assert(a=="14*F" and b==nil)
local weather=upvalue(UGWX041_draw,"weather")
local components=upvalue(UGWX041_draw,"wind_components")
local function component(h,d,s,expected_h,expected_x)
    local a,b=components(h,d,s)
    assert(math.abs(a-expected_h)<.0001 and math.abs(b-expected_x)<.0001)
end
component(0,0,20,20,0)
component(0,180,20,-20,0)
component(0,90,20,0,20)
component(0,270,20,0,-20)
component(90,135,20,math.sqrt(200),math.sqrt(200))
component(350,10,20,20*math.cos(math.rad(20)),20*math.sin(math.rad(20)))
component(nil,nil,0,0,0)
assert(components(nil,90,20)==nil)
local ini=SCRIPT_DIRECTORY.."/Universal_GA_Weather_Gauge.ini"

local hd,wd,ws,tc,q=weather()
assert(hd==45 and wd==309 and math.abs(ws-19)<.01 and tc==-10 and q==1013.2)
UGWX041_tick();UGWX041_tick()
local f=assert(io.open(ini,"r"));local migrated=f:read("*a");f:close();assert(migrated:find("alpha=0.48000",1,true) and migrated:find("schema=3.00000",1,true))
local w=windows[1];assert(w and w.d==2 and w.i==false)
assert(refs.UGWX041_qnh=="sim/weather/aircraft/qnh_pas")
assert(#windows==1 and w.r-w.l==340 and w.t-w.b==410)
assert(macros["GA Weather: Settings"] and commands["universal_ga/weather/toggle"])
_G[w.draw](w,w.l,w.b);assert(draws>300 and lines>400,"text line glyphs must render")
-- Position and corner geometry checks.
local l,t,r,b=float_wnd_get_geometry(w)
_G[w.click](w,100,100,1);_G[w.click](w,125,120,2);_G[w.click](w,100,100,3)
assert(w.l==l+25 and w.t==t+20)
local oldw,oldh=w.r-w.l,w.t-w.b
_G[w.click](w,oldw-5,5,1);_G[w.click](w,oldw+55,-25,2);_G[w.click](w,w.r-w.l-5,5,3)
assert(w.r-w.l==oldw+60 and w.t-w.b==oldh+30)
for _,size in ipairs({{180,195},{1200,300},{300,1200},{2000,2000}}) do
    float_wnd_set_geometry(w,25,2100,25+size[1],2100-size[2]);_G[w.draw](w,w.l,w.b)
end
-- Calm, invalid and wrap-around values must render without exceptions.
UGWX041_windms=0;UGWX041_heading=359.9;UGWX041_winddir=360;_G[w.draw](w,w.l,w.b)
UGWX041_windms=-1;UGWX041_winddir=0/0;UGWX041_heading=nil;UGWX041_oat=math.huge;UGWX041_qnh=0
_G[w.draw](w,w.l,w.b)
UGWX041_settings();assert(windows[2].i);UGWX041_settings_build()
imgui.SliderFloat=function(k,v) if k=="alpha" then return true,.75 end;return false,v end
UGWX041_settings_build();UGWX041_tick();UGWX041_tick()
imgui.Button=function(label) return label:match("^QNH:") or label:match("^OAT:") end
UGWX041_settings_build()
UGWX041_settings_build()
UGWX041_settings_build()
imgui.Button=function() return false end
UGWX041_tick();UGWX041_tick()

local cfg=assert(io.open(SCRIPT_DIRECTORY.."/Universal_GA_Weather_Gauge.ini","r"));local body=cfg:read("*a");cfg:close();assert(body:find("alpha=0.75000",1,true) and body:find("pressure=1.00000",1,true) and body:find("temperature=0.00000",1,true))
UGWX041_reset_position();assert(w.r-w.l==340 and w.t-w.b==410)
UGWX041_toggle();assert(w.destroyed)
UGWX041_toggle();assert(windows[3] and not windows[3].destroyed)
UGWX041_tick();UGWX041_tick()
-- Reload uses saved geometry and preferences.
local w2=windows[3];float_wnd_set_geometry(w2,77,600,477,105);UGWX041_tick();UGWX041_tick()
dofile(root.."/Universal_GA_Weather_Gauge_v0.5.2.lua")
assert(windows[4].l==77 and windows[4].t==600 and windows[4].r==477 and windows[4].b==105)
print("PASS: unit conversion and switching, icing state and applicability, component cardinal and diagonal maths, opacity migration, read-only bindings, callbacks, geometry move/resize, four extreme sizes, calm/invalid rendering, settings, saved geometry, toggle and reload ("..draws.." mock draw calls)")

-- Navigation and orientation tests with the genuine optional-input mock proxies.
local draw=UGWX041_draw
local selected=upvalue(draw,"selected_true")
local offset=upvalue(draw,"rose_offset")
local cfg=upvalue(draw,"cfg")
local navmag=ice_refs["sim/flightmodel/position/mag_psi"]
local navhdg=ice_refs["sim/cockpit2/autopilot/heading_dial_deg_mag_pilot"]
local hsi=ice_refs["sim/cockpit2/radios/actuators/HSI_source_select_pilot"]
local obs=ice_refs["sim/cockpit2/radios/actuators/hsi_obs_deg_mag_pilot"]
local click=UGWX041_click
local w=windows[4]
assert(cfg.rose==0 and cfg.marker==0)
assert(selected(45)==100 and offset(45)==0)
navmag[0]=350;navhdg[0]=355;assert(selected(5)==10)
navmag[0]=10;navhdg[0]=5;assert(selected(350)==345)
navhdg[0]=nil;assert(selected(350)==nil);navhdg[0]=90
navmag[0]=nil;assert(selected(45)==nil);navmag[0]=35
assert(selected(nil)==nil)
local function localpos(dx,dy,w,h)
    local s=math.min(w/320,h/390)
    return (w-320*s)/2+dx*s,h-(h-390*s)/2-dy*s
end
for _,size in ipairs({{180,195},{340,410},{1200,300},{300,1200},{2000,2000}}) do
    local width,height=table.unpack(size)
    float_wnd_set_geometry(w,25,2100,25+width,2100-height)
    local x,y=localpos(96,31,width,height)
    local m,n=localpos(224,31,width,height)
    local orig=cfg.rose
    click(w,x,y,1);click(w,x,y,2);click(w,x,y,3)
    assert(cfg.rose==1-orig)
    assert(w.r-w.l==width and w.t-w.b==height and w.l==25 and w.t==2100)
    click(w,x,y,1);click(w,m,n,3);assert(cfg.rose==1-orig and cfg.marker==0)
    click(w,m,n,1);click(w,m,n,3);assert(cfg.marker==1)
    for source=0,3 do hsi[0]=source;obs[0]=source*40;assert(selected(45)==source*40+10) end
    hsi[0]=4;assert(selected(45)==nil);hsi[0]=nil;assert(selected(45)==nil);hsi[0]=0
    obs[0]=nil;assert(selected(45)==nil);obs[0]=180
    assert(offset(90)==(cfg.rose==1 and 90 or 0) and offset(nil)==0)
    click(w,m,n,1);click(w,m,n,3);assert(cfg.marker==0)
end
-- Draw with unique colors to measure real geometry, not merely helper return values.
local triangles,strokes,labels={}, {}, {}
local color
local g={set_color=graphics.set_color,draw_triangle=graphics.draw_triangle,draw_line=graphics.draw_line}
graphics.set_color=function(r,g1,b,a) color={r,g1,b,a};g.set_color(r,g1,b,a) end
graphics.draw_triangle=function(...) triangles[#triangles+1]={color,{...}};g.draw_triangle(...) end
graphics.draw_line=function(...) strokes[#strokes+1]={color,{...}};g.draw_line(...) end
float_wnd_set_geometry(w,0,390,320,0)
UGWX041_windms=10;UGWX041_winddir=90;UGWX041_oat=7;UGWX041_qnh=101325
local function near(a,b) return math.abs(a-b)<1e-7 end
local function polar(a,r) return 160+r*math.sin(math.rad(a)),249+r*math.cos(math.rad(a)) end
local function check_point(seq,col,x,y)
    for _,item in ipairs(seq) do
        local c,p=item[1],item[2]
        if near(c[1],col[1]) and near(c[2],col[2]) and near(c[3],col[3]) then
            for i=1,#p,2 do if near(p[i],x) and near(p[i+1],y) then return true end end
        end
    end
    return false
end
for mode=0,1 do
 cfg.rose=mode
 for marker=0,1 do
  cfg.marker=marker
  for hdg=0,359 do
    UGWX041_heading=hdg;navmag[0]=(hdg-10)%360;navhdg[0]=100;obs[0]=200;hsi[0]=0
    triangles,strokes={},{}
    draw(w,0,0)
    local o=mode==1 and hdg or 0
    local x,y=polar(hdg-o,91)
    assert(check_point(triangles,{.96,.33,.86},x,y),"actual bug")
    x,y=polar(90-o,29);assert(check_point(triangles,{.32,.88,.98},x,y),"wind tip")
    x,y=polar(hdg-o,22);assert(check_point(strokes,{.97,.99,1},x,y),"aircraft nose")
    x,y=polar((marker==0 and 110 or 210)-o,88)
    assert(check_point(strokes,{1,.70,.18},x,y),"selected marker")
  end
 end
end
-- Missing heading falls back to true north and omits both heading markers.
UGWX041_heading=nil;triangles,strokes={},{};draw(w,0,0)
local x,y=polar(90,29);assert(check_point(triangles,{.32,.88,.98},x,y))
for _,item in ipairs(triangles) do assert(not near(item[1][1],.96) or not near(item[1][2],.33)) end
cfg.rose=1;cfg.marker=1;UGWX041_tick();UGWX041_tick()
dofile(root.."/Universal_GA_Weather_Gauge_v0.5.2.lua")
local restored=upvalue(UGWX041_draw,"cfg")
assert(restored.rose==1 and restored.marker==1)
print("PASS: 1,440 complete heading/mode/source draw cases; magnetic conversion, active HSI, missing refs, five window sizes, click/release isolation, settings persistence")

-- Northern Lights tribute: deterministic wall-clock and real draw-colour tests.
local real_time=os.time
local clock=100
os.time=function() return clock end
local w=upvalue(UGWX041_toggle,"wnd")
local draw,click=UGWX041_draw,UGWX041_click
local visible=upvalue(draw,"tribute_visible")
local cfg=upvalue(draw,"cfg")
local function titleclick(w)
    local x,y=localpos(160,15,w.r-w.l,w.t-w.b)
    click(w,x,y,1);click(w,x,y,3)
end
local function has_aurora(w)
    strokes={};draw(w,0,0)
    for _,item in ipairs(strokes) do
        local c=item[1]
        if near(c[1],.36) and near(c[2],1) and near(c[3],.77) then return true end
        if near(c[1],.04) and near(c[2],.37) and near(c[3],.32) then return true end
    end
    return false
end
for _,size in ipairs({{180,195},{340,410},{1200,300},{300,1200},{2000,2000}}) do
    local width,height=table.unpack(size)
    float_wnd_set_geometry(w,25,2100,25+width,2100-height)
    assert(not has_aurora(w))
    titleclick(w);assert(not visible());titleclick(w);assert(not visible())
    titleclick(w);assert(visible() and has_aurora(w))
    assert(w.l==25 and w.t==2100 and w.r-w.l==width and w.t-w.b==height)
    clock=clock+4;assert(visible())
    clock=clock+1;assert(not visible() and not has_aurora(w))
end
-- Slow clicks do not accumulate.
titleclick(w);clock=clock+3;titleclick(w);titleclick(w);assert(not visible())
-- A real move from the title must still move the window, and breaks the click sequence.
local x,y=localpos(160,15,w.r-w.l,w.t-w.b)
local old_l,old_t=w.l,w.t
click(w,x,y,1);click(w,x+25,y+20,2);click(w,x,y,3)
assert(w.l==old_l+25 and w.t==old_t+20)
titleclick(w);titleclick(w);assert(not visible())
-- A normal mode button breaks the sequence and still toggles.
local x,y=localpos(96,31,w.r-w.l,w.t-w.b)
local rose=cfg.rose
click(w,x,y,1);click(w,x,y,3);assert(cfg.rose==1-rose)
titleclick(w);assert(not visible())
-- Release away from original title point cannot be a click.
local x,y=localpos(160,15,w.r-w.l,w.t-w.b)
click(w,x,y,1);click(w,x+10,y,3)
titleclick(w);titleclick(w);assert(not visible())
titleclick(w);assert(visible())
-- Both contrast palettes, without persisting a tribute flag.
cfg.red,cfg.green,cfg.blue=.1,.2,.3;assert(has_aurora(w))
cfg.red,cfg.green,cfg.blue=.9,.9,.9;assert(has_aurora(w))
UGWX041_toggle();assert(not visible())
UGWX041_toggle();w=upvalue(UGWX041_toggle,"wnd");assert(not visible() and not has_aurora(w))
os.time=real_time
print("PASS: hidden triple-click across five sizes, title rendering, 5-second timeout, slow clicks, drag, release, mode button, two contrast palettes and hide/show reset")
