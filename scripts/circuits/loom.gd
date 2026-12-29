## 2004 PL/SRT-4 engine wiring, 2.4L turbo with manual transaxle, left-hand
## drive. Circuits, gauges, colors and cavities are from group 8W: power
## 8W-10 and 8W-11, grounds 8W-15, charging 8W-20, starting 8W-21, engine
## 8W-30-18..28, A/C and fans 8W-42-3/9/10, splices 8W-70, cavity tables
## 8W-80 and locations 8W-91. Every length is an estimate, since the manual
## prints none. Load resistances without a printed limit are estimates too.
extends RefCounted

## Copper at 20 °C, ohms per metre by gauge.
const OHM_M := {6:.001296,8:.002061,10:.003277,12:.005211,14:.008286,
	16:.01317,18:.02095,20:.03331,22:.05296}
const CONTACT := .004 # Mated terminal pair, estimated.
const COLORS := {"BK":Color("#24262a"),"BR":Color("#7a4a28"),"DB":Color("#27459c"),
	"DG":Color("#1f6b3a"),"GY":Color("#8b9095"),"LB":Color("#5aa7df"),
	"LG":Color("#7cc85a"),"OR":Color("#e5812c"),"PK":Color("#e58fb0"),
	"RD":Color("#c93632"),"TN":Color("#c9a877"),"VT":Color("#7d4fa3"),
	"WT":Color("#e9e9e4"),"YL":Color("#e6cb3b")}
const COLOR_NAMES := {"BK":"black","BR":"brown","DB":"dark blue","DG":"dark green",
	"GY":"gray","LB":"light blue","LG":"light green","OR":"orange","PK":"pink",
	"RD":"red","TN":"tan","VT":"violet","WT":"white","YL":"yellow"}

