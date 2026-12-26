## Crank-synchronous teaching overlay. Distances follow the engine, while the
## colours, gas pulses and port fuel spray are schematic (no injector map or CFD).
extends Node3D

const S := preload("res://scripts/engine_specs.gd")
const MM := MeshKit.MM
const TOP := Valvetrain.SEAT_Y - 2.0
const TDC := S.TDC_PIN_Y + S.PISTON_COMPRESSION_HEIGHT

const CHARGE := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back;
uniform vec4 cycle; // stroke index, stroke fraction, spark, burn
uniform bool firing;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	float p = cycle.y;
	float y = local.y+0.5;
	float rim = pow(1.0-abs(dot(VIEW,NORMAL)),2.0);
	float wall = 1.0-step(0.5,abs(NORMAL.y));
	float edge = smoothstep(0.46,0.5,abs(local.y))*wall;
	float wave = 0.5+0.5*cos(19.0*y+12.0*p);
	vec3 tint;
	float alpha = 0.80;
	if (cycle.x < 0.5) {
		// Expansion. The hot region originates at the plug and spreads outward.
		float radius = length(vec3(local.x, (y-1.0)*0.45, local.z));
		float hot = (1.0-smoothstep(0.12+p*2.1,0.22+p*2.1,radius))*cycle.w;
		tint = firing ? mix(vec3(1.25,0.047,0.002),vec3(3.0,1.4,0.19),hot) : vec3(0.15,0.29,0.46);
	} else if (cycle.x < 1.5) {
		tint = vec3(0.34,0.39,0.49);
		wave = 0.5+0.5*cos(19.0*y-12.0*p);
	} else if (cycle.x < 2.5) {
		tint = vec3(0.012,0.33,1.4);
	} else {
		tint = vec3(1.1,0.67,0.022)*(0.68+0.7*p);
		wave = 0.5+0.5*cos(19.0*y-12.0*p);
		alpha += 0.2*p;
	}
	tint *= 0.54+0.32*wave+0.32*y;
	// A blue-white ignition kernel at the plug, then a hot expanding front.
	float plug = length(local.xz) + (1.0-y)*0.38;
	float kernel = (1.0-smoothstep(0.03,0.31,plug))*cycle.z;
	ALBEDO = tint*(1.0+rim+edge*0.65) + vec3(0.1,0.75,2.5)*cycle.z + vec3(4.0,5.0,6.0)*kernel;
	ALPHA = clamp(alpha+0.25*rim+0.18*edge+0.2*cycle.z,0.0,0.96);
}
"""
const FLOW := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back;
uniform vec3 tint;
uniform float progress;
uniform float strength;
uniform bool spray;
varying float z;
void vertex(){ z = VERTEX.z; }
void fragment(){
	float t = spray ? -z*115.0 : -z*26.0;
	float band = smoothstep(0.33,0.95,cos((t+progress)*6.2831853));
	float core = abs(dot(VIEW,NORMAL));
	ALBEDO = tint*(0.52+band*1.0+0.35*core);
	ALPHA = (spray ? band : (0.43+0.65*band)*core) * strength;
}
"""

var chambers: Array[MeshInstance3D] = []
var ports: Array[MeshInstance3D] = []
var spray: Array[MeshInstance3D] = []
var focus := 0


func _part(parent: Node3D, shape: Mesh, shader: Shader, priority: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = priority
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


# The intake and exhaust streams split at the paired valve seats. Each pair
# shares one draw. The nozzle origin matches InductionParts.injectors().
func _stream(intake: bool, fuel: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := InductionParts.HEAD_FACE_Z if intake else TurboParts.FLANGE_Z
	var h := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
	for k in (7 if fuel else 2):
		var seat := Valvetrain.seat(0,intake,k%2) - Vector3.RIGHT*RotatingParts.cyl_x(0)
		var path := PackedVector3Array()
		if fuel:
			var fan := Vector3(cos(k*2.4),sin(k*2.4),0) * (3.0+k)
			path.append(Vector3(0,InductionParts.Fuel.tip(0).y,InductionParts.Fuel.tip(0).z))
			MeshKit.append_bend(path,Vector3(0,h-6,face-16),Vector3(0,h-10,face+8)+fan,Vector3(0,h-11,face+35)+fan)
		else:
			if intake:
				path.append(Vector3(0,h-6,face-34))
			path.append(Vector3(0,h,face))
			MeshKit.append_bend(path,Vector3(seat.x*0.33,h,face*0.65),Vector3(seat.x,h-8,seat.z*1.55),seat)
			if not intake: path.reverse()
		MeshKit.tube(path, 1.32 if fuel else 8.2, 8 if fuel else 14,true,st)
	return MeshKit._finish(st)


func _ready() -> void:
	var gas := Shader.new()
	gas.code = CHARGE
	var path_shader := Shader.new()
	path_shader.code = FLOW
	var cylinder := CylinderMesh.new()
	cylinder.height = 1.0
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.radial_segments = 48
	cylinder.rings = 1
	var paths := [_stream(true,false),_stream(false,false),_stream(true,true)]
	var colours := [Vector3(0.001,0.31,1.7),Vector3(0.59,0.68,0.82),Vector3(2.2,0.83,0.06)]
	for c in 4:
		var bank := Node3D.new()
		bank.name = "Cylinder%d" % (c+1)
		bank.position.x = RotatingParts.cyl_x(c)*MM
		add_child(bank)
		var volume := _part(bank,cylinder,gas,5)
		volume.name = "Charge"
		chambers.append(volume)
		for i in 3:
			var stream := _part(bank,paths[i],path_shader,7 if i==2 else 6)
			stream.name = ["Intake","Exhaust","PortFuel"][i]
			stream.material_override.set_shader_parameter("tint",colours[i])
			stream.material_override.set_shader_parameter("spray",i==2)
			if i==2: spray.append(stream)
			else: ports.append(stream)


func show_cylinder(index: int) -> void:
	focus = index
	for c in 4:
		get_child(c).visible = index == 0 or index == c+1


func pose(s: EngineState) -> void:
	var firing := s.running and not s.fuel_cut
	for c in 4:
		if focus != 0 and focus != c+1: continue
		var a := Kinematics.local_angle(s.crank_deg,c)
		var chamber := chambers[c]
		var crown := TDC - Kinematics.piston_mm(a)
		chamber.position.y = (TOP+crown)*0.5*MM
		chamber.scale = Vector3(S.BORE-1.0,TOP-crown,S.BORE-1.0)*MM
		chamber.material_override.set_shader_parameter("cycle",Vector4(floorf(a/180),fmod(a,180)/180,
			s.spark[c] if firing else 0.0, s.combustion[c] if firing else 0.0))
		chamber.material_override.set_shader_parameter("firing",firing and (s.burn_mask&(1<<c))!=0)
		for i in 3:
			var node := spray[c] if i==2 else ports[2*c+i]
			var lift := s.exhaust_lift_mm[c] if i==1 else s.intake_lift_mm[c]
			var peak := S.EXHAUST_LIFT if i==1 else S.INTAKE_LIFT
			node.visible = lift > 0.05 and (i!=2 or (firing and s.fuel_mask&(1<<c) and a>=360 and a<540))
			if node.visible:
				node.material_override.set_shader_parameter("strength",sqrt(lift/peak))
				node.material_override.set_shader_parameter("progress",a/(18.0 if i==2 else 60.0))
