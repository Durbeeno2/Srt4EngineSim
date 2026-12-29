## Flow direction comes from signed physical rates. Node positions express
## topology, not underhood routing. Use the associated inspection to see it.
extends "res://scripts/ui/lab/surface.gd"

const COLORS := [BLUE,COOL,YELLOW,GREEN,ORANGE]
const DETAILS := ["Turbo","Thermostat","OilPump","FuelRail","ExhaustManifold"]
const S = preload("res://scripts/engine_specs.gd")
const Waves = preload("res://scripts/sim/gas_waves.gd")
const Runner = preload("res://scripts/sim/wave_runner.gd")
const CYLINDERS := [Color("5db6f2"),Color("79cf73"),Color("f3c742"),Color("e98cc4")]
var circuit:=0
var _dist:=PackedFloat64Array()
var _index:=0
var _last_time:=0.
var _dt:=0.
var waves:Object # The wave model behind the engine sound
var _maps:=[null,null]
var _span:=[1.,1.]
var _drawn:=-1


func build() -> void:
	for i in 5:
		button("Loop"+str(i),["Air & exhaust","Coolant","Oil","Fuel","Pressure waves"][i],i*207,0,199,64,_change.bind(i),24)
	button("Component","Inspect in 3D",1042,0,308,64,func(): inspect.emit(DETAILS[circuit]))
	_change(0)


func _change(which:int) -> void:
	circuit=which
	_dist.clear()
	_last_time=sim.elapsed
	for i in 5: mark("Loop"+str(i),i==which,COLORS[i])
	if waves!=null:
		waves.picture=which==4
		if which==4: waves.laps_left=waves.SETTLE
	queue_redraw()


func _draw() -> void:
	_index=0
	_dt=clampf(sim.elapsed-_last_time,0.,.10)
	_last_time=sim.elapsed
	panel(0,82,1350,720)
	match circuit:
		0: _air()
		1: _coolant()
		2: _oil()
		3: _fuel()
		4: _waves()


func _pipe(pts:PackedVector2Array,rate:float,base:float,tint:Color) -> void:
	var slot:=_index
	_index+=1
	if _dist.size()<=slot: _dist.append(0.)
	var strength:=clampf(absf(rate)/base,.0,1.)
	var active:=absf(rate)>.0005
	var col:=tint.darkened(.42-strength*.30) if active else BORDER
	var width:=5.+strength*7.
	draw_polyline(pts,col,width,true)
	var path:=0.
	for i in range(1,pts.size()): path+=pts[i].distance_to(pts[i-1])
	if not active or path<1: return
	var count:=maxi(1,roundi(path/85.))
	# Integrate rather than multiplying absolute time by a changing rate.
	# A falling flow must slow the arrows without jumping or running backwards.
	var dir:=signf(rate)
	_dist[slot]=fposmod(_dist[slot]+_dt*dir*(.48+1.4*sqrt(strength)),count)
	for j in count:
		var t:float=fposmod(_dist[slot]+j,count)/count*path
		for i in range(1,pts.size()):
			var v:=pts[i]-pts[i-1]
			if t>v.length():
				t-=v.length()
				continue
			var tangent:=v.normalized()
			var at:=pts[i-1]+tangent*t
			tangent*=dir
			var across:=tangent.orthogonal()*8
			draw_polyline(PackedVector2Array([at-tangent*6+across,at+tangent*3,at-tangent*6-across]),
				tint.lightened(.40),4.,true)
			break


func _node(x:float,y:float,title:String,number:String,sub:String,tint:Color,w:=264.) -> void:
	var left:=x-w*.5
	panel(left,y-74,w,148,INK,BORDER,13)
	draw_rect(Rect2(left+13,y-54,5,27),tint)
	word(title,left+28,y-41,w-41,23,MUTED,true)
	word(number,left+18,y+4,w-36,34,TEXT,true)
	word(sub,left+18,y+46,w-36,22,tint,true)


func _title(title:String,note:String) -> void:
	heading(title,26,122,620,COLORS[circuit])
	word(note,558,122,757,22,MUTED,false,2)