## id: [name, shell, face rows as printed, Inspect view, 8W-80 page, 8W-91 location]
## The rows follow the factory connector view from left to right.
const PLUGS := {
	"PCM1":["PCM C1","black",[[10,9,8,7,6,5,4,3,2,1],[19,18,17,16,15,14,13,12,11],[28,27,26,25,24,23,22,21,20],[38,37,36,35,34,33,32,31,30,29]],"PCMFace","8W-80-50","Left fender side shield"],
	"PCM2":["PCM C2","gray",[[10,9,8,7,6,5,4,3,2,1],[19,18,17,16,15,14,13,12,11],[28,27,26,25,24,23,22,21,20],[38,37,36,35,34,33,32,31,30,29]],"PCMFace","8W-80-52","Left fender side shield"],
	"PCM3":["PCM C3","white",[[10,9,8,7,6,5,4,3,2,1],[19,18,17,16,15,14,13,12,11],[28,27,26,25,24,23,22,21,20],[38,37,36,35,34,33,32,31,30,29]],"PCMFace","8W-80-53","Left fender side shield"],
	"INJ1":["Injector 1","black",[[1],[2]],"FuelRail","8W-80-32","Top of engine"],
	"INJ2":["Injector 2","black",[[1],[2]],"FuelRail","8W-80-33","Top of engine"],
	"INJ3":["Injector 3","black",[[1],[2]],"FuelRail","8W-80-33","Top of engine"],
	"INJ4":["Injector 4","black",[[1],[2]],"FuelRail","8W-80-33","Top of engine"],
	"COIL":["Ignition coil","black",[[3,2,1]],"CoilPack","8W-80-35","Top of valve cover"],
	"MAP":["MAP sensor","natural",[[3,2,1]],"MAPSensor","8W-80-44","Front of engine"],
	"TIP":["TIP sensor","natural",[[3,2,1]],"TIPSensor","8W-80-65","Left front engine compartment"],
	"TPS":["Throttle position sensor","natural",[[1,2,3]],"ThrottlePlugs","8W-80-66","On the throttle body"],
	"IAC":["Idle air control","black",[[2,1]],"ThrottlePlugs","8W-80-34","On the throttle body"],
	"ECT":["Coolant sensor","black",[[2,1]],"Thermostat","8W-80-32","Left of engine"],
	"IAT":["Inlet air sensor","black",[[2,1]],"ChargeInsert","8W-80-35","Left front engine compartment"],
	"CKP":["Crank sensor","black",[[3,2,1]],"CrankSensor","8W-80-28","Right rear of engine"],
	"CMP":["Cam sensor","black",[[3,2,1]],"CamSensor","8W-80-25","Left of engine"],
	"VSS":["Vehicle speed sensor","black",[[3,2,1]],"TSpeed","8W-80-67","On the transaxle"],
	"KS":["Knock sensor","black",[[2,1]],"KnockSensor","8W-80-37","Right front of engine"],
	"O2F":["O₂ sensor 1/1","gray",[[1,2],[3,4]],"UpstreamO2","8W-80-46","Left rear of engine"],
	"O2R":["O₂ sensor 1/2","black",[[1,2],[3,4]],"DownstreamO2","8W-80-46","Left rear of engine"],
	"OPS":["Oil pressure switch","light green",[[2,1]],"OilPressureSwitch","8W-80-32","Left rear of engine"],
	"PSP":["Power steering switch","gray",[[2,1]],"","8W-80-49","Left rear engine compartment"],
	"PURGE":["EVAP purge solenoid","black",[[2,1]],"PurgeValve","8W-80-32","Left side of engine compartment"],
	"SURGE":["Surge solenoid","black",[[2,1]],"Solenoids","8W-80-65","Left front of engine"],
	"WG":["Wastegate solenoid","black",[[2,1]],"Solenoids","8W-80-67","Left front of engine"],
	"TIPS":["TIP solenoid","black",[[2,1]],"Solenoids","8W-80-65","Left front of engine"],
	"GEN":["Generator field","light gray",[[1,2]],"Alternator","8W-80-34","Right rear of engine"],
	"FAN":["Radiator fans","black",[[4,3,2,1]],"RadFans","8W-80-55","Front of engine compartment"],
	"PUMP":["Fuel pump module","light gray",[[4,3,2,1]],"FuelLine","8W-80-33","At the fuel tank"],
	"NVLD":["Leak detection","black",[[3,2,1]],"","8W-80-45","Near the left rear fender"],
	"AAT":["Ambient sensor","black",[[1,2]],"Airbox","8W-80-6","Left front, in the air box duct"],
	"BTS":["Battery temperature","black",[[1,2]],"","8W-80-7","Left front engine compartment"],
	"ACC":["A/C clutch","black",[[2,1]],"ACCompressor","8W-80-4","Right front engine compartment"],
	"ACH":["A/C high pressure switch","black",[[2,1]],"","8W-80-4","Front center of engine compartment"],
	"ACL":["A/C low pressure switch","dark green",[[1,2]],"","8W-80-4","Right rear engine compartment"],
	"BRK":["Brake lamp switch","black",[[6,5,4,3,2,1]],"","8W-80-8","Top of the brake pedal"],
	"CLU":["Clutch switch","black",[[3,2,1]],"","8W-80-26","Top of the clutch pedal"],
	"DLC":["Data link connector","white",[[16,15,14,13,12,11,10,9],[8,7,6,5,4,3,2,1]],"","8W-80-28","Left kick panel"],
	"IGN":["Ignition switch C1","black",[[5,4,3,2,1],[10,9,8,7,6]],"","8W-80-35","Right side of steering column"],
}

## In-line connectors. Engine half "e", body half without a suffix.
const JOINTS := {
	"C101":["In-line C101","black",[[1,2,3,4,5,6,7],[8,9,10,11,12,13,14]],"8W-80-9","Left rear engine compartment"],
	"C103":["In-line C103","black",[[23,24]],"8W-80-11","Left side of instrument panel"],
	"C104":["In-line C104","gray",[[3,7,11,13,22]],"8W-80-13","Left side of instrument panel"],
	"C105":["In-line C105","black",[[2,3,4]],"8W-80-17","Left kick panel"],
}

