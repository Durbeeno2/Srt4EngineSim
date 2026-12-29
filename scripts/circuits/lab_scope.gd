## Four-channel scope with leads anywhere in the loom. Every trace is the
## solved circuit with its switched parts opened and closed at their real
## crank angles, so a fault in a wire shows in the wave. Tooth patterns come
## from the 2004 manual: the crank ring has 32 teeth and notches with one
## long pair (14-29), the cam magnet fourteen poles (8I-5, Fig. 5). The
## manuals print no wave pictures. Coil energy, spike height, injection and
## cam phase and the rates of the unlisted solenoids are estimates.
extends RefCounted

const Loom = preload("res://scripts/circuits/loom.gd")
const S = preload("res://scripts/engine_specs.gd")
const CHANNELS := 4
const SWEEPS := [2.,5.,10.,20.,50.,100.,200.] # Milliseconds across the screen
const ROLLS := [2.,5.,10.,30.] # Seconds
const COLORS := [Color("#f3c742"),Color("#5db6f2"),Color("#79cf73"),Color("#e98cc4")]
const COLUMNS := 460
const FINE := 4 # Readings per column. Short spikes stay visible
const INPUT := 1e7
const ROLL_STEP := .05

## Crank ring, measured from the crank scan. Metal under the sensor tip at
## these crank angles after cylinder 1 top center. The sensor sits level with
## the crank, on the side of the starter.
const TOOTH := 5.
const FIRST_TOOTH := 2.1
const LONG_NOTCH := [7.1,32.1]
const LONG_TOOTH := [182.1,207.1]
## Rates for solenoids whose drive the manuals leave out.
const ASSUMED := {"SURGE":32.,"TIPS":32.,"GATE":32.,"IDLE":160.,"O2F":15.,"O2R":15.}
const PULSES_PER_MILE := 8000.

var leads:=[["",""],["",""],["",""],["",""]] # Red and black of each channel
var clamps:=PackedInt32Array([-1,-1,-1,-1]) # Current clamp on a wire instead of leads
var sweep:=3 # Index into SWEEPS, then ROLLS
var trigger:=0 # Channel
var rising:=true
var level:=NAN # Trigger level. NAN takes the middle of the wave
var held:=false
var shown:=[] # One entry per channel, see capture()
var _roll:=[] # Rows of [time, four values]
var _roll_clock:=0.
var _clock:=0.


func active() -> bool:
	for c in CHANNELS:
		if clamps[c]>=0 or leads[c][0]!="" and leads[c][1]!="": return true
	return false


func rolling() -> bool:
	return sweep>=SWEEPS.size()


func span_ms() -> float:
	return ROLLS[sweep-SWEEPS.size()]*1000. if rolling() else SWEEPS[sweep]


func clear() -> void:
	for c in CHANNELS:
		leads[c]=["",""]
		clamps[c]=-1
	_roll.clear()
	shown.clear()


## True where a crank tooth pulls the signal to ground.
static func crank_tooth(deg:float) -> bool:
	var a:=fposmod(deg,360.)
	if a>=LONG_NOTCH[0] and a<LONG_NOTCH[1]: return false
	if a>=LONG_TOOTH[0] and a<LONG_TOOTH[1]: return true
	return fposmod(a-FIRST_TOOTH,10.)<TOOTH


## True under a south pole of the cam magnet. Figure angles run against the
## turn, so the poles pass in falling order.
static func cam_south(deg:float) -> bool:
	var a:=fposmod(-deg*.5-5.3,360.)
	if a<108.: return int(a/18.)%2==1
	if a<180.: return false
	if a<288.: return int((a-180.)/18.)%2==0
	return true


