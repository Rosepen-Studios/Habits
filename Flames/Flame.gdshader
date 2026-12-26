shader_type canvas_item;

// Stylised flame for Godot 4.
// A tall main tongue with a big left lick and a smaller right lick, and an arch between them.
// The silhouette comes from a small lookup table (PROF) measured from the reference flame, so it
// can be scaled, but not reshaped, with the parameters. The body is flat red; yellow/orange heat sits
// low in the two licks with a thin red rim around it.
// Apply to a ColorRect or Sprite2D. The flame is anchored at base_position and grows upward.

group_uniforms colors;
uniform vec4 outer_color : source_color = vec4(0.89, 0.12, 0.12, 1.0); // red body
uniform vec4 mid_color   : source_color = vec4(0.89, 0.50, 0.10, 1.0); // orange transition
uniform vec4 core_color  : source_color = vec4(0.89, 0.89, 0.09, 1.0); // yellow heat
uniform float brightness  : hint_range(0.0, 3.0, 0.01) = 1.0;
uniform float heat_amount : hint_range(0.0, 1.0, 0.01) = 1.0;  // 0 = flat red flame
uniform float heat_height : hint_range(0.1, 1.0, 0.01) = 0.6; // how far up the licks the heat reaches

group_uniforms outline;
uniform vec4 outline_color : source_color = vec4(0.02, 0.12, 0.12, 1.0);
uniform float outline_width : hint_range(0.0, 0.05, 0.001) = 0.006; // 0 = no outline

group_uniforms size;
uniform float flame_size   : hint_range(0.1, 3.0, 0.01) = 1.0;   // overall scale
uniform float flame_height : hint_range(0.2, 1.5, 0.01) = 0.85;  // height of the flame (in rect heights)
uniform float width_scale  : hint_range(0.5, 1.5, 0.01) = 1.0;   // make the flame slimmer or wider
uniform vec2  base_position = vec2(0.5, 0.92);                   // UV position of the flame base
uniform float rect_aspect  : hint_range(0.0, 4.0, 0.01) = 0.0;   // rect width / height, 0 = detect automatically

group_uniforms shape;
uniform float roundness      : hint_range(0.0, 0.06, 0.001) = 0.025; // rounds all corners and tips (0 = off)
uniform float edge_blur      : hint_range(0.0, 0.05, 0.001) = 0.012; // 0 = crisp edge, higher = softer
uniform float merge_softness : hint_range(0.0, 0.1, 0.001)  = 0.03;  // rounding of the arch and inner corners

group_uniforms animation;
uniform float speed   : hint_range(0.0, 5.0, 0.01)  = 1.0;
uniform float sway    : hint_range(0.0, 0.3, 0.005) = 0.05;  // gentle side-to-side motion of the tip and licks
uniform float wobble  : hint_range(0.0, 0.05, 0.001) = 0.008; // slight ripple along the edges
uniform float flicker : hint_range(0.0, 1.0, 0.01)  = 0.15;  // licks rise and fall, flame breathes