const SPLICES := {
	"S106":"Inside the power distribution center","S107":"Near the EVAP purge solenoid branch",
	"S109":"Near the power distribution center","S110":"Near the left front side marker lamp",
	"S112":"Near the power distribution center","S113":"Near the TIP sensor branch",
	"S115":"In the power distribution center","S116":"In the power distribution center",
	"S117":"Near the A/C clutch branch","S120":"In the power distribution center",
	"S121":"In the PCM C2 branch","S122":"Near the noise suppressor branch",
	"S123":"In the generator branch","S125":"Near the starter motor branch",
	"S130":"Near the ignition coil branch","S135":"In the upstream O₂ sensor branch",
	"S136":"Near in-line C101","S151":"Near the oil pressure switch branch",
	"S243":"Behind the instrument panel","S310":"Near the right tail lamp branch",
}
const GROUNDS := {
	"G102":["BODY","Left front engine compartment"],"G103":["BODY","Right front engine compartment"],
	"G104":["ENGINE","Near the starter motor"],"G105":["BODY","Near the negative battery terminal"],
	"G301":["BODY","Inner left rear quarter panel"],"G302":["BODY","Inner right rear quarter panel"],
}

## PDC and fuse block. id: [name, amps, label]
const FUSES := {
	"F4":["PDC fuse 4",40,"Ignition run"],"F6":["PDC fuse 6",30,"Radiator fan"],
	"F9":["PDC fuse 9",30,"Starter"],"F14":["PDC fuse 14",20,"Power outlet"],
	"F21":["PDC fuse 21",20,"Fuel pump / ASD"],"F22":["PDC fuse 22",10,"A/C clutch"],
	"F23":["PDC fuse 23",15,"Stop lamps"],"FB10":["Fuse block 10",15,"Run-start F12"],
}
## id: [name, coil feed, coil return, common, open contact, closed contact]
const RELAYS := {
	"ASD":["ASD relay",34,38,35,36,37],"FPR":["Fuel pump relay",59,63,60,61,62],
	"STR":["Starter relay",24,28,25,26,27],"ACR":["A/C clutch relay",33,29,30,31,32],
	"FLR":["Low fan relay",64,65,66,68,67],"FHR":["High fan relay",70,69,71,73,72],
	"FCR":["Fan control relay",75,74,76,78,77],
}
const RELAY_OHMS := 75. # PL 8E relay test, 75 ±5 ohms, terminals 85 and 86.