## Seconds since the last start of a pulse and its length, for a switched
## part at a time after the sweep began.
func _pulse(id:String,duty:float,hz:float,t:float,crank:float,rpm:float) -> Vector2:
	if id.begins_with("INJ"):
		# Sequential. The pulse ends shortly before the intake valve opens.
		var c:=int(id.right(1))-1
		var lap:=120./rpm
		var length:=duty*lap
		var stop:float=(S.FIRE_OFFSET_DEG[c]+330.)/720.*lap
		return Vector2(fposmod(t+crank/720.*lap-(stop-length),lap),length)
	if id.begins_with("COIL"):
		# Waste spark, 1 with 4 and 2 with 3, once per turn.
		var turn:=60./rpm
		var length:=duty*turn
		var fire:=(fposmod((0. if id=="COIL1" else 180.)-spark,360.))/360.*turn
		return Vector2(fposmod(t+crank/360.*turn-(fire-length),turn),length)
	var lap:=1./maxf(.5,hz)
	return Vector2(fposmod(t,lap),duty*lap)

var spark:=10. # Advance, set by the owner before each capture
var ripple:=PackedFloat32Array() # Plenum pressure over a lap, kPa
var seal:=PackedFloat64Array([1.,1.,1.,1.])


## Volts added at a driver after it lets go of a coil that carried current.
## [param full] is the share of the normal current.
static func _kick(id:String,ms:float,full:float) -> float:
	if ms<0. or full<.12: return 0.
	if id.begins_with("INJ"):
		var clamp_ms:=.28*full
		var v:=44. if ms<clamp_ms else 44.*exp(-(ms-clamp_ms)/.20)
		# The closing needle turns back a little voltage.
		return v+1.8*full*exp(-pow((ms-1.05)/.13,2.))
	if id.begins_with("COIL"):
		if ms<.05: return 360.*full*(1.-ms/.05*.8)
		var burn:=1.35*full*full
		if ms<burn: return 27.+9.*pow(ms/burn,3.)
		return 12.*exp(-(ms-burn)/.35)*cos(TAU*(ms-burn)/.30)
	match id:
		"SURGE","TIPS": return 34.*exp(-ms/.9) if ms>.5*full else 34.
		"GATE","PURGE","LEAK": return -16. if ms<.6*full else -16.*exp(-(ms-.6*full)/.35)
		"IDLE","FIELD": return -.8 # A diode carries the current on
	return 0.


## Current in a coil as a share of its final value.
static func _rise(id:String,since:float,length:float) -> float:
	var ms:=since*1000.
	if id.begins_with("INJ"):
		var i:=1.-exp(-ms/1.15)
		# The needle lifts and the current dips for a moment.
		return i-.13*exp(-pow((ms-1.35)/.16,2.))
	if id.begins_with("COIL"): return clampf(since/maxf(1e-4,length),0.,1.)*2.
	return 1.-exp(-ms/4.)


## Samples for the whole screen. Each channel: {lo, hi, points, volts per
## unit, hz, duty, note, on}. Points hold the lowest and highest reading of
## every column.
func capture(bench,crank:float,dt:=0.) -> Array:
	if held and not shown.is_empty(): return shown
	_clock+=dt
	if rolling(): return _rolled(bench,dt)
	var wide:=COLUMNS*FINE
	var step:=span_ms()*.001/wide
	var count:=wide*2 # Second half is run-up for the trigger
	var at:=_middle(bench) if is_nan(level) else level
	var data:=_waves(bench,crank,count,step,0.)
	var start:=0
	if data[trigger].size()==count:
		start=_crossing(data[trigger],wide/10,wide,at)
		if start<0:
			# Nothing yet. Wait up to a full engine cycle for the next edge.
			start=0
			var lap:=maxf(.21,125./maxf(60.,bench.inputs.rpm))
			if lap>count*step:
				var slow:=_waves(bench,crank,wide,lap/wide,0.,trigger)
				var found:=_crossing(slow[trigger],0,wide,at)
				if found>=0:
					var begin:=maxf(0.,found*lap/wide-.1*wide*step-2.*lap/wide)
					data=_waves(bench,crank,count,step,begin)
					start=maxi(0,_crossing(data[trigger],wide/10,wide,at))
	shown=[]
	for c in CHANNELS:
		var out:=_finish(c,data[c],start)
		if out.on:
			var found:=_rate(bench,c)
			out.hz=found[0]
			out.duty=found[1]
			out.note=found[2]
		shown.append(out)
	return shown