func _air() -> void:
	var a:=sim.turbo
	var p:=sim.pcm
	_title("Intake & turbo  /  pressure is absolute","Arrows show relative flow. Dark paths have no flow.")
	var x:=Vector2(170,287)
	var y:=Vector2(505,287)
	var z:=Vector2(840,287)
	var c:=Vector2(1178,287)
	_pipe([x,y],a.compressor_gs,150,BLUE)
	_pipe([y,z],a.throttle_gs,150,BLUE)
	_pipe([z,c],a.cylinder_gs,150,BLUE)
	_pipe([y,Vector2(505,176),Vector2(170,176),x],a.recirc_gs,60,VIOLET)
	_pipe([c,Vector2(1178,554)],a.exhaust_in_gs,160,ORANGE)
	_pipe([Vector2(1178,554),Vector2(840,554)],a.turbine_gs,120,ORANGE)
	_pipe([Vector2(840,554),Vector2(505,554)],a.turbine_gs,120,ORANGE)
	_pipe([Vector2(1178,554),Vector2(1178,664),Vector2(505,664),Vector2(505,554)],a.gate_gs,70,YELLOW)
	_pipe([Vector2(505,554),Vector2(170,554)],a.turbine_gs+a.gate_gs,180,ORANGE)
	_node(x.x,x.y,"Compressor","%.0f rpm"%a.turbo_rpm,"%.1f °C out"%a.intake_air_temp_c,BLUE)
	_node(y.x,y.y,"Charge cooler","%.1f kPa"%a.charge.kpa(),"%.1f °C at TIP"%a.charge.c,BLUE)
	_node(z.x,z.y,"Intake manifold","%.1f kPa"%a.manifold.kpa(),"%.1f g/s in"%a.throttle_gs,BLUE)
	_node(c.x,c.y,"Cylinder air","%.1f g/s"%a.cylinder_gs,"%.1f g/s estimated"%p.air_estimate_gs,GREEN)
	_node(c.x,554,"Exhaust log","%.1f kPa"%a.exhaust.kpa(),"%.0f °C EGT"%a.exhaust_gas_temp_c,ORANGE)
	_node(z.x,554,"Turbine","%.1f g/s"%a.turbine_gs,"%.2f kW shaft"%a.turbine_kw,ORANGE)
	_node(y.x,554,"Outlet merge","%.1f g/s"%(a.gate_gs+a.turbine_gs),"%.1f g/s via gate"%a.gate_gs,YELLOW)
	_node(x.x,554,"Exhaust outlet","%.0f °C"%a.exhaust.c,"%.1f kPa ambient"%a.baro,ORANGE)
	pair("Recirculation","%.1f g/s"%a.recirc_gs,38,416,396,VIOLET)
	pair("Charge leak","%+.1f g/s"%a.charge_leak_gs,479,416,407,RED if absf(a.charge_leak_gs)>.1 else MUTED)
	rule(33,697,1280)
	pair("Gate lift","%.0f%%"%(100*a.wastegate_open),38,749,288,YELLOW)
	pair("Bypass","%.0f%%"%(100*a.bypass_open),356,749,237,VIOLET)
	pair("Vacuum leak","%+.1f g/s"%a.vacuum_leak_gs,639,749,360,BLUE)
	pair("Intake","%.1f g/s"%a.compressor_gs,1041,749,270,BLUE)