## [circuit, gauge, color, from, to, metres]
const WIRES := [
	["A0",8,"RD","BAT.+c","PDC.B",.5],["A0",6,"RD","BAT.+c","STA.B",.75],
	["A11",6,"BK","GEN.B","S125",1.],["A11",10,"DG","S125","STA.B",.25],
	["Z0",6,"BK","BAT.-c","G104",.55],["Z1",8,"BK","BAT.-c","G105",.4],
	["A14",16,"RD/WT","F21.b","S106",.15],["A14",18,"RD/WT","S106","PCM1.29",1.2],
	["A14",18,"RD/WT","S106","PDC.34",.15],["A14",18,"RD/WT","S106","PDC.35",.15],
	["A14",18,"RD/WT","S106","PDC.60",.15],["A14",18,"RD/WT","S106","DLC.16",2.6],
	["K51",18,"DB/YL","PDC.38","PCM3.3",1.2],["A142",18,"DG/OR","PDC.36","S136",.9],
	["A142",18,"DG/OR","S136","PCM3.19",1.1],["A142",18,"DG/OR","S136","PCM3.28",1.1],
	["A142",16,"DG/OR","S136","SURGE.2",1.2],["A142",18,"DG/OR","S136","C101.1",.1],
	["A142",18,"DG/OR","C101.1e","S121",1.2],["A142",18,"DG/OR","S121","INJ1.2",1.7],
	["A142",18,"DG/OR","S121","INJ2.2",1.6],["A142",18,"DG/OR","S121","INJ3.2",1.5],
	["A142",18,"DG/OR","S121","INJ4.2",1.4],["A142",18,"DG/OR","S121","COIL.2",1.5],
	["K11",18,"WT/DB","INJ1.1","PCM2.14",2.1],["K12",18,"TN","INJ2.1","PCM2.13",2.],
	["K13",18,"YL/WT","INJ3.1","PCM2.12",1.9],["K14",18,"LB/BR","INJ4.1","PCM2.11",1.8],
	["K17",16,"DB/TN","COIL.1","PCM2.9",1.8],["K19",16,"BK/GY","COIL.3","PCM2.10",1.8],
	["Z11",18,"BK/WT","PCM1.9","G102",1.3],["Z12",18,"BK/TN","PCM1.18","S107",1.2],
	["Z12",12,"BK/TN","S107","G102",.6],["Z12",20,"BK/TN","DLC.4","S107",2.7],
	["Z12",20,"BK/TN","DLC.5","S107",2.7],["Z12",20,"BK/TN","PSP.2","S107",1.2],
	["Z1",18,"BK","O2F.1","S151",.7],["Z1",18,"BK","GEN.1","S151",1.4],
	["Z1",20,"BK","ACC.2","S151",1.6],["Z1",18,"BK","S151","C101.14e",.9],
	["Z1",18,"BK","C101.14","S112",.7],["Z1",12,"BK","S112","S110",.9],
	["Z1",12,"BK","S110","G102",.6],["Z1",12,"BK","FAN.1","S110",1.1],
	["Z1",20,"BK","O2R.1","S112",2.1],["Z1",20,"BK","CLU.2","S112",2.2],
	["Z1",18,"BK","BRK.5","S112",2.2],["Z1",12,"BK","PDC.78","G102",.6],
	["Z1",20,"BK","WG.2","S117",1.9],["Z1",12,"BK","S117","G103",.5],
	["Z1",18,"BK","PUMP.1","S310",1.5],["Z1",20,"BK","NVLD.1","S310",1.2],
	["Z1",18,"BK","S310","G302",.4],["Z2",20,"BK/LG","PUMP.2","G301",1.1],
	["K41",20,"BK/DG","O2F.4","PCM2.31",2.2],["K99",18,"BR/OR","O2F.2","PCM2.18",2.2],
	["K904",20,"DB/DG","O2F.3","S135",.2],["K904",18,"DB/DG","S135","PCM2.32",2.1],
	["K141",20,"TN/WT","O2R.4","C101.7",2.],["K141",20,"TN/WT","C101.7e","PCM2.33",1.4],
	["K199",18,"BR/VT","O2R.2","C101.8",2.],["K199",18,"BR/VT","C101.8e","PCM2.17",1.4],
	["K904",20,"DB/DG","O2R.3","C101.6",2.],["K904",18,"DB/DG","C101.6e","S135",1.],
	["K7",18,"OR","PCM2.29","S123",2.2],["K7",20,"OR","S123","TPS.3",.9],
	["K7",20,"OR","S123","MAP.3",1.],["K7",20,"OR","S123","CKP.1",.5],["K7",20,"OR","S123","VSS.1",1.6],
	["K4",18,"BK/LB","S130","PCM2.27",1.4],["K4",20,"BK/LB","TPS.1","S130",.8],
	["K4",20,"BK/LB","MAP.2","S130",1.],["K4",20,"BK/LB","IAT.2","S130",.9],
	["K4",20,"BK/LB","CKP.2","S130",1.2],["K4",20,"BK/LB","ECT.1","S130",.5],
	["K4",20,"BK/LB","VSS.2","S130",1.1],
	["K22",20,"OR/DB","TPS.2","PCM2.21",1.9],["K1",20,"DG/RD","MAP.1","PCM2.23",2.],
	["K21",20,"BK/RD","IAT.1","PCM2.30",1.8],["K2",20,"TN/BK","ECT.2","PCM2.20",1.3],
	["K24",20,"GY/BK","CKP.3","PCM2.35",2.3],["K42",20,"DB/LG","KS.1","PCM2.25",2.2],
	["K45",20,"BK/VT","KS.2","PCM2.24",2.2],["G7",20,"WT/OR","VSS.3","C101.12e",.9],
	["G7",20,"WT/OR","C101.12","PCM1.13",1.],
	["K6",18,"VT/WT","PCM1.27","S122",1.1],["K6",18,"VT/WT","S122","TIP.3",.7],
	["K6",18,"VT/WT","S122","C101.4",.8],["K6",20,"VT/WT","C101.4e","CMP.1",1.],
	["K167",18,"BR/YL","S113","PCM3.17",1.],["K167",20,"BR/YL","CMP.2","C101.5e",1.],
	["K167",20,"BR/YL","C101.5","S113",.7],["K167",20,"BR/YL","TIP.2","S113",.6],
	["K167",20,"BR/YL","AAT.2","S113",1.3],["K167",20,"BR/YL","BTS.2","S113",.5],
	["K44",20,"TN/YL","CMP.3","PCM2.34",1.3],["K153",18,"LB","TIP.1","PCM1.23",.9],
	["K145",20,"BR/OR","AAT.1","PCM1.22",1.5],["K118",20,"PK/YL","BTS.1","PCM3.32",.7],
	["K610",18,"VT/GY","IAC.1","PCM2.38",1.9],["K961",18,"BR/VT","IAC.2","PCM2.28",1.9],
	["K108",20,"WT/TN","PURGE.1","PCM3.29",.9],["K52",20,"PK/BK","PURGE.2","PCM3.20",.9],
	["K150",18,"DB/YL","SURGE.1","PCM1.17",1.],["K137",18,"DB/GY","WG.1","PCM1.28",1.],
	["K55",18,"LB","TIPS.1","PCM1.15",1.],["F12",20,"DB/RD","TIPS.2","S109",.9],
	["K107",20,"OR","NVLD.2","C105.4e",3.],["K107",18,"OR","C105.4","PCM3.35",1.6],
	["K106",20,"WT/DG","NVLD.3","C105.3e",3.],["K106",18,"WT/DG","C105.3","PCM3.8",1.6],
	["A21",14,"DB","IGN.2","FB10.a",.8],["F12",18,"DB/PK","FB10.b","S243",.5],
	["F12",18,"DB/PK","S243","C104.11e",.5],["F12",18,"DB/RD","C104.11","S109",1.1],
	["F12",18,"DB/RD","S109","PCM1.11",1.2],["F12",18,"DB/RD","S109","PDC.70",.3],
	["F12",18,"DB/RD","S109","PDC.75",.3],["F12",18,"DB/RD","S109","PDC.64",.3],
	["F12",18,"DB/RD","S109","PDC.33",.3],["F12",18,"DB/RD","S109","PDC.59",.3],
	["C27",18,"DB/PK","PDC.69","PCM3.4",1.3],["C27",18,"DB/PK","PDC.74","PDC.69",.1],
	["C24",18,"DB/RD","PDC.65","PCM3.6",1.3],["C28",18,"DB/OR","PDC.29","PCM3.11",1.3],
	["K31",18,"BR","PDC.63","PCM3.37",1.3],["A141",18,"DG/WT","PDC.61","C105.2",2.3],
	["A141",18,"DG/WT","C105.2e","PUMP.4",4.2],["G4",20,"DB","PUMP.3","GAUGE",5.2],
	["A1",14,"RD","F9.b","S120",.1],["A1",14,"RD","S120","PDC.25",.1],
	["A1",14,"RD","S120","C103.24",1.3],["A1",14,"RD","C103.24e","IGN.1",.7],
	["A41",14,"YL","IGN.6","C103.23e",.7],["A41",14,"YL","C103.23","PDC.24",1.4],
	["A41",16,"YL","C103.23","PCM1.30",1.5],["K90",20,"TN","PDC.28","PCM3.38",1.3],
	["T40",14,"BR","PDC.26","C101.13",.9],["T40",14,"BR","C101.13e","STA.S",.9],
	["A2",12,"PK/BK","F4.b","C104.22",1.4],["A2",12,"PK/BK","C104.22e","IGN.9",.8],
	["F1",16,"DB","F14.b","C104.7",1.4],["F1",16,"DB/BK","C104.7e","IGN.4",.8],
	["A31",14,"BK/WT","IGN.7","RUNACC",.8],["A22",12,"BK/OR","IGN.8","RUNFEED",.8],["F30",16,"RD/BK","IGN.3","OUTLET",.9],
	["K20",18,"DG","GEN.2","PCM2.19",2.5],["G6",20,"GY","OPS.1","C101.11e",.9],
	["G6",20,"GY","C101.11","PCM1.20",1.],["K10",20,"DB/OR","PSP.1","PCM3.30",1.5],
	["C20",20,"BR","ACH.1","C101.9e",1.4],["C20",20,"BR","C101.9","PCM3.24",1.1],
	["C22",20,"DB/WT","ACH.2","C101.10e",1.4],["C22",20,"DB/WT","C101.10","ACL.1",1.2],
	["C21",20,"DB/OR","ACL.2","C104.3",1.7],["C21",22,"DB/OR","C104.3e","HVAC",.8],
	["A17",20,"RD/BK","F22.b","PDC.30",.1],["C3",20,"DB/BK","PDC.31","C101.3",.9],
	["C3",20,"DB/BK","C101.3e","ACC.1",1.7],
	["A16",12,"GY","F6.b","S116",.1],["A16",12,"GY","S116","PDC.66",.1],["A16",12,"GY","S116","PDC.71",.1],
	["C25",12,"YL","PDC.68","FAN.4",1.3],["C116",12,"LG/WT","PDC.76","FAN.3",1.3],
	["C23",12,"DG","PDC.77","S115",.1],["C23",12,"DG","PDC.73","S115",.1],["C23",12,"DG","S115","FAN.2",1.3],
	["F32",18,"PK/DB","F23.b","BRK.1",1.8],["L50",18,"WT/TN","BRK.2","C104.13",.4],
	["L50",18,"WT/TN","C104.13e","LAMPS",4.6],["K29",20,"WT/PK","BRK.6","PCM3.23",2.2],
	["K119",20,"LG/BK","CLU.1","PCM3.26",2.2],["T141",20,"YL/RD","CLU.3","PCM3.21",2.2],
	["D25",20,"VT/YL","DLC.2","PCM1.38",2.6],["D20",20,"LG","DLC.12","PCM1.25",2.6],
	["D21",20,"PK","DLC.7","PCM1.36",2.6],
]

