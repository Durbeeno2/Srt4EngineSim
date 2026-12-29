## Pressure waves in the stock intake and exhaust over one four-stroke lap
## of all four cylinders. A pipe holds one wave for each direction. At a
## valve, the throttle, the turbine, a change of bore and the open tailpipe
## part of a wave passes and part of it returns. The state carries over, so
## calling solve() again and again follows the engine from lap to lap.
##
## Port, runner, turbine and downpipe sizes come from the 3D model. PL/SRT-4
## 11-1 gives the rest of the system: converter, extension pipe with two
## resonators, tailpipe and no muffler. The factory pipe is 2.25 inch.
## Lengths behind the downpipe, valve flow, pipe temperatures and losses are
## estimates. The flow carries waves along and strong waves steepen on their
## way out, which gives the note its edge.
extends RefCounted

const S = preload("res://scripts/engine_specs.gd")
const Kin = preload("res://scripts/sim/kinematics.gd")
const R := 287.
const CFM_TO_M2 := .000471947/107.81
const STEPS := [512,768,1024,1536,2048]
const FUEL_J := 43.4e6
const KEPT := .85 # Share of the fuel heat that the walls do not take before the valve opens
## [name, length m, area mm², part of the exhaust gas temperature kept, pass gain, treble gain]
const PIPES := [
	["Port 1",.359,900.,1.,.985,.97],["Port 2",.264,900.,1.,.985,.97],["Port 3",.169,900.,1.,.985,.97],["Port 4",.190,900.,1.,.985,.97],
	["Turbine inlet",.164,1000.,1.,.985,.97],
	["Turbine outlet",.39,1800.,.93,.98,.95],["Downpipe",.47,2206.,.89,.98,.95],["Converter",.15,4000.,.92,.90,.70],
	["Extension pipe",.95,2290.,.74,.97,.92],["Resonator 1",.30,7850.,.64,.88,.60],["Mid pipe",.55,2290.,.57,.98,.94],
	["Resonator 2",.30,7850.,.50,.88,.60],["Tailpipe",1.45,2290.,.40,.965,.90],["Tips",.15,6200.,.34,.99,.97],
	["Runner 1",.303,1450.,0.,.98,.95],["Runner 2",.303,1450.,0.,.98,.95],["Runner 3",.303,1450.,0.,.98,.95],["Runner 4",.303,1450.,0.,.98,.95],
	["Charge pipe",1.05,2300.,0.,.97,.90],
]
const LOOP := 4
const COLD := 14
const CHARGE := 18
const PLENUM_M3 := .0031
## Lift in mm and flow of both valves of a cylinder in cfm at 28 inches of
## water. Typical for these valve sizes, not measured on this head.
const FLOW_IN := [[0.,0.],[1.27,42.],[2.54,82.],[3.81,120.],[5.08,152.],[6.35,176.],[7.62,193.],[8.89,206.]]
const FLOW_EX := [[0.,0.],[1.27,38.],[2.54,75.],[3.81,107.],[5.08,132.],[6.35,151.],[7.62,163.],[8.89,171.]]

## Operating point, set before solve().
var rpm:=784.
var plenum_kpa:=35.
var charge_kpa:=101.3
var baro_kpa:=101.3
var plenum_k:=305.
var exhaust_k:=650.
var gate:=0. # Wastegate opening
var advance:=10.
var afr:=14.7
var burning:=15 # Cylinders that fire, bit 0 is cylinder 1
var sealing:=PackedFloat64Array([1.,1.,1.,1.]) # Compression of each cylinder

## Results over the last lap. Index 0 is cylinder 1 at firing top center.
var n:=0
var tail:=PackedFloat32Array() # Flow out of the tailpipe, m³/s
var inlet:=PackedFloat32Array() # Wave toward the compressor, Pa
var cylinder:=PackedFloat32Array() # Four laps in a row, kPa absolute
var ports:=PackedFloat32Array() # Exhaust ports, kPa gauge, four in a row
var turbine:=PackedFloat32Array() # Before the turbine, kPa gauge
var runner:=PackedFloat32Array() # Intake ports, kPa absolute, four in a row
var plenum:=PackedFloat32Array() # Pulses in the plenum around its mean, kPa
var trapped_mg:=PackedFloat64Array([0.,0.,0.,0.]) # Air and gas at intake closing
var air_gs:=0.
var exhaust_gs:=0.
var back_kpa:=0. # Mean gauge pressure before the turbine
var laps:=0

