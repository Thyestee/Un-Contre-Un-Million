shader_type spatial;
// First-person hands and weapon: pulled towards the camera so they never clip into the horde, with
// a field of view of their own and a key light that always comes from the top left.
// COLOR.a: 0 glows, 0.15 flame, 0.4 ice, 0.7 metal, 0.87 leather, 0.93 wood, 1 matte.
render_mode cull_disabled, shadows_disabled;
#define KEY_DIR normalize(vec3(-0.5, 0.72, 0.5))
#include "cel.gdshaderinc"
global uniform vec3 air; // colour of the horizon, reflected by metal
uniform vec4 glow : source_color = vec4(1.0);
uniform float glow_amount = 0.0;
uniform float charge = 0.0; // magic about to burst
uniform bool skinned = false;
uniform float zoom = 1.75; // 1 / tan(half the vertical field of view)
uniform int grain_axis = 1; // the axis fibres and brush strokes follow
uniform int flex = 0; // 1: limbs of a bow, 2: lath of a crossbow
uniform float bend = 0.0;
varying float v_ao;
varying float v_up;
varying vec3 v_on;

void vertex() {
	v_wp = VERTEX;
	v_on = NORMAL;
	v_vd = 1.0;
	v_ao = skinned ? CUSTOM0.w : 1.0;
	if (flex == 1) { // same curve as ViewModel.BOW_TIP
		float t = clamp((abs(VERTEX.y) - 0.1) / 0.46, 0.0, 1.2);
		VERTEX += vec3(0.0, -sign(VERTEX.y) * 0.05, 0.1) * bend * t * t;
	} else if (flex == 2) {
		float t = clamp((abs(VERTEX.x) - 0.02) / 0.295, 0.0, 1.1);
		VERTEX += vec3(-sign(VERTEX.x) * 0.035, 0.0, 0.07) * bend * t * t;
	}
	if (COLOR.a > 0.08 && COLOR.a < 0.25) {
		float k = clamp(VERTEX.y / 0.2, 0.0, 1.0);
		VERTEX.x += (sin(TIME * 11.0 - VERTEX.y * 34.0) * 0.014 + sin(TIME * 17.0 - VERTEX.y * 21.0) * 0.008) * k;
		VERTEX.z += cos(TIME * 9.0 - VERTEX.y * 28.0) * 0.014 * k;
	}
	mat4 p = PROJECTION_MATRIX;
	p[0][0] = zoom * abs(p[0][0] / p[1][1]);
	p[1][1] = zoom * sign(p[1][1]);
	POSITION = p * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = mix(POSITION.z, POSITION.w, 0.9);
	v_up = (MODELVIEW_NORMAL_MATRIX * NORMAL).y;
}

// Coordinates with the fibres along y.
vec3 along(vec3 p) {
	return grain_axis == 1 ? p : grain_axis == 2 ? p.xzy : p.yxz;
}

// Rings of the trunk cut lengthwise: contour lines of a noise stretched along the fibres.
float rings(vec3 p) {
	float n = cel_noise(p * vec3(75.0, 5.0, 75.0) + 7.0) + 0.25 * cel_noise(p * vec3(160.0, 16.0, 160.0));
	return abs(fract(n * 5.0) - 0.5) * 2.0;
}

float relief(vec3 p, float matter) {
	if (matter < 0.8) return cel_noise(p * vec3(420.0, 22.0, 420.0)) * 0.3 + cel_noise(p * 95.0) * 0.5; // brushed, a little dented
	if (matter < 0.9) { // creased hide
		float a = abs(cel_noise(p * 260.0) - 0.5), b = abs(cel_noise(p * 480.0 + 9.0) - 0.5);
		return min(a * 3.0, 1.0) * 0.9 + min(b * 3.0, 1.0) * 0.5;
	}
	return rings(p) * 0.45 + cel_noise(p * vec3(330.0, 12.0, 330.0)) * 0.8;
}