## Two-terminal loads on the component side: [a, b, ohms, printed limits or ""]
const LOADS := {
	"INJ1":[["INJ1.1","INJ1.2",12.,""]],"INJ2":[["INJ2.1","INJ2.2",12.,""]],
	"INJ3":[["INJ3.1","INJ3.2",12.,""]],"INJ4":[["INJ4.1","INJ4.2",12.,""]],
	"COIL":[["COIL.2","COIL.3",.55,"0.45–0.65 Ω, 8I-2"],["COIL.2","COIL.1",.55,"0.45–0.65 Ω, 8I-2"]],
	"IAC":[["IAC.1","IAC.2",9.7,"8.7–10.7 Ω, P0508"]],
	"PURGE":[["PURGE.2","PURGE.1",25.,""]],"SURGE":[["SURGE.2","SURGE.1",27.,""]],
	"WG":[["WG.1","WG.2",27.,""]],"TIPS":[["TIPS.2","TIPS.1",27.,""]],
	"NVLD":[["NVLD.3","NVLD.1",8.,"7.5–8.5 Ω, P0499"]],
	"O2F":[["O2F.2","O2F.1",3.5,"3.0–4.0 Ω, P0032"]],"O2R":[["O2R.2","O2R.1",4.5,"4.0–5.0 Ω, P0038"]],
	"GEN":[["GEN.2","GEN.1",2.9,""]],"ACC":[["ACC.1","ACC.2",3.7,""]],
}

