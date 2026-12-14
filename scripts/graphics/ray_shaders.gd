## Hardware primary visibility, direct-light occlusion and cosine-weighted
## ambient occlusion. The opaque engine is measured in metres. A separate
## mask works with both Mobile's RGB10 target and Forward+'s HDR target.
const HEADER := """#version 460
#extension GL_EXT_ray_tracing : require
struct Payload { vec4 data; mat3 objectFromWorld; };
"""

const RAYGEN := """
#extension GL_EXT_buffer_reference : require
layout(buffer_reference,std430,buffer_reference_align=4) readonly buffer Vertices { float data[]; };
layout(set=0,binding=0) uniform accelerationStructureEXT scene;
layout(set=0,binding=1,rgba16f) writeonly uniform image2D result;
layout(set=0,binding=2,std430) readonly buffer Params {
	vec4 eye;
	vec4 right;
	vec4 up;
	vec4 back;
	vec4 key;
	Vertices geometry[];
} camera;
layout(location=0) rayPayloadEXT Payload hit;
vec3 vertex(Vertices v, int i) { return vec3(v.data[i],v.data[i+1],v.data[i+2]); }

float visibility(vec3 p, vec3 d, float extent) {
	hit.data.w = 1.;
	traceRayEXT(scene, gl_RayFlagsOpaqueEXT | gl_RayFlagsTerminateOnFirstHitEXT |
		gl_RayFlagsSkipClosestHitShaderEXT, 255,0,0,0, p,0.00015,d,extent,0);
	return 1. - hit.data.w;
}

void main(){
	ivec2 pixel = ivec2(gl_LaunchIDEXT.xy);
	vec2 uv = (vec2(pixel)+.5) / vec2(gl_LaunchSizeEXT.xy) * 2. - 1.;
	vec3 dir = camera.right.xyz * ((uv.x + camera.back.w) * camera.right.w)
		+ camera.up.xyz * ((uv.y + camera.key.w) * camera.up.w) - camera.back.xyz;
	float nearPlane = camera.eye.w * length(dir);
	dir = normalize(dir);
	traceRayEXT(scene,gl_RayFlagsOpaqueEXT,255,0,0,0,camera.eye.xyz,nearPlane,dir,50.,0);
	float dist = hit.data.w;
	if(dist <= 0.) {
		imageStore(result,pixel,vec4(1.,0.,0.,1.));
		return;
	}
	Vertices v = camera.geometry[int(hit.data.x)];
	int index = int(hit.data.y) * 9;
	vec3 a = vertex(v,index);
	vec3 n = cross(vertex(v,index+3)-a,vertex(v,index+6)-a);
	n = normalize(n * hit.objectFromWorld);
	if (dot(n,dir)>0.) n = -n;
	vec3 p = camera.eye.xyz + dir * dist + n * .00035;
	float cosine = max(0.,dot(n,camera.key.xyz));
	float shadow = 0.;
	if(cosine > 0.) shadow = (1. - visibility(p,camera.key.xyz,1.5))*sqrt(cosine);
	vec3 tangent = normalize(cross(n,abs(n.z) > .9 ? vec3(1,0,0) : vec3(0,0,1)));
	vec3 bitangent = cross(n,tangent);
	float phi = 6.283185 * fract(52.982 * fract(dot(vec2(pixel),vec2(.06711056,.00583715))));
	float ao = 0.;
	for(int j=0;j<3;j++){
		float r = (float(j)+.5)/3.;
		vec3 sampleDir = (tangent*cos(phi)+bitangent*sin(phi))*sqrt(r) + n*sqrt(1.-r);
		ao += 1. - visibility(p,sampleDir,.043);
		phi += 2.39996;
	}
	imageStore(result,pixel,vec4(1. - .21*shadow - .29*ao/3.,dist,0.,1.));
}
"""

const CLOSEST := """
layout(location=0) rayPayloadInEXT Payload hit;
void main() {
	hit.data = vec4(float(gl_InstanceCustomIndexEXT),float(gl_PrimitiveID),0.,gl_HitTEXT);
	hit.objectFromWorld = mat3(gl_WorldToObjectEXT);
}
"""

const MISS := """
layout(location=0) rayPayloadInEXT Payload hit;
void main(){ hit.data=vec4(0.); }
"""

const VERTEX := """#version 450
layout(location=0) out vec2 uv;
void main(){
	uv = vec2((gl_VertexIndex<<1)&2,gl_VertexIndex&2);
	gl_Position = vec4(uv*2.-1.,0.,1.);
}
"""

const FRAGMENT := """#version 450
layout(set=0,binding=0) uniform sampler2D mask;
layout(location=0) in vec2 uv;
layout(location=0) out vec4 color;
void main(){
	vec2 texel = 1./vec2(textureSize(mask,0));
	vec2 center = texture(mask,uv).rg;
	float value = center.r*2.;
	float sum = 2.;
	if(center.g>0.) {
		for(int i=-1;i<=1;i++) for(int j=-1;j<=1;j++){
			vec2 s = texture(mask,uv+vec2(i,j)*texel).rg;
			float weight = (1.-smoothstep(.002,.012,abs(center.g-s.g)));
			sum += weight;
			value += weight*s.r;
		}
	}
	color = vec4(vec3(value/sum),1.);
}
"""