var _f:=PackedFloat32Array() # Waves away from the engine, all pipes in a row
var _g:=PackedFloat32Array() # Waves toward the engine
var _vol:=PackedFloat64Array()
var _in:=PackedFloat64Array()
var _ex:=PackedFloat64Array()
var _burn:=PackedFloat64Array()
var _less:=PackedFloat64Array() # Ratio of specific heats less one
var _mass:=PackedFloat64Array()
var _heat:=PackedFloat64Array() # Mass times temperature
var _last:=PackedFloat64Array() # Wave filters
var _speed:=PackedFloat64Array()
var _mean:=PackedFloat64Array() # Steady part of each wave
var _calm:=PackedFloat64Array()
var _plenum:=0.
var _draw:=0. # Mean flow out of the plenum, m³/s
var _tip:=0.
var _set_for:=Vector2(-99.,-99.)


static func _table(t:Array,x:float) -> float:
	for i in range(1,t.size()):
		if x<=t[i][0]: return lerpf(t[i-1][1],t[i][1],(x-t[i-1][0])/(t[i][0]-t[i-1][0]))
	return t[-1][1]


func _resample(a:PackedFloat32Array,rows:int,from:int,to:int) -> PackedFloat32Array:
	var out:=PackedFloat32Array()
	out.resize(rows*to)
	if from<=0: return out
	for r in rows:
		for i in to:
			var x:=float(i)*from/to
			var k:=int(x)
			var b:=a[r*from+(k+1)%from]
			out[r*to+i]=a[r*from+k]+(b-a[r*from+k])*(x-k)
	return out


func _layout(count:int) -> void:
	_f=_resample(_f,PIPES.size(),n,count)
	_g=_resample(_g,PIPES.size(),n,count)
	var fresh:=n==0
	n=count
	for a in [_vol,_in,_ex,_burn,_less]: a.resize(n+1)
	tail.resize(n)
	inlet.resize(n)
	turbine.resize(n)
	plenum.resize(n)
	for a in [cylinder,ports,runner]: a.resize(4*n)
	var piston:=PI*.25*S.BORE*S.BORE*1e-6
	var clear:=S.STROKE*.001*piston/(S.COMPRESSION-1.)
	for i in n+1:
		var a:=i*720./n
		_vol[i]=clear+piston*Kin.piston_mm(a)*.001
		_in[i]=_table(FLOW_IN,Kin.intake_lift_mm(a))*CFM_TO_M2
		_ex[i]=_table(FLOW_EX,Kin.exhaust_lift_mm(a))*CFM_TO_M2
		_less[i]=.285 if a>12. and a<385. else .37
	_set_for=Vector2(-99.,-99.)
	if fresh:
		_last.resize(2*PIPES.size())
		_speed.resize(PIPES.size())
		_mean.resize(PIPES.size())
		_calm.resize(PIPES.size())
		for c in 4:
			var at:=int(fposmod(-S.FIRE_OFFSET_DEG[c],720.)/720.*n)
			_mass.append(plenum_kpa*1000.*_vol[at]/(R*600.))
			_heat.append(_mass[c]*600.)


## Burn between spark and the end of combustion, as shares per step.
func _flame() -> void:
	# Weak charges hold more burned gas and burn slower.
	var span:=60.*pow(maxf(rpm,300.)/3000.,.16)*(1.+.35*clampf((75.-plenum_kpa)/45.,0.,1.))
	if absf(advance-_set_for.x)<.4 and absf(span-_set_for.y)<1.: return
	_set_for=Vector2(advance,span)
	var start:=-advance+14.
	var last:=0.
	_burn.fill(0.)
	# Follow the crank from before top center, so begin late in the lap.
	var first:=int(floor(start/720.*n))
	for k in int(span*1.2/720.*n)+2:
		var u:=maxf(0.,((first+k+1)*720./n-start)/span)
		var x:=1.-exp(-6.908*pow(u,3.))
		_burn[posmod(first+k,n)]=x-last
		last=x