// Silhouette lookup, one row per height step (v = 0 at the base, 1 at the tip):
// x = left edge, y = right edge, z = arch centre, w = arch half-width (all in units of flame height)
const int PROF_N = 81;
const float PROF_STEP = 0.0125;
const vec4 PROF[81] = vec4[81](
	vec4(-0.2676, 0.3085, 0.0223, 0.2587),  // v=0.0000
	vec4(-0.2850, 0.3184, 0.0219, 0.2504),  // v=0.0125
	vec4(-0.3014, 0.3291, 0.0211, 0.2435),  // v=0.0250
	vec4(-0.3140, 0.3373, 0.0200, 0.2393),  // v=0.0375
	vec4(-0.3246, 0.3433, 0.0189, 0.2367),  // v=0.0500
	vec4(-0.3340, 0.3481, 0.0181, 0.2346),  // v=0.0625
	vec4(-0.3428, 0.3523, 0.0176, 0.2322),  // v=0.0750
	vec4(-0.3510, 0.3563, 0.0177, 0.2291),  // v=0.0875
	vec4(-0.3584, 0.3599, 0.0190, 0.2251),  // v=0.1000
	vec4(-0.3649, 0.3632, 0.0220, 0.2195),  // v=0.1125
	vec4(-0.3706, 0.3661, 0.0276, 0.2108),  // v=0.1250
	vec4(-0.3756, 0.3686, 0.0369, 0.1978),  // v=0.1375
	vec4(-0.3801, 0.3711, 0.0485, 0.1822),  // v=0.1500
	vec4(-0.3839, 0.3735, 0.0583, 0.1682),  // v=0.1625
	vec4(-0.3869, 0.3756, 0.0640, 0.1573),  // v=0.1750
	vec4(-0.3894, 0.3775, 0.0668, 0.1489),  // v=0.1875
	vec4(-0.3917, 0.3791, 0.0676, 0.1417),  // v=0.2000
	vec4(-0.3934, 0.3807, 0.0671, 0.1353),  // v=0.2125
	vec4(-0.3943, 0.3824, 0.0655, 0.1291),  // v=0.2250
	vec4(-0.3945, 0.3842, 0.0630, 0.1229),  // v=0.2375
	vec4(-0.3941, 0.3859, 0.0599, 0.1168),  // v=0.2500
	vec4(-0.3931, 0.3874, 0.0564, 0.1104),  // v=0.2625
	vec4(-0.3917, 0.3885, 0.0527, 0.1039),  // v=0.2750
	vec4(-0.3899, 0.3894, 0.0492, 0.0974),  // v=0.2875
	vec4(-0.3875, 0.3902, 0.0460, 0.0908),  // v=0.3000
	vec4(-0.3843, 0.3905, 0.0435, 0.0844),  // v=0.3125
	vec4(-0.3807, 0.3898, 0.0416, 0.0784),  // v=0.3250
	vec4(-0.3764, 0.3863, 0.0406, 0.0730),  // v=0.3375
	vec4(-0.3715, 0.3776, 0.0405, 0.0682),  // v=0.3500
	vec4(-0.3661, 0.3618, 0.0413, 0.0639),  // v=0.3625
	vec4(-0.3599, 0.3394, 0.0427, 0.0599),  // v=0.3750
	vec4(-0.3533, 0.3162, 0.0446, 0.0561),  // v=0.3875
	vec4(-0.3464, 0.2941, 0.0468, 0.0523),  // v=0.4000
	vec4(-0.3387, 0.2741, 0.0494, 0.0483),  // v=0.4125
	vec4(-0.3303, 0.2606, 0.0521, 0.0435),  // v=0.4250
	vec4(-0.3214, 0.2536, 0.0549, 0.0372),  // v=0.4375
	vec4(-0.3117, 0.2510, 0.0579, 0.0284),  // v=0.4500
	vec4(-0.3016, 0.2507, 0.0599, 0.0186),  // v=0.4625
	vec4(-0.2910, 0.2508, 0.0600, 0.0175),  // v=0.4750
	vec4(-0.2800, 0.2504, 0.0600, 0.0175),  // v=0.4875
	vec4(-0.2692, 0.2490, 0.0600, 0.0175),  // v=0.5000
	vec4(-0.2584, 0.2467, 0.0600, 0.0175),  // v=0.5125
	vec4(-0.2475, 0.2436, 0.0600, 0.0175),  // v=0.5250
	vec4(-0.2367, 0.2400, 0.0600, 0.0175),  // v=0.5375
	vec4(-0.2259, 0.2361, 0.0600, 0.0175),  // v=0.5500
	vec4(-0.2151, 0.2316, 0.0600, 0.0175),  // v=0.5625
	vec4(-0.2046, 0.2270, 0.0600, 0.0175),  // v=0.5750
	vec4(-0.1942, 0.2218, 0.0600, 0.0175),  // v=0.5875
	vec4(-0.1837, 0.2158, 0.0600, 0.0175),  // v=0.6000
	vec4(-0.1736, 0.2097, 0.0600, 0.0175),  // v=0.6125
	vec4(-0.1637, 0.2036, 0.0600, 0.0175),  // v=0.6250
	vec4(-0.1537, 0.1974, 0.0600, 0.0175),  // v=0.6375
	vec4(-0.1439, 0.1911, 0.0600, 0.0175),  // v=0.6500
	vec4(-0.1341, 0.1845, 0.0600, 0.0175),  // v=0.6625
	vec4(-0.1243, 0.1778, 0.0600, 0.0175),  // v=0.6750
	vec4(-0.1149, 0.1714, 0.0600, 0.0175),  // v=0.6875
	vec4(-0.1059, 0.1649, 0.0600, 0.0175),  // v=0.7000
	vec4(-0.0972, 0.1586, 0.0600, 0.0175),  // v=0.7125
	vec4(-0.0892, 0.1528, 0.0600, 0.0175),  // v=0.7250
	vec4(-0.0818, 0.1472, 0.0600, 0.0175),  // v=0.7375
	vec4(-0.0745, 0.1419, 0.0600, 0.0175),  // v=0.7500
	vec4(-0.0680, 0.1369, 0.0600, 0.0175),  // v=0.7625
	vec4(-0.0618, 0.1319, 0.0600, 0.0175),  // v=0.7750
	vec4(-0.0559, 0.1266, 0.0600, 0.0175),  // v=0.7875
	vec4(-0.0508, 0.1213, 0.0600, 0.0175),  // v=0.8000
	vec4(-0.0464, 0.1161, 0.0600, 0.0175),  // v=0.8125
	vec4(-0.0421, 0.1111, 0.0600, 0.0175),  // v=0.8250
	vec4(-0.0379, 0.1060, 0.0600, 0.0175),  // v=0.8375
	vec4(-0.0342, 0.1004, 0.0600, 0.0175),  // v=0.8500
	vec4(-0.0312, 0.0947, 0.0600, 0.0175),  // v=0.8625
	vec4(-0.0288, 0.0891, 0.0600, 0.0175),  // v=0.8750
	vec4(-0.0269, 0.0832, 0.0600, 0.0175),  // v=0.8875
	vec4(-0.0252, 0.0773, 0.0600, 0.0175),  // v=0.9000
	vec4(-0.0239, 0.0713, 0.0600, 0.0175),  // v=0.9125
	vec4(-0.0227, 0.0651, 0.0600, 0.0175),  // v=0.9250
	vec4(-0.0216, 0.0586, 0.0600, 0.0175),  // v=0.9375
	vec4(-0.0205, 0.0518, 0.0600, 0.0175),  // v=0.9500
	vec4(-0.0193, 0.0443, 0.0600, 0.0175),  // v=0.9625
	vec4(-0.0173, 0.0351, 0.0600, 0.0175),  // v=0.9750
	vec4(-0.0160, 0.0338, 0.0600, 0.0175),  // v=0.9875
	vec4(-0.0116, 0.0293, 0.0600, 0.0175)   // v=1.0000
);

