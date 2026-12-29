## A digital multimeter on the live loom. Volts and ohms use two leads.
## Current is read with an inductive clamp around one wire, so no circuit
## has to be opened. Input resistance, count and time base follow an
## ordinary automotive meter with a 10 megohm input and 4,000 counts.
extends RefCounted

const Loom = preload("res://scripts/circuits/loom.gd")
enum {VOLTS,AC,OHMS,BEEP,AMPS,HERTZ,DUTY}
const MODES := [["V DC","Volts DC"],["V AC","Volts AC"],["Ω","Resistance"],["BEEP","Continuity"],
	["A","Current clamp"],["Hz","Frequency"],["%","Duty cycle"]]
const INPUT := 1e7
const OPEN_LOOP := 4e7
const LIVE := .03 # Volts on a circuit under resistance test

var mode:=VOLTS
var red:=""
var black:="BAT.-"
var clamp:=-1 # Wire row for the current clamp
var held:={}
var hold:=false
var lowest:=INF
var highest:=-INF


func reset() -> void:
	lowest=INF
	highest=-INF
	held={}


## {value, text, unit, note, beep, valid}
func read(bench) -> Dictionary:
	if hold and not held.is_empty(): return held
	var out:=_measure(bench)
	if out.valid and is_finite(out.value):
		lowest=minf(lowest,out.value)
		highest=maxf(highest,out.value)
	held=out
	return out


static func _blank(unit:String,note:="") -> Dictionary:
	return {"value":0.,"text":"– – –","unit":unit,"note":note,"beep":false,"valid":false}


func _measure(bench) -> Dictionary:
	var net=bench.net
	if mode==AMPS:
		if clamp<0: return _blank("A","Clamp one wire")
		var i:float=bench.wire_amps(clamp)
		return _show(absf(i),"A")
	if red.is_empty() or black.is_empty(): return _blank(MODES[mode][0],"Place both leads")
	if red==black: return _show(0.,["V","V","Ω","Ω","A","Hz","%"][mode])
	var x:PackedFloat64Array=net.transfer(red,black)
	var a:int=net.index[red]
	var b:int=net.index[black]
	var inside:=maxf(0.,x[a]-x[b])
	var open:float=net.volts[a]-net.volts[b]
	if mode==OHMS or mode==BEEP:
		if absf(open)>LIVE:
			var bad:=_blank("Ω","Live circuit. Turn the key off and unplug it")
			bad.text="LIVE"
			return bad
		var out:=_show(inside,"Ω")
		if mode==BEEP: out.beep=inside<30.
		return out
	if mode==VOLTS:
		# A meter on a floating wire or a megohm pull-up loads the circuit.
		return _show(open*INPUT/(INPUT+inside),"V")
	var wave:=_wave(bench,a,b)
	if mode==AC: return _show(wave.rms*INPUT/(INPUT+inside),"V")
	if wave.swing<.35: return _blank("Hz" if mode==HERTZ else "%","No switching signal here")
	if mode==HERTZ:
		if wave.hz<=0.: return _blank("Hz","Drive rate not printed in the manual")
		return _show(wave.hz,"Hz")
	return _show(wave.duty*100.,"%")


## Each chopped driver is replaced in turn by its fully on and fully off
## state. The largest swing decides rate and duty.
func _wave(bench,a:int,b:int) -> Dictionary:
	var out:={"rms":0.,"swing":0.,"duty":0.,"hz":0.,"low":0.,"high":0.}
	var power:=0.
	for row in bench.signals():
		var duty:float=row[2]
		if duty<=.002 or duty>=.998: continue
		var level:PackedFloat64Array=bench.two_levels(row,a,b)
		var swing:=absf(level[1]-level[0])
		power+=swing*swing*duty*(1.-duty)
		if swing>out.swing:
			out.swing=swing
			out.low=minf(level[0],level[1])
			out.high=maxf(level[0],level[1])
			# A meter counts the high part of the wave on the red lead.
			out.duty=duty if level[1]>level[0] else 1.-duty
			out.hz=row[3]
	out.rms=sqrt(power)
	return out


func levels(bench) -> Dictionary:
	if red.is_empty() or black.is_empty() or red==black: return {}
	var net=bench.net
	return _wave(bench,net.index[red],net.index[black])


static func _show(value:float,unit:String) -> Dictionary:
	var out:={"value":value,"text":"","unit":unit,"note":"","beep":false,"valid":true}
	if unit=="Ω":
		if value>OPEN_LOOP:
			out.text="OL"
			out.value=INF
			return out
		if value>=1e6:
			out.unit="MΩ"
			value/=1e6
		elif value>=1e3:
			out.unit="kΩ"
			value/=1e3
	elif unit=="V" and absf(value)<.3995:
		out.unit="mV"
		value*=1000.
	elif unit=="A" and absf(value)<.3995:
		out.unit="mA"
		value*=1000.
	var size:=absf(value)
	var places:=3 if size<4. else (2 if size<40. else (1 if size<400. else 0))
	if out.unit in ["mV","mA"]: places=1
	elif out.unit=="Ω": places=1 if size<400. else 0
	elif out.unit in ["Hz","%"]: places=1 if size<1000. else 0
	out.text=("%."+str(places)+"f")%value
	if out.text.begins_with("-") and out.text.to_float()==0.: out.text=out.text.trim_prefix("-")
	return out