## Supply and return are distinct manifolds. Draw each trunk segment once,
## with just the flow remaining downstream of its split or merge.
func _loop(source:Array,through:Array,branches:Array,total:float,base:float,tint:Color) -> void:
	var a:=Vector2(206,290)
	var b:=Vector2(206,569)
	var step:=540./branches.size()
	var first:=165.+step*.5
	var last:=first+(branches.size()-1)*step
	_pipe([a,b],total,base,tint)
	_pipe([b,Vector2(393,b.y),Vector2(393,last),Vector2(464,last)],total,base,tint)
	_pipe([Vector2(1220,first),Vector2(1220,160),Vector2(a.x,160),a],total,base,tint)
	var feed:=total
	for i in range(branches.size()-1,-1,-1):
		var y:=first+i*step
		var rate:float=branches[i][1]
		var col:Color=branches[i][3]
		_pipe([Vector2(464,y),Vector2(1220,y)],rate,base*.4,col)
		if i>0:
			_pipe([Vector2(464,y),Vector2(464,y-step)],feed-rate,base,tint)
			_pipe([Vector2(1220,y),Vector2(1220,y-step)],total-feed+rate,base,tint)
		feed-=rate
		var h:=step-16.
		panel(544,y-h*.5,590,h,INK,BORDER,12)
		word(branches[i][0],565,y-18,292,26,TEXT,true)
		word("%.2f L/min"%rate,850,y-18,260,28,col,true,2)
		word(branches[i][2],565,y+19,548,22,MUTED)
	_node(a.x,a.y,source[0],source[1],source[2],tint,320)
	_node(b.x,b.y,through[0],through[1],through[2],tint,320)


func _coolant() -> void:
	var l:=sim.liquid
	_title("Cooling loop  /  L per minute","Cabin heat changes air-side loss. Coolant still circulates.")
	_loop(["Water pump","%.1f L/min"%l.coolant_lpm,"%.1f kPa rise"%l.coolant_kpa],
		["Block & head","%.1f °C"%l.coolant_c,"%.1f °C metal"%l.metal_c],
		[["Radiator",l.radiator_lpm,"%.1f °C return    /    %.1f kW rejected"%[l.radiator_c,l.radiator_kw],COOL],
		["Bypass",l.bypass_lpm,"Thermostat %.0f%% open"%(l.thermostat*100),BLUE],
		["Heater core",l.heater_lpm,"%.2f kW to cabin"%l.heater_kw,ORANGE],
		["Turbo jacket",l.turbo_lpm,"Water-cooled bearing housing",VIOLET],
		["Oil cooler",l.cooler_lpm,"%+.2f kW from oil to coolant"%l.cooler_kw,YELLOW]],
		l.coolant_lpm,90,COOL)
	pair("Fan speed","%.0f%%"%(l.fan*100),46,754,321)
	pair("Air speed","%.1f mph"%sim.air_speed_mph(),440,754,390)
	pair("Thermal time",clock(l.thermal_seconds),870,754,428,COOL)


func _oil() -> void:
	var l:=sim.liquid
	_title("Lubrication  /  gallery pressure is gauge","Relief returns oil before the distribution galleries.")
	_loop(["Sump & pickup","%.1f °C"%l.oil_c,"4.8 L with filter"],
		["Gerotor","%.1f L/min"%l.oil_pump_lpm,"%.0f kPa gallery"%l.oil_kpa],
		[["Pump relief",l.relief_lpm,"Bypasses the filter and galleries",ORANGE],
		["Lower end",l.bearings_lpm,"Crank, rods and balance shafts",YELLOW],
		["Head",l.head_lpm,"Cam journals and lash adjusters",YELLOW],
		["Jets & turbo",l.jets_lpm+l.turbo_oil_lpm,"%.2f jets    /    %.2f to cartridge"%[l.jets_lpm,l.turbo_oil_lpm],YELLOW]],
		l.oil_pump_lpm,40,YELLOW)
	pair("Pressure","%.1f psi"%(l.oil_kpa/F.KPA_PSI),46,754,316,YELLOW)
	pair("Filter flow","%.1f L/min"%(l.oil_pump_lpm-l.relief_lpm),440,754,391)
	pair("Oil switch","Closed" if sim.pcm.oil_closed else "Open",882,754,403)