const float GAP_TOP = 0.468; // height of the top of the arch
const float TIP_TOP = 1.005; // height where the tip ends

// Smooth (Catmull-Rom) lookup, so the outline is a curve and not a chain of straight segments.
vec4 prof(float v) {
	float x = clamp(v, 0.0, 1.0) / PROF_STEP;
	int i = int(min(floor(x), float(PROF_N - 2)));
	float f = x - float(i);
	vec4 p0 = PROF[i > 0 ? i - 1 : 0];
	vec4 p1 = PROF[i];
	vec4 p2 = PROF[i + 1];
	vec4 p3 = PROF[i + 2 < PROF_N ? i + 2 : PROF_N - 1];
	return 0.5 * (2.0 * p1 + (p2 - p0) * f
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f
		+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * f * f * f);
}

// Half-width of the arch: from the table low down, a round dome near the top (blended, no step).
float gap_half(float v, float table_hw) {
	return mix(table_hw, 0.20 * sqrt(max(GAP_TOP - v, 0.0)), smoothstep(0.36, 0.44, v));
}

// Smooth intersection: like min(), but rounds the corner where two edges meet.
float smin(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0);
	return min(a, b) - h * h * 0.25 / max(k, 0.0001);
}

// Silhouette field: positive inside the flame, negative outside.
float sil(float u, float v) {
	vec4 P = prof(v);
	float hw = gap_half(v, P.w);
	float f_side = min(u - P.x, P.y - u);                // between the left and right edge
	float f_gap = max(abs(u - P.z) - hw, v - GAP_TOP);   // outside the arch
	float f = smin(f_side, f_gap, merge_softness);
	return smin(f, min(v, TIP_TOP - v), merge_softness * 2.0); // rounded base and tip
}

