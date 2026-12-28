-- Standalone Lua mock test. Not a simulator or graphics driver test.
local root=arg[1] or "."
SUPPORTS_FLOATING_WINDOWS=true
SCRIPT_DIRECTORY=assert(os.getenv("UGWX_TEST_DIR"))
SCREEN_HIGHT=900
local refs,windows,macros,commands={},{},{},{}
local messages={}
local vals={true_psi=45,wind_now_direction_degt=309,wind_now_speed_msc=9.774,temperature_ambient_deg_c=-10,qnh_pas=101320}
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
function do_often(s) assert(s=="UGWX01_tick()") end
imgui={TextUnformatted=function() end,SliderFloat=function(k,v) return false,v end,Button=function() return false end}
dofile(root.."/Universal_GA_Weather_Gauge_v0.1.lua")
local function upvalue(fn,name)
    for i=1,50 do local k,v=debug.getupvalue(fn,i);if not k then break end;if k==name then return v end end
    error("missing upvalue "..name)
end
local weather=upvalue(UGWX01_draw,"weather")
local hd,wd,ws,tc,q=weather()
assert(hd==45 and wd==309 and math.abs(ws-19)<.01 and tc==-10 and q==1013.2)
local w=windows[1];assert(w and w.d==2 and w.i==false)
assert(refs.UGWX01_qnh=="sim/weather/aircraft/qnh_pas")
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
UGWX01_windms=0;UGWX01_heading=359.9;UGWX01_winddir=360;_G[w.draw](w,w.l,w.b)
UGWX01_windms=-1;UGWX01_winddir=0/0;UGWX01_heading=nil;UGWX01_oat=math.huge;UGWX01_qnh=0
_G[w.draw](w,w.l,w.b)
UGWX01_settings();assert(windows[2].i);UGWX01_settings_build()
imgui.SliderFloat=function(k,v) if k=="alpha" then return true,.75 end;return false,v end
UGWX01_settings_build();UGWX01_tick();UGWX01_tick()
local cfg=assert(io.open(SCRIPT_DIRECTORY.."/Universal_GA_Weather_Gauge.ini","r"));local body=cfg:read("*a");cfg:close();assert(body:find("alpha=0.75000",1,true))
UGWX01_reset_position();assert(w.r-w.l==340 and w.t-w.b==410)
UGWX01_toggle();assert(w.destroyed)
UGWX01_toggle();assert(windows[3] and not windows[3].destroyed)
UGWX01_tick();UGWX01_tick()
-- Reload uses saved geometry and preferences.
local w2=windows[3];float_wnd_set_geometry(w2,77,600,477,105);UGWX01_tick();UGWX01_tick()
dofile(root.."/Universal_GA_Weather_Gauge_v0.1.lua")
assert(windows[4].l==77 and windows[4].t==600 and windows[4].r==477 and windows[4].b==105)
print("PASS: read-only bindings, callbacks, geometry move/resize, four extreme sizes, calm/invalid rendering, settings, saved geometry, toggle and reload ("..draws.." mock draw calls)")