func _fuel() -> void:
	var l:=sim.liquid
	var p:=sim.pcm
	_title("Returnless fuel  /  rail pressure is gauge","Excess pump delivery returns inside the tank module.")
	var a:=Vector2(176,307)
	var b:=Vector2(505,307)
	var c:=Vector2(837,307)
	var d:=Vector2(1172,307)
	_pipe([a,b],l.pump_gs,36,GREEN)
	_pipe([b,c],l.pump_gs-l.fuel_return_gs,16,GREEN)
	_pipe([c,d],l.fuel_gs,16,GREEN)
	_pipe([b,Vector2(505,188),Vector2(176,188),a],l.fuel_return_gs,36,COOL)
	_node(a.x,a.y,"Tank","%.2f L"%l.tank_l,"47.5 L capacity",GREEN)
	_node(b.x,b.y,"Pump module","%.2f g/s"%l.pump_gs,"%.2f g/s bypass"%l.fuel_return_gs,COOL)
	_node(c.x,c.y,"Fuel rail","%.0f kPa"%l.rail_kpa,"%.1f psi"%(l.rail_kpa/F.KPA_PSI),GREEN)
	_node(d.x,d.y,"Injector set","%.2f g/s"%l.fuel_gs,"%.1f kPa Δp"%sim.burn.injector_dp,GREEN)
	heading("Delivered mass per cycle",42,444,599)
	word("Command   %.2f ms     /     %.1f%% duty"%[p.pulse_ms,p.duty*100.],692,444,608,25,TEXT,true,2)
	for i in 4:
		var x:=42.+i*323
		var mg:float=sim.burn.fuel_mg[i]
		var col:=GREEN if p.injector_feedback&(1<<i) else RED
		panel(x,487,290,160,INK)
		heading("Cylinder "+str(i+1),x+20,520,250)
		word("%.2f mg"%mg,x+20,577,250,39,TEXT,true)
		meter(x+20,616,250,mg/140.,col,10)
	pair("Pump relay",status(p.pump_relay),42,735,332,BLUE)
	pair("Fuel consumed","%.1f g"%l.fuel_used_g,439,735,399)
	pair("Fuel rate","%.2f L/h"%l.fuel_lph,893,735,399,GREEN)


# --- pressure waves -------------------------------------------------------------

func stop() -> void:
	if waves!=null: waves.picture=false


## Pressure as color: blue below, orange above the mean of that place.
func _paint(which:int,data:PackedFloat32Array) -> void:
	var wide:=Runner.COLUMNS
	var rows:=data.size()/wide
	if rows==0: return
	var most:=.05
	var means:=PackedFloat32Array()
	for r in rows:
		var sum:=0.
		for c in wide: sum+=data[r*wide+c]
		means.append(sum/wide)
		for c in range(0,wide,3): most=maxf(most,absf(data[r*wide+c]-means[r]))
	_span[which]=most
	var bytes:=PackedByteArray()
	bytes.resize(rows*wide*3)
	var at:=0
	for r in rows:
		for c in wide:
			var v:=clampf((data[r*wide+c]-means[r])/most*1.15,-1.,1.)
			var tint:=INK.lerp(ORANGE if v>0. else BLUE,pow(absf(v),.7))
			bytes[at]=tint.r8
			bytes[at+1]=tint.g8
			bytes[at+2]=tint.b8
			at+=3
	var image:=Image.create_from_data(wide,rows,false,Image.FORMAT_RGB8,bytes)
	if _maps[which]==null: _maps[which]=ImageTexture.create_from_image(image)
	else: _maps[which].update(image)


## Lines over one engine cycle. Rows: [values, first index, count, color].
func _plot(title:String,unit:String,x:float,y:float,w:float,h:float,rows:Array,gain:=1.,from_zero:=true) -> void:
	heading(title,x,y,w-150)
	var low:=0. if from_zero else INF
	var high:=0. if from_zero else -INF
	for row in rows:
		var data:PackedFloat32Array=row[0]
		for i in range(row[1],row[1]+row[2],4):
			low=minf(low,data[i])
			high=maxf(high,data[i])
	var room:=maxf(1e-6,high-low)*1.06
	word("%s to %s %s"%[_tick(low*gain),_tick(high*gain),unit],x+w-260,y,260,19,MUTED,false,2)
	var top:=y+18
	draw_rect(Rect2(x,top,w,h),INK)
	for k in 5:
		var gx:=x+w*k*.25
		draw_line(Vector2(gx,top),Vector2(gx,top+h),Color(MUTED,.22),1.)
	if from_zero:
		var zero:=top+h-(0.-low)/room*(h-8.)-4.
		draw_line(Vector2(x,zero),Vector2(x+w,zero),Color(MUTED,.3),1.)
	for row in rows:
		var data:PackedFloat32Array=row[0]
		var line:=PackedVector2Array()
		var steps:=300
		for i in steps+1:
			var v:float=data[row[1]+mini(row[2]-1,int(i*row[2]/float(steps)))]
			line.append(Vector2(x+w*i/steps,top+h-(v-low)/room*(h-8.)-4.))
		draw_polyline(line,row[3],2.6,true)