## Plain names of the PCM cavities, 8W-80-50..53.
const PCM_NAMES := {
	"PCM1.9":"Ground","PCM1.11":"Run-start feed","PCM1.13":"Vehicle speed signal","PCM1.15":"TIP solenoid control",
	"PCM1.17":"Surge solenoid control","PCM1.18":"Ground","PCM1.20":"Oil pressure signal","PCM1.22":"Ambient temperature signal",
	"PCM1.23":"TIP signal","PCM1.25":"SCI receive","PCM1.27":"5 V supply","PCM1.28":"Wastegate solenoid control",
	"PCM1.29":"Fused battery feed","PCM1.30":"Start feed","PCM1.36":"SCI transmit","PCM1.38":"PCI bus",
	"PCM2.9":"Coil 2 control","PCM2.10":"Coil 1 control","PCM2.11":"Injector 4 control","PCM2.12":"Injector 3 control",
	"PCM2.13":"Injector 2 control","PCM2.14":"Injector 1 control","PCM2.17":"O₂ 1/2 heater","PCM2.18":"O₂ 1/1 heater",
	"PCM2.19":"Generator field","PCM2.20":"Coolant signal","PCM2.21":"Throttle signal","PCM2.23":"MAP signal",
	"PCM2.24":"Knock return","PCM2.25":"Knock signal","PCM2.27":"Sensor ground","PCM2.28":"Idle air return",
	"PCM2.29":"5 V supply","PCM2.30":"Inlet air signal","PCM2.31":"O₂ 1/1 signal","PCM2.32":"O₂ return",
	"PCM2.33":"O₂ 1/2 signal","PCM2.34":"Cam signal","PCM2.35":"Crank signal","PCM2.38":"Idle air control",
	"PCM3.3":"ASD relay control","PCM3.4":"High fan relay control","PCM3.6":"Low fan relay control","PCM3.8":"Leak detection solenoid",
	"PCM3.11":"A/C clutch relay control","PCM3.17":"Sensor ground","PCM3.19":"ASD output","PCM3.20":"Purge solenoid control",
	"PCM3.21":"Clutch interlock","PCM3.23":"Brake switch","PCM3.24":"A/C switch","PCM3.26":"Clutch up switch",
	"PCM3.28":"ASD output","PCM3.29":"Purge solenoid return","PCM3.30":"Power steering switch","PCM3.32":"Battery temperature signal",
	"PCM3.35":"Leak detection switch","PCM3.37":"Fuel pump relay control","PCM3.38":"Starter relay control",
}


