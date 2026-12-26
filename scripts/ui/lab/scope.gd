## Time-aligned in-memory scope. Never connect across a hold gap or an
## undefined AFR. Plot limits expand to fit excursions outside normal ranges.
extends "res://scripts/ui/lab/surface.gd"

const GROUPS:=["Output","Air","Fuel","O₂","Cooling","Oil","Sensors","Spark","Turbo","PCV","EVAP","Idle","Misfire","Heat"]
# [channel, label, unit, low, high, decimals, optional second channel, label]
const SIGNALS:=[
	[[R.RPM,"Crank","rpm",0,6500,0],[R.TORQUE,"Torque","lb-ft",0,260,1],[R.HP,"Power","hp",0,250,1]],
	[[R.MAP,"MAP","kPa",0,240,1,R.ECU_MAP,"PCM"],[R.TIP,"TIP","kPa",0,240,1,R.BARO,"Baro"],[R.AIR,"Air mass","g/s",0,230,2,R.METERED,"Estimate"]],
	[[R.RAIL,"Fuel rail","kPa",0,480,1],[R.PW,"Pulse","ms",0,22,2],[R.AFR,"Air / fuel","ratio",9,18,2,R.AFR_TARGET,"Target"]],
	[[R.FRONT,"O₂ 1/1","V",2.5,3.5,3,R.REAR,"O₂ 1/2"],[R.SHORT,"Short trim","%",-25,25,2,R.LONG,"Long trim"],[R.FUEL,"Fuel","g/s",0,22,2]],
	[[R.COOLANT,"Jacket","°C",20,125,1,R.RETURN_TEMP,"Radiator"],[R.PUMP,"Pump","L/min",0,120,1,R.RADIATOR,"Radiator"],[R.FAN,"Fan","%",0,100,0,R.THERMOSTAT,"T-stat"]],
	[[R.PRESSURE,"Gallery","kPa",0,560,1],[R.OIL,"Delivery","L/min",0,65,1,R.RELIEF,"Relief"],[R.OIL_TEMP,"Oil","°C",20,145,1,R.METAL,"Metal"]],
	[[R.MAP_V,"MAP","V",0,5,3,R.TIP_V,"TIP"],[R.ECT_V,"Coolant","V",0,5,3,R.IAT_V,"Inlet air"],[R.TPS_V,"Throttle","V",0,5,3,R.BATTERY,"Supply"]],
	[[R.SPARK,"Advance","deg",-5,35,1,R.RETARD,"Retard"],[R.BURN_MASK,"Burn mask","bits",0,15,0,R.SPARK_MASK,"Spark"],[R.FUEL_MASK,"Fuel mask","bits",0,15,0]],
	[[R.PSI,"Boost","psi",-15,20,1,R.TARGET,"Target"],[R.WHEEL,"Turbo","rpm",0,180000,0],[R.GATE,"Gate","%",0,100,1,R.BYPASS,"Bypass"]],
	[[R.CASE_KPA,"Crankcase","kPa g",-.5,.5,3],[R.PCV,"PCV","g/s",-1,1,3,R.BREATHER,"Make-up"],[R.BLOWBY,"Blow-by","g/s",0,1,3]],
	[[R.PURGE,"Purge duty","%",0,100,1],[R.PURGE_AIR,"Carrier","g/s",0,1,3,R.VAPOR,"Vapor"],[R.PURGE_TRIM,"Correction","%",-10,1,2]],
	[[R.RPM,"Idle","rpm",0,1800,0],[R.IDLE_CMD,"Command","mm²",0,70,1,R.IDLE_AREA,"Actual"],[R.MAP,"Manifold","kPa",0,110,1]],
	[[R.MISS_A,"200 rev","%",0,30,1,R.MISS_B,"1,000 rev"],[R.MIL,"MIL","on",0,1,0],[R.BURN_MASK,"Burn mask","bits",0,15,0,R.SPARK_MASK,"Spark"]],
	[[R.COOLANT,"Jacket","°C",0,115,1,R.ECT_REF,"Expected"],[R.COOLER_KW,"Oil heat","kW",-1,6,2],[R.COOLER,"Cooler","L/min",0,12,1,R.TURBO_WATER,"Turbo"]]]