## First sample of the screen for the next crossing in the chosen direction.
func _crossing(w:PackedFloat32Array,lead:int,last:int,at:float) -> int:
	var low:=INF
	var high:=-INF
	for i in last:
		low=minf(low,w[i])
		high=maxf(high,w[i])
	var line:=(low+high)*.5 if is_nan(at) else at
	var gate:=minf(.08*(high-low),.3*minf(high-line,line-low))
	if gate<=0. or high-low<.004: return -1
	var ready:=false
	for i in range(lead,last):
		var v:float=w[i]-line if rising else line-w[i]
		if v<-gate: ready=true
		elif ready and v>=0.: return i-lead
	return -1


## Trigger level for the leads as they are: halfway between the two levels of
## the driver that moves this wire the most. NAN where nothing switches.
func _middle(bench) -> float:
	var red:String=leads[trigger][0]
	var black:String=leads[trigger][1]
	if clamps[trigger]>=0 or red=="" or black=="" or not bench.net.index.has(red) or not bench.net.index.has(black): return NAN
	var best:=.35
	var out:=NAN
	for row in bench.signals():
		if row[2]<=.0005 or row[2]>=.998: continue
		var level_of:PackedFloat64Array=bench.two_levels(row,bench.net.index[red],bench.net.index[black])
		if absf(level_of[1]-level_of[0])>best:
			best=absf(level_of[1]-level_of[0])
			out=(level_of[0]+level_of[1])*.5
	return out


## [param begin] is a wait in seconds before the first sample.
func _waves(bench,crank:float,count:int,step:float,begin:=0.,only:=-1) -> Array:
	var net=bench.net
	var rpm:float=bench.inputs.rpm
	var degrees:=6.*rpm*step
	crank+=6.*rpm*begin
	var data:=[]
	var pair:=[]
	var bias:=PackedFloat64Array()
	var load_by:=PackedFloat64Array()
	for c in CHANNELS:
		var w:=PackedFloat32Array()
		pair.append([])
		bias.append(0.)
		load_by.append(1.)
		if only>=0 and c!=only:
			data.append(w)
			continue
		if clamps[c]>=0:
			w.resize(count)
			bias[c]=bench.wire_amps(clamps[c])
		elif leads[c][0]!="" and leads[c][1]!="" and net.index.has(leads[c][0]) and net.index.has(leads[c][1]):
			w.resize(count)
			var a:int=net.index[leads[c][0]]
			var b:int=net.index[leads[c][1]]
			pair[c]=[a,b]
			bias[c]=net.volts[a]-net.volts[b]
			var y:PackedFloat64Array=net.transfer(leads[c][0],leads[c][1])
			load_by[c]=INPUT/(INPUT+maxf(0.,y[a]-y[b]))
		data.append(w)
	for row in bench.signals():
		var id:String=row[4]
		var duty:float=row[2]
		if duty<=.0005 or rpm<=0. and (id.begins_with("INJ") or id.begins_with("COIL")): continue
		# One solve tells what this part does everywhere.
		var e:int=row[0]
		var ends:PackedInt32Array=net.ends(e)
		var y:PackedFloat64Array=net.transfer(net.names[ends[0]] if ends[0]>=0 else "0",net.names[ends[1]] if ends[1]>=0 else "0")
		var va:float=(net.volts[ends[0]] if ends[0]>=0 else 0.)-(net.volts[ends[1]] if ends[1]>=0 else 0.)
		var z:float=(y[ends[0]] if ends[0]>=0 else 0.)-(y[ends[1]] if ends[1]>=0 else 0.)
		var g:float=net.g[e]
		var still:float=va-(net.source[e]/g if g>0. else 0.)
		var push_off:float=g*still/(1.-g*z)
		var d:float=1./float(row[1])-g
		var push_on:float=-d*still/(1.+d*z)
		var hz:float=row[3]
		if id=="VSS": hz=bench.inputs.mph*PULSES_PER_MILE/3600.
		elif hz<=0.: hz=ASSUMED.get(id,32.)
		var full:=-1.
		for c in CHANNELS:
			if data[c].is_empty(): continue
			var off:=0.
			var on:=0.
			var spike:=0.
			var amps:=clamps[c]>=0
			if amps:
				var w:PackedInt32Array=net.ends(bench._wire[clamps[c]])
				var dv:float=(y[w[0]] if w[0]>=0 else 0.)-(y[w[1]] if w[1]>=0 else 0.)
				var part:float=-dv*push_off*net.g[bench._wire[clamps[c]]]
				if absf(part)<1e-4: continue
				on=part/duty-part
				off=-part
			else:
				var r:float=y[pair[c][0]]-y[pair[c][1]]
				off=r*push_off
				on=r*push_on
				if absf(on-off)<.002: continue
				# A spike shows only between the coil and its driver.
				var swing:float=z*(push_on-push_off)
				spike=(on-off)/swing if absf(swing)>.05 else 0.
				if absf(spike)<.5: spike=0.
				if spike!=0. and full<0.: full=_current_share(bench,id,duty)
			if id=="CKP" or id=="CMP": _teeth(data[c],id=="CKP",crank,degrees,on-off)
			elif duty>=.998: bias[c]+=on-off
			else: _pulses(data[c],id,duty,hz,crank,maxf(rpm,1.),step,on-off,spike,full,amps,begin)
			bias[c]+=off
	for c in CHANNELS:
		if data[c].is_empty(): continue
		if clamps[c]<0: _extras(bench,c,data[c],crank,degrees,step)
		var w:PackedFloat32Array=data[c]
		var add:=bias[c]
		var by:=load_by[c]
		for i in count: w[i]=(w[i]+add)*by
	return data