func solve() -> void:
	var want:=120./maxf(rpm,150.)*13000.
	var count:int=STEPS[-1]
	for s:int in STEPS:
		if s>=want:
			count=s
			break
	# Keep the present grid while it is close enough. A change costs a lap.
	if n==0 or count!=n and (want>n*1.25 or want<n*.5): _layout(count)
	_flame()
	var steps:=n
	var dt:=120./maxf(rpm,150.)/steps
	var pb:=baro_kpa*1000.
	var pm:=plenum_kpa*1000.
	var pipes:=PIPES.size()
	# Delay in steps with the flow and against it
	var whole:=PackedInt32Array()
	var part:=PackedFloat64Array()
	var upward:=PackedInt32Array()
	var rest_of:=PackedFloat64Array()
	var ahead:=PackedFloat64Array() # Extra steps gained per pascal
	var pass_g:=PackedFloat64Array()
	var soft:=PackedFloat64Array()
	var y:=PackedFloat64Array() # Volume flow per pressure, up to a shared factor
	var z:=PackedFloat64Array() # Pressure per mass flow
	for a in [part,rest_of,ahead,pass_g,soft,y,z]: a.resize(pipes)
	whole.resize(pipes)
	upward.resize(pipes)
	for k in pipes:
		var row:Array=PIPES[k]
		var t:=lerpf(300.,exhaust_k,row[3]) if k<COLD else plenum_k
		var c:=sqrt((1.33 if k<COLD else 1.4)*R*t)
		_speed[k]=c
		var hot:=pb+back_kpa*1000. if k<=LOOP else pb
		var u:=minf(.45*c,exhaust_gs*.001*R*t/(hot*row[2]*1e-6)*(.25 if k<LOOP else 1.)) if k<COLD else 0.
		var d:=clampf(row[1]/((c+u)*dt),2.,steps-3.)
		whole[k]=int(d)
		part[k]=d-whole[k]
		ahead[k]=.86*d/hot if k<COLD else 0.
		d=clampf(row[1]/((c-u)*dt),2.,steps-3.)
		upward[k]=int(d)
		rest_of[k]=d-upward[k]
		pass_g[k]=row[4]
		# One pole that leaves the given gain at 2 kHz
		var w:=TAU*2000.*dt
		var q:float=float(row[5])*float(row[5])
		var b:=2.-(cos(minf(w,3.))*2.)
		soft[k]=0. if q>.999 or w>2.6 else clampf(1.-(-b+sqrt(b*b+4.*b*(1./q-1.)))/(2.*(1./q-1.)),0.,.9)
		y[k]=row[2]*1e-6*c
		z[k]=c/(row[2]*1e-6)
	# Fixed scattering shares of the plain joints behind the turbine
	var share:=PackedFloat64Array()
	share.resize(pipes)
	for k in range(LOOP+1,COLD-1): share[k]=(y[k]-y[k+1])/(y[k]+y[k+1])
	var spread:=y[LOOP]
	for c in 4: spread+=y[c]
	var nozzle:=(600.+855.*clampf(gate,0.,1.))*.73e-6
	var rest:=.2*exhaust_gs*exhaust_gs # Steady loss of the system behind it, Pa
	var rt_ex:=R*exhaust_k
	# Hot ports warm the charge, most at low speed. Set by the cycle calculation.
	var charge_k:=plenum_k+clampf(45.-.0075*rpm,4.,40.)*clampf(plenum_kpa/200.,.25,1.)
	var rt_in:=R*charge_k
	var bore_in:=pow(PIPES[COLD][2]*1e-6,2.)
	var bore_t:=pow(PIPES[LOOP][2]*1e-6,2.)
	var yin:=y[COLD]/(1.4*pm)
	var ych:=y[CHARGE]/(1.4*pm)
	# Throttle as a small-signal resistance in line with the charge pipe
	var drop:=maxf(150.,(charge_kpa-plenum_kpa)*1000.)
	var gth:=_draw/(2.*drop) if plenum_kpa>charge_kpa*.53 else 0.
	gth=gth*ych/maxf(1e-12,gth+ych)
	var stiff:=1.4*pm/PLENUM_M3*dt
	var tip_k:=clampf(1.-exp(-dt*_speed[COLD-1]/(.0445*1.05)),.05,1.) # Falls from full return near ka = 1
	var off:=PackedInt32Array()
	for c in 4: off.append(int(round(S.FIRE_OFFSET_DEG[c]/720.*steps)))
	var closing:=int(ceil(fposmod(360.+S.INTAKE_CENTERLINE_ATDC+S.INTAKE_DURATION*.5,720.)/720.*steps))
	var heat:=PackedFloat64Array([0.,0.,0.,0.])
	for c in 4: heat[c]=_fuel_heat(c,_mass[c])
	var in_kg:=0.
	var out_kg:=0.
	var back:=0.
	var drawn:=0.
	var pp:=_plenum
	var tip:=_tip
	var f:=_f
	var g:=_g
	var last:=_last
	var mean:=_mean
	var calm:=_calm
	var x:=0.
	var out_tail:=tail
	var out_inlet:=inlet
	var out_turbine:=turbine
	var out_ports:=ports
	var out_runner:=runner
	var out_plenum:=plenum
	var out_cylinder:=cylinder
	var vol:=_vol
	var open_in:=_in
	var open_ex:=_ex
	var flame:=_burn
	var gas:=_less
	var mass:=_mass
	var hot_m:=_heat
	for i in steps:
		var j:=0
		var j2:=0
		var b:=0
		# --- turbine inlet pipe meets the four port branches
		b=LOOP*steps
		j=i-upward[LOOP]
		if j<0: j+=steps
		j2=j-1 if j>0 else steps-1
		var gl:=(g[b+j]+(g[b+j2]-g[b+j])*rest_of[LOOP]-calm[LOOP])*pass_g[LOOP]+calm[LOOP]
		gl+=(last[2*LOOP]-gl)*soft[LOOP]
		last[2*LOOP]=gl
		j=i-whole[LOOP]
		if j<0: j+=steps
		x=i-whole[LOOP]-part[LOOP]+clampf((f[b+j]-mean[LOOP])*ahead[LOOP],-.4*whole[LOOP],whole[LOOP]-1.)
		if x<0.: x+=steps
		j2=int(x)
		x-=j2
		j=j2+1 if j2<steps-1 else 0
		var ft:=(f[b+j2]+(f[b+j]-f[b+j2])*x-mean[LOOP])*pass_g[LOOP]+mean[LOOP]
		ft+=(last[2*LOOP+1]-ft)*soft[LOOP]
		last[2*LOOP+1]=ft
		var meet:=y[LOOP]*gl
		var a0:=0.
		var a1:=0.
		var a2:=0.
		var a3:=0.
		var flow:=0.
		for c in 4:
			# --- waves that arrive at the exhaust port and at the joint
			b=c*steps
			j=i-upward[c]
			if j<0: j+=steps
			j2=j-1 if j>0 else steps-1
			var ga:=(g[b+j]+(g[b+j2]-g[b+j])*rest_of[c]-calm[c])*pass_g[c]+calm[c]
			ga+=(last[2*c]-ga)*soft[c]
			last[2*c]=ga
			j=i-whole[c]
			if j<0: j+=steps
			x=i-whole[c]-part[c]+clampf((f[b+j]-mean[c])*ahead[c],-.4*whole[c],whole[c]-1.)
			if x<0.: x+=steps
			j2=int(x)
			x-=j2
			j=j2+1 if j2<steps-1 else 0
			var fa:=(f[b+j2]+(f[b+j]-f[b+j2])*x-mean[c])*pass_g[c]+mean[c]
			fa+=(last[2*c+1]-fa)*soft[c]
			last[2*c+1]=fa
			meet+=y[c]*fa
			if c==0: a0=fa
			elif c==1: a1=fa
			elif c==2: a2=fa
			else: a3=fa
			# --- cylinder
			var li:=i-off[c]
			if li<0: li+=steps
			var v:=vol[li]
			var m:=mass[c]
			var h:=hot_m[c]
			var p:=R*h/v
			var t:=h/m
			var mx:=0.
			var area:=open_ex[li]
			if area>0.:
				var d:=p-pb-2.*ga
				var up:=p if d>=0. else maxf(2e4,pb+2.*ga)
				var rho:=up/(R*t) if d>=0. else up/rt_ex
				var k2:=2.*area*area*rho
				var gap:=absf(d)
				var q:=.5*(sqrt(k2*z[c]*k2*z[c]+4.*k2*gap)-k2*z[c])
				k2*=maxf(.49,1.-1.13*maxf(0.,gap-z[c]*q)/up)
				q=minf(.5*(sqrt(k2*z[c]*k2*z[c]+4.*k2*gap)-k2*z[c]),area*.667*sqrt(rho*up))
				mx=q if d>=0. else -q
			f[b+i]=ga+mx*z[c]
			out_ports[b+i]=(2.*ga+mx*z[c])*.001
			# --- intake runner
			var r:=COLD+c
			b=r*steps
			j=i-whole[r]
			if j<0: j+=steps
			j2=j-1 if j>0 else steps-1
			var fv:=(f[b+j]+(f[b+j2]-f[b+j])*part[r])*pass_g[r]
			fv+=(last[2*r+1]-fv)*soft[r]
			last[2*r+1]=fv
			var gm:=(g[b+j]+(g[b+j2]-g[b+j])*part[r])*pass_g[r]
			gm+=(last[2*r]-gm)*soft[r]
			last[2*r]=gm
			var mi:=0.
			area=open_in[li]
			if area>0.:
				var face:=pm+2.*fv
				var d:=face-p
				var up:=maxf(5e3,face) if d>=0. else p
				var rho:=up/rt_in if d>=0. else up/(R*t)
				var k2:=2.*area*area*rho
				var gap:=absf(d)
				var q:=.5*(sqrt(k2*z[r]*k2*z[r]+4.*k2*gap)-k2*z[r])
				if d>=0.:
					# Total pressure at the valve, static plus the flow's head
					up=maxf(5e3,face-q*z[r]+.5*q*q*rt_in/(up*bore_in))
					rho=up/rt_in
				k2=2.*area*area*rho*maxf(.49,1.-1.07*maxf(0.,gap-z[r]*q)/up)
				q=minf(.5*(sqrt(k2*z[r]*k2*z[r]+4.*k2*gap)-k2*z[r]),area*.685*sqrt(rho*up))
				mi=q if d>=0. else -q
			g[b+i]=fv-mi*z[r]
			out_runner[c*steps+i]=(pm+2.*fv-mi*z[r])*.001
			# Runner mouth at the plenum, with the entry loss of the inflow
			var u:=yin*(pp-2.*gm)
			if u>0.: u*=1.-minf(.3,.75*pm/rt_in*u/(1450e-6*1450e-6)*yin)
			f[b+i]=gm+u/yin
			flow+=u
			# --- energy and mass
			var dv:=vol[li+1]-v
			var less:=gas[li]
			var burn:=flame[li]
			var dh:=-less*p*(1.-.66*dv/v)*dv/R+(less+1.)*dt*((mi*charge_k if mi>0. else mi*t)-(mx*t if mx>0. else mx*exhaust_k))
			if burn>0.: dh+=heat[c]*burn
			m=maxf(1e-7,m+(mi-mx)*dt)
			h=maxf(m*230.,h+dh)
			if li==closing:
				trapped_mg[c]=m*1e6
				if sealing[c]<.999:
					# A leaking cylinder loses charge on the way up.
					m*=sealing[c]
					h*=sealing[c]
				heat[c]=_fuel_heat(c,m)
			mass[c]=m
			hot_m[c]=h
			out_cylinder[c*steps+i]=p*.001
			in_kg+=mi*dt
		# --- joint of the branches
		var pj:=2.*meet/spread
		b=i
		g[b]=pj-a0
		g[b+steps]=pj-a1
		g[b+2*steps]=pj-a2
		g[b+3*steps]=pj-a3
		f[LOOP*steps+i]=pj-gl
		# --- turbine and wastegate between two pipes
		var k:=LOOP+1
		b=k*steps
		j=i-upward[k]
		if j<0: j+=steps
		j2=j-1 if j>0 else steps-1
		var gt:=(g[b+j]+(g[b+j2]-g[b+j])*rest_of[k]-calm[k])*pass_g[k]+calm[k]
		gt+=(last[2*k]-gt)*soft[k]
		last[2*k]=gt
		j=i-whole[k]
		if j<0: j+=steps
		x=i-whole[k]-part[k]+clampf((f[b+j]-mean[k])*ahead[k],-.4*whole[k],whole[k]-1.)
		if x<0.: x+=steps
		j2=int(x)
		x-=j2
		j=j2+1 if j2<steps-1 else 0
		var fk:=(f[b+j2]+(f[b+j]-f[b+j2])*x-mean[k])*pass_g[k]+mean[k]
		fk+=(last[2*k+1]-fk)*soft[k]
		last[2*k+1]=fk
		var push:=2.*(ft-gt)-rest
		var up3:=maxf(2e4,pb+2.*(ft if push>=0. else gt))
		var zt:=z[LOOP]+z[k]
		var kt:=2.*nozzle*nozzle*up3/rt_ex
		var size:=absf(push)
		var mt:=.5*(sqrt(kt*zt*kt*zt+4.*kt*size)-kt*zt)
		up3=maxf(2e4,up3-mt*(z[LOOP] if push>=0. else z[k])+.5*mt*mt*rt_ex/(up3*bore_t))
		kt=2.*nozzle*nozzle*up3/rt_ex*maxf(.49,1.-1.13*maxf(0.,size-zt*mt)/up3)
		mt=minf(.5*(sqrt(kt*zt*kt*zt+4.*kt*size)-kt*zt),nozzle*.667*up3/sqrt(rt_ex))
		if push<0.: mt=-mt
		g[LOOP*steps+i]=ft-mt*z[LOOP]
		f[b+i]=gt+mt*z[k]
		out_turbine[i]=(2.*ft-mt*z[LOOP])*.001
		back+=out_turbine[i]
		out_kg+=mt*dt
		# --- the rest of the system, one change of bore after another
		while k<COLD-1:
			var e:=k+1
			var be:=e*steps
			j=i-upward[e]
			if j<0: j+=steps
			j2=j-1 if j>0 else steps-1
			var gb:=(g[be+j]+(g[be+j2]-g[be+j])*rest_of[e]-calm[e])*pass_g[e]+calm[e]
			gb+=(last[2*e]-gb)*soft[e]
			last[2*e]=gb
			j=i-whole[e]
			if j<0: j+=steps
			x=i-whole[e]-part[e]+clampf((f[be+j]-mean[e])*ahead[e],-.4*whole[e],whole[e]-1.)
			if x<0.: x+=steps
			j2=int(x)
			x-=j2
			j=j2+1 if j2<steps-1 else 0
			var fn:=(f[be+j2]+(f[be+j]-f[be+j2])*x-mean[e])*pass_g[e]+mean[e]
			fn+=(last[2*e+1]-fn)*soft[e]
			last[2*e+1]=fn
			var s:=share[k]
			f[be+i]=(1.+s)*fk-s*gb
			g[k*steps+i]=(1.-s)*gb+s*fk
			fk=fn
			k=e
		# --- open tailpipe. Bass returns inverted, treble leaves.
		tip+=(fk-tip)*tip_k
		g[k*steps+i]=-tip
		out_tail[i]=y[k]/(1.33*pb)*(fk+tip)
		# --- plenum, throttle and charge pipe
		b=CHARGE*steps
		j=i-whole[CHARGE]
		if j<0: j+=steps
		j2=j-1 if j>0 else steps-1
		var hb:=(g[b+j]+(g[b+j2]-g[b+j])*part[CHARGE])*pass_g[CHARGE]
		var ho:=(f[b+j]+(f[b+j2]-f[b+j])*part[CHARGE])*pass_g[CHARGE]
		ho+=(last[2*CHARGE+1]-ho)*soft[CHARGE]
		last[2*CHARGE+1]=ho
		var qt:=gth*(2.*hb-pp)
		f[b+i]=hb-qt/ych
		g[b+i]=-.45*ho # Intercooler tank
		out_inlet[i]=ho
		pp+=stiff*(_draw+qt-flow)
		pp*=1.-dt*6.
		out_plenum[i]=pp*.001
		drawn+=flow
	_f=f
	_g=g
	_last=last
	_mass=mass
	_heat=hot_m
	tail=out_tail
	inlet=out_inlet
	turbine=out_turbine
	ports=out_ports
	runner=out_runner
	plenum=out_plenum
	cylinder=out_cylinder
	for k in COLD:
		var sum:=0.
		var sum_g:=0.
		for i in range(k*steps,(k+1)*steps,4):
			sum+=f[i]
			sum_g+=g[i]
		_mean[k]=sum*4./steps
		_calm[k]=sum_g*4./steps
	_plenum=pp
	_tip=tip
	_draw=lerpf(_draw,maxf(0.,drawn/steps),.5) if laps>0 else maxf(0.,drawn/steps)
	var lap_s:=dt*steps
	air_gs=in_kg/lap_s*1000.
	exhaust_gs=out_kg/lap_s*1000.
	back_kpa=back/steps
	laps+=1


## Heat that the charge of a cylinder releases, as mass times temperature.
func _fuel_heat(c:int,charge:float) -> float:
	if not (burning&(1<<c)): return 0.
	var fuel:=charge*.94/(1.+maxf(8.,afr))
	return .3/R*fuel*FUEL_J*(KEPT-60./maxf(rpm,600.))*minf(1.,maxf(8.,afr)/14.7)


## Pressure in a pipe in kPa gauge at a share of its length and a crank angle.
func pressure(pipe:int,along:float,crank:float) -> float:
	if n==0: return 0.
	var i:=int(fposmod(crank,720.)/720.*n)
	var dt:=120./maxf(rpm,150.)/n
	var d:float=PIPES[pipe][1]/(_speed[pipe]*dt)
	var a:=_f[pipe*n+posmod(i-int(along*d),n)]
	var b:=_g[pipe*n+posmod(i-int((1.-along)*d),n)]
	return (a+b)*.001