const X0:=371.
const X1:=1317.
const DURATIONS:=[5.,15.,60.]
var group:=0
var duration:=1
var cursor:=0
var _tracking:=false
var _saving:=false
var _last_sample:= -1.
var _start:=0
var _width:=300
var _traces:Array=[]
var _low:=PackedFloat64Array()
var _high:=PackedFloat64Array()


func build() -> void:
	for i in GROUPS.size():
		button("Signal"+str(i),GROUPS[i],(i%7)*193,floori(i/7.)*65,182,57,_select_signal.bind(i),24)
	for i in DURATIONS.size():
		button("Span"+str(i),"%d s"%DURATIONS[i],i*114,735,105,66,_change_span.bind(i),24)
	button("Hold","Hold trace",363,735,258,66,_hold,25)
	button("Reset","New trace",633,735,248,66,_clear,25)
	button("Export","Save CSV",895,735,443,66,_csv,25)
	_select_signal(0)
	_change_span(1)


func _select_signal(i:int) -> void:
	group=i
	for n in GROUPS.size(): mark("Signal"+str(n),i==n,BLUE)
	_last_sample= -1.
	refresh()


func _change_span(i:int) -> void:
	duration=i
	for n in DURATIONS.size(): mark("Span"+str(n),n==i,BLUE)
	_last_sample= -1.
	refresh()


func _hold() -> void:
	sim.recorder.held=not sim.recorder.held
	cursor=sim.recorder.length-1
	refresh()


func _clear() -> void:
	sim.recorder.clear()
	_last_sample= -1.
	_tracking=false
	refresh()


func _csv() -> void:
	var r:=sim.recorder
	if r.length==0 or _saving: return
	if OS.get_name()!="Android":
		var saved:=r.save(OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS))
		if not saved.is_empty():
			message.emit("Saved %d readings to %s"%[r.length,saved])
			return
	# Deliver the entire capture without requesting storage privileges or
	# sending an oversized Android clipboard transaction. FileAccess handles
	# the URI returned by Android's Storage Access Framework directly.
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		_saving=true
		controls.Export.disabled=true
		var error:=DisplayServer.file_dialog_show("Save trace","",R.filename()+".csv",false,
			DisplayServer.FILE_DIALOG_MODE_SAVE_FILE,PackedStringArray(["*.csv;CSV;text/csv"]),
			_file_selected.bind(r.csv(),r.length))
		if error==OK: return
		_saving=false
		controls.Export.disabled=false
	message.emit("Could not open the save dialog. Hold the trace to keep it and try again.")


func _file_selected(ok:bool,paths:PackedStringArray,_filter:int,snapshot:String,count:int) -> void:
	_saving=false
	controls.Export.disabled=sim.recorder.length==0
	if not ok or paths.is_empty(): return
	if R.write_snapshot(paths[0],snapshot):
		message.emit("Saved %d readings across %d channels."%[count,R.COUNT])
	else:
		message.emit("Could not write the file. Try a different folder.")


func _gui_input(event:InputEvent) -> void:
	# A real or touch-emulated mouse keeps the cursor captured during a drag.
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		_tracking=event.pressed and Rect2(X0,177,X1-X0,534).has_point(event.position)
	elif not event is InputEventMouseMotion: return
	if _tracking and sim.recorder.length>0:
		sim.recorder.held=true
		cursor=clampi(sim.recorder.length-1-roundi((X1-event.position.x)/(X1-X0)*(_width-1)),_start,sim.recorder.length-1)
		refresh()
		accept_event()


func _px(index:int) -> float:
	return X1-(sim.recorder.length-1-index)*(X1-X0)/(_width-1.)