static var _crank_map:=PackedByteArray()
static var _cam_map:=PackedByteArray()
## Angle of the cam magnet against the crank. Not given in the manual.
var cam_phase:=0.


func _teeth(w:PackedFloat32Array,crankshaft:bool,crank:float,degrees:float,swing:float) -> void:
	if _crank_map.is_empty():
		for i in 3600:
			_crank_map.append(1 if crank_tooth(i*.1) else 0)
			_cam_map.append(1 if cam_south(i*.2) else 0)
	var map:=_crank_map if crankshaft else _cam_map
	var x:=fposmod(crank*10.,3600.) if crankshaft else fposmod((crank+cam_phase)*5.,3600.)
	var inc:=degrees*(10. if crankshaft else 5.)
	for i in w.size():
		if map[int(x)]: w[i]+=swing
		x+=inc
		while x>=3600.: x-=3600.


## Walk from pulse to pulse. Between them only a spike needs samples.
func _pulses(w:PackedFloat32Array,id:String,duty:float,hz:float,crank:float,rpm:float,step:float,swing:float,spike:float,full:float,amps:bool,begin:float) -> void:
	var lap:=1./maxf(.5,hz)
	if id.begins_with("INJ"): lap=120./rpm
	elif id.begins_with("COIL"): lap=60./rpm
	# Only the solenoids run on their own clock. The crank angle already
	# includes the wait for everything that is timed to the engine.
	var own:=not (id.begins_with("INJ") or id.begins_with("COIL"))
	var p:=_pulse(id,duty,hz,begin if own else 0.,crank,rpm)
	var length:=p.y
	var count:=w.size()
	var tail:=0.
	if spike!=0. and full>=.12: tail=minf(lap-length,.0045)
	var at:=-p.x
	while at<count*step:
		var first:=maxi(0,ceili(at/step))
		var last:=mini(count,ceili((at+length)/step))
		if amps:
			for i in range(first,last): w[i]+=swing*_rise(id,i*step-at,length)
		else:
			for i in range(first,last): w[i]+=swing
		if tail>0.:
			var over:=mini(count,ceili((at+length+tail)/step))
			for i in range(maxi(0,last),over): w[i]+=spike*_kick(id,(i*step-at-length)*1000.,full)
			# The peak is shorter than a sample on slow sweeps. Never lose it.
			if last>=0 and last<over: w[last]+=spike*(_kick(id,0.,full)-_kick(id,(last*step-at-length)*1000.,full))
		at+=lap