void fragment() {
	float matter = COLOR.a;
	vec3 c = COLOR.rgb;
	if (skinned && matter > 0.97 && c.r < 0.34 && c.r > c.b * 1.5 && c.g > c.r * 0.28) matter = 0.87; // gloves
	vec3 n = v_on;
	vec3 p = along(v_wp);
	ROUGHNESS = matter < 0.85 ? 0.3 : 1.0;
	float up = v_up;
	if (matter > 0.6 && matter < 0.97) {
		const float EPS = 0.0007;
		float h = relief(p, matter);
		vec3 g = vec3(relief(along(v_wp + vec3(EPS, 0, 0)), matter), relief(along(v_wp + vec3(0, EPS, 0)), matter), relief(along(v_wp + vec3(0, 0, EPS)), matter)) - h;
		g = clamp(g / EPS, -900.0, 900.0) * (matter < 0.8 ? 0.0006 : matter < 0.9 ? (skinned ? 0.00032 : 0.0009) : 0.0009);
		n = normalize(v_on);
		n = normalize(n - (g - n * dot(g, n)));
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
		up = NORMAL.y;
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	EMISSION = rim_light(NORMAL, VIEW, up) * (0.5 + c) * 1.25;
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);

	if (matter < 0.08) {
		c = mix(c, glow.rgb, min(glow_amount * 1.4, 1.0) * step(0.9, min(c.r, min(c.g, c.b)))); // white parts take the colour of the quality
		EMISSION += c * (0.35 + glow_amount * 1.6 + charge * 1.8) * (0.85 + 0.25 * sin(TIME * 3.0));
	} else if (matter < 0.25) {
		float k = clamp(v_wp.y / 0.2, 0.0, 1.0);
		float f = cel_noise(v_wp * vec3(42.0, 24.0, 42.0) - vec3(0.0, TIME * 4.2, 0.0)) * 0.65 + cel_noise(v_wp * vec3(95.0, 50.0, 95.0) - vec3(0.0, TIME * 8.0, 0.0)) * 0.35;
		if (f < k * 0.95 - 0.1) discard;
		float heat = clamp(f * 1.35 - k * 1.05 + 0.08 + fresnel * -0.2, 0.0, 1.0);
		vec3 fire = mix(vec3(0.75, 0.06, 0.01), vec3(1.0, 0.36, 0.03), smoothstep(0.05, 0.35, heat));
		fire = mix(fire, vec3(1.0, 0.85, 0.35), smoothstep(0.4, 0.75, heat));
		ALBEDO = vec3(0.0);
		EMISSION = fire * (1.5 + charge * 1.2);
		SPECULAR = 0.0;
	} else if (matter < 0.5) { // ice: dark inside, bright on the edges, with veins and bubbles
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(cel_noise(v_wp * vec3(60.0, 34.0, 60.0) + 3.0) - 0.5));
		float cloud = cel_noise(v_wp * 38.0 - VIEW * 1.5);
		c = mix(c * vec3(0.35, 0.6, 0.85), c, smoothstep(0.25, 0.75, cloud));
		c = mix(c, vec3(0.92, 0.98, 1.0), vein * 0.55 + fresnel * 0.6);
		EMISSION += c * (0.22 + 0.5 * fresnel + charge * 0.9 + glow_amount * 0.15) + glow.rgb * glow_amount * 0.12 * cloud;
	} else if (matter < 0.8) { // metal: reflects a sketch of the landscape
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float skyline = r.y + (cel_noise(r * 3.5 + 20.0) - 0.5) * 0.35;
		vec3 env = mix(air * vec3(0.10, 0.08, 0.07), air * vec3(0.30, 0.26, 0.24), smoothstep(-0.9, -0.05, skyline));
		env = mix(env, air * 1.35 + 0.06, smoothstep(-0.05, 0.08, skyline));
		env = mix(env, air * vec3(0.5, 0.62, 0.85) + 0.05, smoothstep(0.15, 0.8, skyline));
		float worn = smoothstep(0.5, 0.85, cel_noise(v_wp * 70.0) * 0.45 + cel_noise(v_wp * 190.0) * 0.35 + cel_noise(p * vec3(380.0, 30.0, 380.0)) * 0.2) * 0.75;
		float cut = abs(cel_noise(vec3(p.x * 55.0 + p.y * 30.0, p.y * 9.0, p.z * 55.0) + 40.0) - 0.5);
		float scratch = (1.0 - smoothstep(0.0, 0.014, cut)) * smoothstep(0.45, 0.6, cel_noise(v_wp * 30.0 + 60.0));
		vec3 tint = c * 1.7;
		c *= mix(vec3(0.34), vec3(0.24, 0.20, 0.18), worn); // tarnish keeps the light
		c += scratch * 0.12;
		EMISSION += env * mix(tint, vec3(1.0), fresnel * 0.7) * mix(0.85, 0.22, worn) + scratch * env * 0.35;
	} else if (matter < 0.9) { // leather: pale where hands rub, dark in the creases
		float crease = relief(p, matter) / 1.4;
		c *= mix(skinned ? 0.8 : 0.55, 1.12, smoothstep(0.1, 0.7, crease));
		c = mix(c, c * 1.5 + 0.015, smoothstep(0.55, 0.8, cel_noise(v_wp * 48.0)) * (skinned ? 0.2 : 0.5));
		EMISSION += (air * 0.5 + 0.2) * fresnel * c * 0.8;
	} else if (matter < 0.97) { // oiled wood
		float ring = rings(p);
		float fibre = cel_noise(p * vec3(300.0, 9.0, 300.0));
		float pore = smoothstep(0.66, 0.8, cel_noise(p * vec3(520.0, 26.0, 520.0) + 11.0));
		c *= mix(0.60, 1.2, smoothstep(0.0, 0.55, ring));
		c *= 0.8 + 0.4 * fibre;
		c = mix(c, c * vec3(1.25, 1.02, 0.8), cel_noise(p * vec3(30.0, 6.0, 30.0) + 30.0) * 0.8);
		c *= 1.0 - pore * 0.45;
		EMISSION += (air * 0.6 + 0.15) * pow(fresnel, 1.5) * 0.25;
	}
	if (matter > 0.25 || matter < 0.08) {
		ALBEDO = painted(c, up, v_ao, 170.0);
		EMISSION += ALBEDO * 0.1;
	}
}
