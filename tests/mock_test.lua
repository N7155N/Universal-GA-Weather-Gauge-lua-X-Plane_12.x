-- Standalone Lua mock test. Not a simulator or graphics driver test.
local root=arg[1] or "."
SUPPORTS_FLOATING_WINDOWS=true
SCRIPT_DIRECTORY=assert(os.getenv("UGWX_TEST_DIR"))
SCREEN_HIGHT=900
local refs,windows,macros,commands={},{},{},{}
local messages={}
local vals={true_psi=45,wind_now_direction_degt=309,wind_now_speed_msc=9.774,temperature_ambient_deg_c=-10,qnh_pas=101320}
local ice_refs={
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
local draws=0
local function coord(...) for _,v in ipairs({...}) do assert(type(v)=="number" and v==v and math.abs(v)<100000) end;draws=draws+1 end
graphics={set_color=coord,set_width=coord,draw_line=coord,draw_triangle=coord,draw_rectangle=coord}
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
function do_often(s) assert(s=="UGWX04_tick()") end
imgui={TextUnformatted=function() end,SliderFloat=function(k,v) return false,v end,Button=function() return false end}
local oldfile=assert(io.open(SCRIPT_DIRECTORY.."/Universal_GA_Weather_Gauge.ini","w"))
oldfile:write("alpha=0.95000\nred=0.05500\ngreen=0.07500\nblue=0.09500\n")
oldfile:close()
dofile(root.."/Universal_GA_Weather_Gauge_v0.4.lua")
local function upvalue(fn,name)
    for i=1,50 do local k,v=debug.getupvalue(fn,i);if not k then break end;if k==name then return v end end
    error("missing upvalue "..name)
end
local label=upvalue(UGWX04_draw,"label_position")
local place=upvalue(label,"wind_label_position")
local stroke=upvalue(UGWX04_draw,"stroke_quad")
local min,max=99,0
for a=0,359 do
    for _,str in ipairs({"1 KT","25 KT","100 KT","999 KT"}) do
        local x,y,h=place(a,str)
        assert(x and y and h,"no speed label: "..a.." "..str)
        assert(x>64 and x<256 and y>45 and y<237)
        min=math.min(min,h);max=math.max(max,h)
    end
end
local x1,y1,x2,y2,x3,y3,x4,y4=stroke(0,0,100,0,5)
assert(math.abs(y1-y2)==5 and math.abs(x1-x4)==105)
local a,b,c,d=stroke(0,0,200,0,10);assert(math.abs(b-d)==10)
print("PASS: 1,440 wind-angle/label geometry cases, font scale geometry, label heights "..min.."–"..max)
local ice=upvalue(UGWX04_draw,"icing")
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
local pressure=upvalue(UGWX04_draw,"pressure_text")
local temp=upvalue(UGWX04_draw,"temperature_text")
local q,u=pressure(1013.25,1);assert(q=="29.92" and u=="INHG")
q,u=pressure(1013.2,0);assert(q=="1013.2" and u=="HPA")
local a,b=temp(-10,0);assert(a=="-10*C" and b=="14*F")
a,b=temp(-10,1);assert(a=="-10*C" and b==nil)
a,b=temp(-10,2);assert(a=="14*F" and b==nil)
local weather=upvalue(UGWX04_draw,"weather")
local components=upvalue(UGWX04_draw,"wind_components")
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
UGWX04_tick();UGWX04_tick()
local f=assert(io.open(ini,"r"));local migrated=f:read("*a");f:close();assert(migrated:find("alpha=0.48000",1,true) and migrated:find("schema=3.00000",1,true))
local w=windows[1];assert(w and w.d==2 and w.i==false)
assert(refs.UGWX04_qnh=="sim/weather/aircraft/qnh_pas")
assert(#windows==1 and w.r-w.l==340 and w.t-w.b==410)
assert(macros["GA Weather: Settings"] and commands["universal_ga/weather/toggle"])
_G[w.draw](w,w.l,w.b);assert(draws>300)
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
UGWX04_windms=0;UGWX04_heading=359.9;UGWX04_winddir=360;_G[w.draw](w,w.l,w.b)
UGWX04_windms=-1;UGWX04_winddir=0/0;UGWX04_heading=nil;UGWX04_oat=math.huge;UGWX04_qnh=0
_G[w.draw](w,w.l,w.b)
UGWX04_settings();assert(windows[2].i);UGWX04_settings_build()
imgui.SliderFloat=function(k,v) if k=="alpha" then return true,.75 end;return false,v end
UGWX04_settings_build();UGWX04_tick();UGWX04_tick()
imgui.Button=function(label) return label:match("^QNH:") or label:match("^OAT:") end
UGWX04_settings_build()
UGWX04_settings_build()
UGWX04_settings_build()
imgui.Button=function() return false end
UGWX04_tick();UGWX04_tick()

local cfg=assert(io.open(SCRIPT_DIRECTORY.."/Universal_GA_Weather_Gauge.ini","r"));local body=cfg:read("*a");cfg:close();assert(body:find("alpha=0.75000",1,true) and body:find("pressure=1.00000",1,true) and body:find("temperature=0.00000",1,true))
UGWX04_reset_position();assert(w.r-w.l==340 and w.t-w.b==410)
UGWX04_toggle();assert(w.destroyed)
UGWX04_toggle();assert(windows[3] and not windows[3].destroyed)
UGWX04_tick();UGWX04_tick()
-- Reload uses saved geometry and preferences.
local w2=windows[3];float_wnd_set_geometry(w2,77,600,477,105);UGWX04_tick();UGWX04_tick()
dofile(root.."/Universal_GA_Weather_Gauge_v0.4.lua")
assert(windows[4].l==77 and windows[4].t==600 and windows[4].r==477 and windows[4].b==105)
print("PASS: unit conversion and switching, icing state and applicability, component cardinal and diagonal maths, opacity migration, read-only bindings, callbacks, geometry move/resize, four extreme sizes, calm/invalid rendering, settings, saved geometry, toggle and reload ("..draws.." mock draw calls)")