static func _current_share(bench,id:String,duty:float) -> float:
	var part:={"INJ1":["INJ1",0,1.1],"INJ2":["INJ2",0,1.1],"INJ3":["INJ3",0,1.1],"INJ4":["INJ4",0,1.1],"COIL1":["COIL",0,3.9],"COIL2":["COIL",1,3.9],
		"SURGE":["SURGE",0,.5],"TIPS":["TIPS",0,.5],"GATE":["WG",0,.5],"PURGE":["PURGE",0,.53],"IDLE":["IAC",0,1.3],"FIELD":["GEN",0,4.3]}
	if not part.has(id): return 0.
	return clampf(absf(bench.load_amps(part[id][0],part[id][1]))/maxf(.02,duty)/part[id][2],0.,1.15)


## Parts of the wave that no driver makes: generator ripple, the starter
## working against each compression, knock sensor noise and the pulses that
## reach the pressure sensor.
func _extras(bench,c:int,out:PackedFloat32Array,crank:float,degrees:float,step:float) -> void:
	var net=bench.net
	var x=bench.inputs
	var red:String=leads[c][0]
	var black:String=leads[c][1]
	var a:int=net.index[red]
	var b:int=net.index[black]
	var e:int=bench._part.generator
	var amps:float=net.source[e]
	if amps>.5:
		var y:PackedFloat64Array=net.transfer("GEN.B","ENGINE")
		var v:float=(y[a]-y[b])*amps*.22
		if absf(v)>.001:
			# Three phases, six pole pairs, both half waves, belt ratio 2.8
			var hz:float=x.rpm*2.8/60.*36.
			for i in out.size(): out[i]+=v*(absf(cos(PI*fposmod(i*step*hz,1.)-PI*.5))*2.-1.27)
	if x.cranking and bench.pulled.get("starter",false):
		var y:PackedFloat64Array=net.transfer("STA.B","ENGINE")
		var i0:float=net.amps(bench._part.motor)
		var v:float=-(y[a]-y[b])*i0*.24
		if absf(v)>.002:
			for i in out.size():
				var deg:=fposmod(crank+i*degrees,720.)
				var c1:=int(deg/180.)
				# The cylinder of the coming top center loads the starter.
				var cyl:int=S.FIRING_ORDER[(c1+1)%4]-1
				out[i]+=v*(sin(PI*fposmod(deg,180.)/180.)*2.*seal[cyl]-1.)
	for row in [["KS.1","KS.2"],["PCM2.25","PCM2.24"]]:
		if red.trim_suffix("c")==row[0] and x.rpm>0. and not bench.pins.has(row[0]):
			var size:=.012+.05*clampf(x.rpm/6000.,0.,1.)
			for i in out.size():
				var after:=fposmod(crank+i*degrees,180.)
				var burst:=1.+3.*exp(-pow((after-22.)/18.,2.))
				out[i]+=size*burst*sin(TAU*6400.*i*step)*sin(i*.713+crank)
	if (red.begins_with("MAP.1") or red.begins_with("PCM2.23")) and ripple.size()>8 and x.rpm>0.:
		var span:float=net.at("MAP.3c")-net.at("MAP.2c")
		if span>3.5:
			var n:=ripple.size()
			for i in out.size(): out[i]+=ripple[int(fposmod(crank+i*degrees,720.)/720.*n)%n]*.01725*span/5.


func _finish(c:int,w:PackedFloat32Array,start:int) -> Dictionary:
	var out:={"on":not w.is_empty(),"points":PackedVector2Array(),"lo":0.,"hi":0.,"mean":0.,"hz":0.,"duty":0.,"note":"","unit":"A" if clamps[c]>=0 else "V"}
	if w.is_empty(): return out
	var points:=PackedVector2Array()
	points.resize(COLUMNS)
	var low:=INF
	var high:=-INF
	var sum:=0.
	for i in COLUMNS:
		var l:=INF
		var h:=-INF
		for k in FINE:
			var v:=w[start+i*FINE+k]
			l=minf(l,v)
			h=maxf(h,v)
			sum+=v
		points[i]=Vector2(l,h)
		low=minf(low,l)
		high=maxf(high,h)
	out.points=points
	out.lo=low
	out.hi=high
	out.mean=sum/(COLUMNS*FINE)
	# A clamp zeroes itself. The last few milliamps are only rounding.
	if clamps[c]>=0 and low<0. and low>-.05: out.lo=0.
	return out


