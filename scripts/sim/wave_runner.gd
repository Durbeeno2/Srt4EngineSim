## Keeps the pressure waves up to date beside the running engine. A worker
## thread adds one lap at a time while the operating point moves and for a
## while after, then rests. The sound and the lab read the last finished lap.
extends RefCounted

const Waves = preload("res://scripts/sim/gas_waves.gd")
const State = preload("res://scripts/engine_state.gd")
const SETTLE := 14 # Laps after the last change
## Monopole at the tailpipe heard from one metre: air density over 4π.
const RADIATE := 1.18/(4.*PI)
## Part of the intake wave that passes the intercooler, wheel and filter and
## leaves the air box, for the same distance. Estimated.
const SNORKEL := .06*.0032/(1.18*346.)

var waves:=Waves.new()
var note:=PackedFloat32Array() # Sound pressure per rpm over one lap, closed
var gust:=PackedFloat32Array() # Tailpipe flow over its mean, closed
var level:=0. # Loudness of the note per rpm
var tail_mps:=0. # Mean gas speed in the tailpipe
var version:=0
var shown:={} # Last finished lap for the lab
var laps_left:=SETTLE
var picture:=false # The lab page wants the maps below
const COLUMNS := 180
const HOT := [0,4] # Port 1 and turbine inlet
const COOL := [5,6,7,8,9,10,11,12,13] # Turbine outlet to the tips
var _hot_rows:=PackedVector2Array()
var _cool_rows:=PackedVector2Array()

var _point:=PackedFloat64Array()
var _asked:=PackedFloat64Array()
var _thread:Thread
var _go:Semaphore
var _lock:=Mutex.new()
var _busy:=false
var _quit:=false


static func point(s:State) -> PackedFloat64Array:
	return PackedFloat64Array([maxf(s.rpm,150.),s.manifold_kpa,s.charge_kpa,s.baro_kpa,s.intercooler_out_temp_c+281.15,
		s.exhaust_gas_temp_c+273.15,s.wastegate_open,s.ignition_advance_deg,s.afr if s.afr>6. else 14.7,s.burn_mask,
		s.sealing[0],s.sealing[1],s.sealing[2],s.sealing[3]])


static func _moved(a:PackedFloat64Array,b:PackedFloat64Array) -> bool:
	if a.size()!=b.size(): return true
	for i in a.size():
		var room:float=[.012*b[0],.9+.006*b[1],2.,1.,4.,14.,.02,1.2,.35,.5,.02,.02,.02,.02][i]
		if absf(a[i]-b[i])>room: return true
	return false


func _apply(p:PackedFloat64Array) -> void:
	waves.rpm=p[0]
	waves.plenum_kpa=p[1]
	waves.charge_kpa=p[2]
	waves.baro_kpa=p[3]
	waves.plenum_k=p[4]
	waves.exhaust_k=p[5]
	waves.gate=p[6]
	waves.advance=p[7]
	waves.afr=p[8]
	waves.burning=int(p[9])
	for c in 4: waves.sealing[c]=p[10+c]


## While the engine speeds up, a lap ends elsewhere than it began. Spread that
## difference over the lap, or it would click each time around.
static func _closed(a:PackedFloat32Array) -> PackedFloat32Array:
	var n:=a.size()
	var gap:=a[n-1]-a[0]+.5*(a[n-1]-a[n-2]+a[1]-a[0])
	var out:=a.duplicate()
	for i in n: out[i]-=gap*(float(i)/n-.5)
	return out


