## Zero-dimensional, SI-derived flow primitives. Pressures absolute kPa, gas
## mass g, volume L, temperature °C, area mm², time seconds, heat kJ. Continuity
## and isentropic choking per NASA Glenn, "Mass Flow Choking". Discharge factors,
## control volumes and loss coefficients are estimates, not SRT-4 flow-bench data.
extends RefCounted

const R := 0.28705  # kPa L / (g K)
const GAMMA := 1.4
const CRITICAL := 0.528281788
const KPA_PSI := 6.89475729
const SEA := 101.325


static func ambient(altitude_m:float) -> float:
	return SEA * pow(1.0 - 2.25577e-5 * clampf(altitude_m,-400.0,5000.0),5.25588)


static func density(kpa:float, c:float) -> float:
	return maxf(0.0,kpa) / (R * maxf(1.0,c+273.15))


## Signed mass flow, choosing the upstream total temperature in either direction.
## p [kPa] × A [mm²] × sqrt(1 / (R [J/kg/K] × T)) directly gives g/s.
static func port(p1:float,p2:float,t1:float,t2:float,area:float,cd:=0.75) -> float:
	if area <= 0 or p1 == p2 or cd <= 0: return 0.0
	var hi := maxf(p1,p2)
	if hi <= 0: return 0.0
	var ratio := maxf(CRITICAL,minf(p1,p2)/hi)
	var temp := maxf(1.0,273.15+(t1 if p1>p2 else t2))
	var flux := 2.0*GAMMA/(GAMMA-1.0) * (pow(ratio,2.0/GAMMA) - pow(ratio,(GAMMA+1.0)/GAMMA))
	return signf(p1-p2)*area*cd*hi*sqrt(maxf(0.0,flux)/(1000.0*R*temp))


## Limit an unchoked transfer by the two finite gas compliances (kPa/g).
## Backward step for dm = request * sqrt(1 - dm/equilibrium_mass).
## With no receiver compliance this is a constant-pressure boundary.
static func transfer(request_g:float,dp:float,compliance:float) -> float:
	if is_zero_approx(dp) or compliance <= 0.0: return 0.0
	var r := absf(request_g * compliance / dp)
	return request_g * 2.0 / (sqrt(r*r + 4.0) + r)


## Pressure at the intersection of the centrifugal pump curve H0 − k Q²
## and parallel return paths Q_i = C_i sqrt(H). Returns kPa for L/min units.
static func pump_head(shutoff_kpa:float,slope:float,sum_c:float) -> float:
	return maxf(shutoff_kpa,0.0)/(1.0+maxf(0.0,slope)*sum_c*sum_c)


## Thermal exchange between two finite capacities, integrated analytically.
## Positive kJ leaves the first node and enters the second. A reservoir
## (ambient air) has zero inverse capacity.
static func heat(dt:float,a:float,b:float,ua_kw_k:float,inv_a:float,inv_b:=0.0) -> float:
	var total := inv_a + inv_b
	if total <= 0 or dt <= 0 or ua_kw_k <= 0: return 0
	return (a-b)*(1.0-exp(-dt*ua_kw_k*total))/total


## Well-mixed gas volume. For the reduced-temperature model, each inbound
## gram carries its sensible heat. Outflow has the current mixed temperature.
## This keeps transport conservative without a spurious low-rpm flow floor.
class Volume:
	var litres:float
	var g:float
	var c:float

	func _init(size_l:float,pressure:float,temperature:float) -> void:
		litres=maxf(.001,size_l)
		fill(pressure,temperature)

	func fill(pressure:float,temperature:float) -> void:
		c=temperature
		g=maxf(0.0,pressure)/compliance()

	func compliance() -> float:
		return R*maxf(1.0,c+273.15)/litres

	## The receiving gas changes temperature on mixing. Its pressure
	## gain per gram follows the incoming temperature, not the old one.
	func entry_slope(incoming_c:float) -> float:
		return R*maxf(1.,incoming_c+273.15)/litres

	func kpa() -> float:
		return g*compliance()

	func take(amount:float) -> float:
		var moved:=clampf(amount,0.0,g)
		g-=moved
		return moved

	func add(amount:float,temperature:float) -> void:
		if amount<=0: return
		g+=amount
		c+=(temperature-c)*(amount/g)

	func send(other:Volume,amount:float) -> float:
		if amount < 0: return -other.send(self,-amount)
		var moved:=take(amount)
		other.add(moved,c)
		return moved


static func exchange(a:Volume,b:Volume,request_g:float) -> float:
	var dp:=a.kpa()-b.kpa()
	if request_g*dp<=0.: return 0.
	var donor_c:=a.c if request_g>0. else b.c
	var slope:=a.entry_slope(donor_c)+b.entry_slope(donor_c)
	return a.send(b,transfer(request_g,dp,slope))