static func _tick(v:float) -> String:
	return "%.0f"%v if absf(v)>=20. else "%.1f"%v


func _waves() -> void:
	_title("One engine cycle  /  720° of crank","Worked out from stock pipe lengths and bores.")
	if waves==null or waves.shown.is_empty() or not waves.shown.has("hot"):
		word("Start the engine to see the waves." if not sim.running else "Working out the first cycle.",26,440,1290,30,MUTED,true,1)
		return
	var d:Dictionary=waves.shown
	if waves.version!=_drawn:
		_drawn=waves.version
		_paint(0,d.hot)
		_paint(1,d.cool)
	var n:int=d.n
	var x:=26.
	var w:=634.
	var press:=[]
	var port:=[]
	var intake:=[]
	for c in 4:
		press.append([d.cylinder,c*n,n,CYLINDERS[c]])
		port.append([d.ports,c*n,n,CYLINDERS[c]])
		intake.append([d.runner,c*n,n,CYLINDERS[c]])
	_plot("Cylinder pressure","kPa",x,160,w,128,press)
	_plot("Behind the exhaust valves","kPa",x,330,w,128,port+[[d.turbine,0,n,TEXT]])
	_plot("At the intake valves","kPa",x,500,w,108,intake,1.,false)
	# Which cylinder fires where
	for c in 4:
		var at:=fposmod(-float(S.FIRE_OFFSET_DEG[c]),720.)/720.
		if S.FIRE_OFFSET_DEG[c]>0: at=float(S.FIRE_OFFSET_DEG[c])/720.
		draw_rect(Rect2(x+at*w,630,w*.25-6,6),CYLINDERS[c])
		word("Cylinder %d"%(c+1),x+at*w,650,w*.25-6,19,CYLINDERS[c],true)
	var right:=690.
	var wide:=634.
	heading("Port 1 to the turbine",right,160,330)
	word("±%s kPa"%_tick(_span[0]),right+wide-160,160,160,19,MUTED,false,2)
	draw_texture_rect(_maps[0],Rect2(right,178,wide,112),false)
	heading("Turbine to the tailpipe",right,322,360)
	word("±%s kPa"%_tick(_span[1]),right+wide-160,322,160,19,MUTED,false,2)
	draw_texture_rect(_maps[1],Rect2(right,340,wide,158),false)
	# Names of the longer pipes beside their stretch of the map
	var whole:=0.
	for p in Runner.COOL: whole+=Waves.PIPES[p][1]
	var from:=0.
	for p in Runner.COOL:
		var long:float=Waves.PIPES[p][1]/whole
		var top:=340.+from*158.
		if from>0.: draw_line(Vector2(right,top),Vector2(right+wide,top),Color(TEXT,.16),1.)
		if long>.09: word(Waves.PIPES[p][0],right+8,top+long*79.,150,16,Color(TEXT,.75),true)
		from+=long
	_plot("Tailpipe flow, the source of the note","L/s",right,530,wide,90,[[d.tail,0,n,ORANGE]],1000.,false)
	rule(33,684,1284)
	pair("Before the turbine","%.0f kPa"%d.back,38,718,390,ORANGE)
	pair("Air","%.1f g/s"%d.air,478,718,240,BLUE)
	pair("Pulses","%.0f Hz"%(d.rpm/30.),768,718,250)
	pair("Speed","%.0f rpm"%d.rpm,1088,718,230)
	word("Estimated: lengths behind the downpipe, valve flow, gas temperatures and losses. Orange is above and blue below the mean of each place.",38,768,1280,20,MUTED)