func _publish() -> void:
	var n:=waves.n
	var tail:=_closed(waves.tail)
	var inlet:=_closed(waves.inlet)
	var a:=PackedFloat32Array()
	var b:=PackedFloat32Array()
	a.resize(n+1)
	b.resize(n+1)
	var mean:=0.
	for v in tail: mean+=v
	mean/=n
	# Crank degrees per second are six times the engine speed.
	var k:=6.*.5*n/720.
	var sum:=0.
	for i in n:
		var next:=i+1 if i<n-1 else 0
		var v:=k*(RADIATE*(tail[next]-tail[i-1])+SNORKEL*RADIATE*(inlet[next]-inlet[i-1]))
		a[i]=v
		sum+=v*v
		b[i]=maxf(0.,tail[i]/maxf(1e-4,mean))
	a[n]=a[0]
	b[n]=b[0]
	var hot:=PackedFloat32Array()
	var cool:=PackedFloat32Array()
	if picture:
		if _hot_rows.is_empty():
			_hot_rows=_places(HOT,22)
			_cool_rows=_places(COOL,56)
		hot=_map(_hot_rows)
		cool=_map(_cool_rows)
	_lock.lock()
	note=a
	gust=b
	level=sqrt(sum/n)
	tail_mps=mean/(Waves.PIPES[Waves.COLD-2][2]*1e-6)
	shown={"n":n,"cylinder":waves.cylinder,"ports":waves.ports,"turbine":waves.turbine,"runner":waves.runner,"tail":waves.tail,
		"back":waves.back_kpa,"air":waves.air_gs,"rpm":waves.rpm,"plenum":waves.plenum_kpa,"pulses":waves.plenum}
	if picture:
		shown["hot"]=hot
		shown["cool"]=cool
	version+=1
	_lock.unlock()


## Evenly spaced places along a row of pipes: pipe and share of its length.
static func _places(pipes:Array,rows:int) -> PackedVector2Array:
	var whole:=0.
	for p in pipes: whole+=Waves.PIPES[p][1]
	var out:=PackedVector2Array()
	for r in rows:
		var at:=(r+.5)/rows*whole
		for p in pipes:
			if at<=Waves.PIPES[p][1]:
				out.append(Vector2(p,at/Waves.PIPES[p][1]))
				break
			at-=Waves.PIPES[p][1]
	return out


## Pressure over distance (rows) and crank angle (columns), kPa gauge.
func _map(rows:PackedVector2Array) -> PackedFloat32Array:
	var out:=PackedFloat32Array()
	out.resize(rows.size()*COLUMNS)
	for r in rows.size():
		for c in COLUMNS: out[r*COLUMNS+c]=waves.pressure(int(rows[r].x),rows[r].y,(c+.5)*720./COLUMNS)
	return out


## One lap here and now, for tests and for the lab with the engine off.
func now(p:PackedFloat64Array,laps:=1) -> void:
	_apply(p)
	for i in laps: waves.solve()
	_publish()


## Ask for the next lap. Returns at once. Nothing happens while the last lap
## is still running or when the engine has settled.
func follow(p:PackedFloat64Array) -> void:
	_lock.lock()
	var busy:=_busy
	_lock.unlock()
	if busy: return
	if _moved(_asked,p):
		laps_left=SETTLE
		_asked=p
	if laps_left<=0: return
	laps_left-=1
	if _thread==null:
		_thread=Thread.new()
		_go=Semaphore.new()
		if _thread.start(_work,Thread.PRIORITY_LOW)!=OK:
			_thread=null
			now(p)
			return
	_lock.lock()
	_point=p
	_busy=true
	_lock.unlock()
	_go.post()


func _work() -> void:
	while true:
		_go.wait()
		_lock.lock()
		var leave:=_quit
		var p:=_point.duplicate()
		_lock.unlock()
		if leave: return
		_apply(p)
		waves.solve()
		_publish()
		_lock.lock()
		_busy=false
		_lock.unlock()


## Tables of the last finished lap.
func take() -> Array:
	_lock.lock()
	var out:=[note,gust,level,tail_mps,version]
	_lock.unlock()
	return out


func close() -> void:
	if _thread==null: return
	_lock.lock()
	_quit=true
	_lock.unlock()
	_go.post()
	_thread.wait_to_finish()
	_thread=null
	_quit=false
	_busy=false


func _notification(what:int) -> void:
	# Methods of a freed object can't be called any more, so no close() here.
	if what==NOTIFICATION_PREDELETE and _thread!=null:
		_lock.lock()
		_quit=true
		_lock.unlock()
		_go.post()
		_thread.wait_to_finish()