void fragment() {
	vec4 tint = COLOR;
	float t = TIME * speed;

	// Rect proportions, so the flame keeps its shape on any rect
	float asp = rect_aspect;
	if (asp <= 0.0) {
		asp = length(vec2(dFdx(UV.y), dFdy(UV.y))) / max(length(vec2(dFdx(UV.x), dFdy(UV.x))), 0.000001);
	}

	// Breathing: slightly taller means slightly narrower
	float br = 0.5 * (sin(t * 3.0) + sin(t * 4.7 + 1.3));
	float H = flame_height * (1.0 + flicker * 0.10 * br);
	float W = H * width_scale * (1.0 - flicker * 0.05 * br);

	// Flame space: u = sideways, v = upward, both relative to the flame height
	vec2 q = vec2((UV.x - base_position.x) * asp, -(UV.y - base_position.y)) / flame_size;
	float u = q.x / W;
	float v = q.y / H;

	// Slight ripple along the edges
	u += wobble * sin(v * 9.0 - t * 3.0) * clamp(v, 0.0, 1.0);

	// Motion: the tip sways, each lick sways and rises/falls on its own rhythm
	float side = smoothstep(0.1, -0.1, u);          // 1 on the left half, 0 on the right half
	float lobe = 1.0 - smoothstep(0.35, 0.55, v);   // 1 low down in the licks, 0 up the main tongue
	float vv = v / (1.0 + lobe * flicker * 0.5 * mix(sin(t * 3.1 + 3.0), sin(t * 2.6 + 1.7), side));
	float du = sway * (sin(t * 2.0 + v * 2.5) * v * v
		+ 0.5 * lobe * smoothstep(0.0, 0.3, v) * mix(sin(t * 3.4 + 3.0), sin(t * 2.9 + 1.7), side));
	float u2 = u - du;

	// Silhouette: between the left and right edge, outside the arch, inside the base and tip
	vec4 P = prof(vv);
	float hw = gap_half(vv, P.w);
	float f = sil(u2, vv);

	// Roundness: average the field over a small circle, which rounds every corner
	if (roundness > 0.0) {
		float sum = f;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * (PI * 0.25);
			sum += sil(u2 + cos(a) * roundness, vv + sin(a) * roundness);
		}
		f = sum / 9.0 + roundness * 0.3; // small lift so tips don't shrink
	}

	// Shape and outline masks
	float aa = fwidth(f) * 1.5 + edge_blur;
	float body = smoothstep(-aa, aa, f);
	float outl = smoothstep(-aa, aa, f + outline_width);

	// Heat: hot in the middle of each lick, low down, with a red rim around it
	float lick_w = (u2 < P.z) ? (P.z - hw - P.x) : (P.y - P.z - hw);
	float inner = clamp(f / max(lick_w * 0.5, 0.01), 0.0, 1.0);
	float hh = heat_height * ((u2 < P.z) ? 1.0 : 0.7); // the right lick is a little cooler and lower
	float vfade = 1.0 - smoothstep(hh * 0.35, hh, vv);
	float heat = smoothstep(0.15, 0.75, inner) * vfade * heat_amount;

	vec3 col = mix(outer_color.rgb, mid_color.rgb, smoothstep(0.0, 0.5, heat));
	col = mix(col, core_color.rgb, smoothstep(0.5, 1.0, heat));
	col = mix(outline_color.rgb, col, body);

	COLOR = vec4(col * brightness, outl) * tint;
}