## Rate and high share of the driver that moves this channel the most. Counting
## edges would count the ringing of a coil too.
func _rate(bench,c:int) -> Array:
	var best:=[0.,0.,""]
	var most:=.12
	var clamp:=clamps[c]
	if clamp<0 and (leads[c][0]=="" or leads[c][1]=="" or not bench.net.index.has(leads[c][0]) or not bench.net.index.has(leads[c][1])): return best
	for row in bench.signals():
		if row[2]<=.0005 or row[2]>=.998: continue
		var swing:=0.
		var up:=false
		if clamp<0:
			var level_of:PackedFloat64Array=bench.two_levels(row,bench.net.index[leads[c][0]],bench.net.index[leads[c][1]])
			swing=absf(level_of[1]-level_of[0])
			up=level_of[1]>level_of[0]
		else:
			var ends:PackedInt32Array=bench.net.ends(bench._wire[clamp])
			var level_of:PackedFloat64Array=bench.two_levels(row,maxi(0,ends[0]),maxi(0,ends[1]))
			swing=absf(level_of[1]-level_of[0])*bench.net.g[bench._wire[clamp]]
			up=true
		if swing<=most: continue
		most=swing
		var id:String=row[4]
		var hz:float=row[3]
		if id.begins_with("INJ"): hz=bench.inputs.rpm/120.
		elif id.begins_with("COIL"): hz=bench.inputs.rpm/60.
		elif id=="VSS": hz=bench.inputs.mph*PULSES_PER_MILE/3600.
		elif hz<=0.: hz=ASSUMED.get(id,32.)
		best=[hz,row[2] if up else 1.-row[2],"Rate estimated" if ASSUMED.has(id) or id=="VSS" else ""]
	return best


# --- slow signals -----------------------------------------------------------

func _rolled(bench,dt:float) -> Array:
	_roll_clock+=dt
	if _roll_clock>=ROLL_STEP or _roll.is_empty():
		_roll_clock=0.
		var row:=[_clock]
		for c in CHANNELS: row.append(_steady(bench,c))
		_roll.append(row)
		while _roll.size()>int(ROLLS[-1]/ROLL_STEP)+2: _roll.pop_front()
	var span:=span_ms()*.001
	shown=[]
	for c in CHANNELS:
		var out:={"on":false,"points":PackedVector2Array(),"lo":INF,"hi":-INF,"mean":0.,"hz":0.,"duty":0.,"note":"","unit":"A" if clamps[c]>=0 else "V","roll":PackedVector2Array()}
		var line:=PackedVector2Array()
		var sum:=0.
		for r in _roll:
			var back:float=_clock-r[0]
			if back>span or is_nan(r[c+1]): continue
			line.append(Vector2(1.-back/span,r[c+1]))
			out.lo=minf(out.lo,r[c+1])
			out.hi=maxf(out.hi,r[c+1])
			sum+=r[c+1]
		out.on=not line.is_empty()
		if out.on: out.mean=sum/line.size()
		else:
			out.lo=0.
			out.hi=0.
		out.roll=line
		shown.append(out)
	return shown


func _steady(bench,c:int) -> float:
	var net=bench.net
	if clamps[c]>=0: return bench.wire_amps(clamps[c])
	if leads[c][0]=="" or leads[c][1]=="" or not net.index.has(leads[c][0]) or not net.index.has(leads[c][1]): return NAN
	var y:PackedFloat64Array=net.transfer(leads[c][0],leads[c][1])
	var a:int=net.index[leads[c][0]]
	var b:int=net.index[leads[c][1]]
	return (net.volts[a]-net.volts[b])*INPUT/(INPUT+maxf(0.,y[a]-y[b]))


## Rate in hertz of a channel, 0 where nothing switches.
func rate(c:int) -> float:
	return shown[c].hz if c<shown.size() else 0.