static func plug_of(terminal:String) -> String:
	return terminal.get_slice(".",0)


static func ohms(row:Array) -> float:
	return OHM_M[row[1]]*float(row[5])


static func color_of(code:String) -> Array:
	var parts:=code.split("/")
	return [COLORS[parts[0]],COLORS[parts[1]] if parts.size()>1 else COLORS[parts[0]]]


static func color_text(code:String) -> String:
	var parts:=code.split("/")
	if parts.size()==1: return COLOR_NAMES[parts[0]]
	return "%s with %s tracer" % [COLOR_NAMES[parts[0]],COLOR_NAMES[parts[1]]]


const NAMES := {"BAT.+":"Battery positive post","BAT.+c":"Battery positive clamp","BAT.-":"Battery negative post",
	"BAT.-c":"Battery negative clamp","GEN.B":"Generator output stud","STA.B":"Starter battery stud",
	"STA.S":"Starter solenoid terminal","BODY":"Body metal","ENGINE":"Engine block","HVAC":"Heater control",
	"LAMPS":"Stop lamps","GAUGE":"Fuel gauge","RUNACC":"Run-accessory feed",
	"RUNFEED":"Run feed","OUTLET":"Power outlet"}


static func label(node:String) -> String:
	if PCM_NAMES.has(node): return "%s cavity %s, %s" % [PLUGS[plug_of(node)][0],node.get_slice(".",1),PCM_NAMES[node]]
	if NAMES.has(node): return NAMES[node]
	var id:=plug_of(node)
	var pin:=node.get_slice(".",1).trim_suffix("e").trim_suffix("c")
	if PLUGS.has(id): return "%s cavity %s" % [PLUGS[id][0],pin]
	if JOINTS.has(id): return "%s cavity %s" % [JOINTS[id][0],pin]
	if FUSES.has(id): return "%s, %s side" % [FUSES[id][0],"feed" if pin=="a" else "load"]
	if id=="PDC":
		if pin=="B": return "PDC battery stud"
		for r in RELAYS:
			var at:int=RELAYS[r].slice(1).find(int(pin))
			if at>=0: return "PDC cavity %s, %s %s" % [pin,RELAYS[r][0],["coil feed","coil control","common","output","rest contact"][at]]
	if SPLICES.has(node): return "Splice %s" % node
	if GROUNDS.has(node): return "Ground %s" % node
	return node


static func wires_at(node:String) -> Array:
	var out:=[]
	for i in WIRES.size():
		if WIRES[i][3]==node or WIRES[i][4]==node: out.append(i)
	return out