func refresh() -> void:
	var r:=sim.recorder
	controls.Hold.text="Resume trace" if r.held else "Hold trace"
	mark("Hold",r.held)
	controls.Export.disabled=_saving or r.length==0
	controls.Hold.disabled=r.length==0
	_width=roundi(DURATIONS[duration]/R.INTERVAL)
	_start=maxi(0,r.length-_width)
	cursor=clampi(cursor,_start,r.length-1) if r.held and r.length>0 else r.length-1
	if r.length==0:
		_traces.clear()
		queue_redraw()
		return
	var newest:=r.value(-1,R.TIME)
	if newest!=_last_sample:
		_last_sample=newest
		_replot()
	queue_redraw()


func _replot() -> void:
	var r:=sim.recorder
	var chosen:Array=SIGNALS[group]
	_traces.clear()
	_low.resize(3)
	_high.resize(3)
	for i in 3:
		var lane:Array=chosen[i]
		_low[i]=lane[3]
		_high[i]=lane[4]
		var data:=[]
		for n in ([0,6] if lane.size()>6 else [0]):
			var values:=PackedFloat64Array()
			for k in range(_start,r.length):
				var v:=r.value(k,lane[n])
				if is_finite(v):
					_high[i]=maxf(_high[i],ceilf(v))
					_low[i]=minf(_low[i],floorf(v))
				values.append(v)
			data.append(values)
		var lines:=[]
		for values:PackedFloat64Array in data:
			var segments:=[]
			var pts:=PackedVector2Array()
			for idx in values.size():
				var k:=idx+_start
				if not is_finite(values[idx]) or (idx>0 and r.value(k,R.TIME)-r.value(k-1,R.TIME)>R.INTERVAL*1.6):
					if pts.size()>1: segments.append(pts)
					pts=PackedVector2Array()
					if not is_finite(values[idx]): continue
				var y:=inverse_lerp(_low[i],_high[i],values[idx])
				pts.append(Vector2(_px(k),336.+i*181.-y*130.))
			if pts.size()>1: segments.append(pts)
			lines.append(segments)
		_traces.append(lines)


func _draw() -> void:
	var r:=sim.recorder
	var t:="—" if cursor<0 else "%.2f s"%r.value(cursor,R.TIME)
	word(("HELD" if r.held else "LIVE")+"    /    "+t,8,158,415,23,ORANGE if r.held else GREEN,true)
	word("20 Hz   ·   %d / 1,200 samples   ·   %d channels"%( [r.length,R.COUNT] ),475,158,853,23,MUTED,true,2)
	if _traces.size()!=3:
		word("Waiting for the first sample",45,435,1250,36,MUTED,true,1)
		return
	for i in 3:
		var y:=187.+i*181
		var lane:Array=SIGNALS[group][i]
		panel(0,y,1340,171)
		var multi:=lane.size()>6
		for n in _traces[i].size():
			var color:=BLUE if n==0 else ORANGE
			var value:=r.value(cursor,lane[6*n])
			var v:=String.num(value,lane[5]) if is_finite(value) else "—"
			var yy:float=y+(46 if multi else 83)+n*77
			word(lane[1+n*6],18,yy-16,235,23,color,true)
			word(v+" "+lane[2],18,yy+17,235,31,TEXT,true)
			for segment in _traces[i][n]:
				draw_polyline(segment,color,3.,true)
		for j in 11:
			var x:=lerpf(X0,X1,j*.1)
			draw_line(Vector2(x,y+19),Vector2(x,y+149),Color(MUTED,.14),1.)
		for j in 3:
			var row:=y+19+j*65
			draw_line(Vector2(X0,row),Vector2(X1,row),Color(MUTED,.27),1.)
			word(String.num(lerpf(_high[i],_low[i],j*.5),1),255,row,100,19,MUTED,true,2)
		if r.held:
			var px:=_px(cursor)
			draw_line(Vector2(px,y+8),Vector2(px,y+161),TEXT,2.5)
