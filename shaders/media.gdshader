shader_type canvas_item;

uniform float brightness = 0.0;
uniform float contrast = 1.0;
uniform float saturation = 1.0;
uniform float warmth = 0.0;
uniform float vignette = 0.0;
uniform float blur = 0.0;
uniform float bars = 0.0;   // شريط سينمائي (نسبة من الارتفاع)
uniform float grain = 0.0;
// 1 glitch, 2 VHS, 3 RGB, 4 بكسل, 5 وميض, 6 مرآة, 7 نيون, 8 اهتزاز, 9 نبض, 10 فيلم قديم
uniform int fx = 0;
uniform float t = 0.0;
uniform float tint = 1.0;

float rnd(float n) { return fract(sin(n * 91.7) * 43758.5); }
float rnd2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	if (fx == 1) {
		float row = floor(uv.y * 24.0);
		float k = floor(t * 12.0);
		if (rnd(row + k) > 0.82) uv.x += (rnd(row * 3.0 + k) - 0.5) * 0.12;
	}
	if (fx == 4) uv = (floor(uv * 90.0) + 0.5) / 90.0;
	if (fx == 6 && uv.x > 0.5) uv.x = 1.0 - uv.x;
	if (fx == 8) uv = (uv - 0.5) / 1.04 + 0.5 + vec2(sin(t * 80.0), cos(t * 70.0)) * 0.008;
	if (fx == 9) uv = (uv - 0.5) / (1.0 + 0.10 * pow(abs(sin(t * 4.0)), 3.0)) + 0.5;
	vec4 c = texture(TEXTURE, uv);
	if (blur > 0.0) {
		vec3 sum = vec3(0.0);
		for (int x = -3; x <= 3; x++)
			for (int y = -3; y <= 3; y++)
				sum += texture(TEXTURE, uv + vec2(float(x), float(y)) * blur * 0.004).rgb;
		c.rgb = sum / 49.0;
	}
	if (fx == 1 || fx == 2 || fx == 3) {
		float d = fx == 3 ? 0.012 + 0.008 * sin(t * 9.0) : 0.006;
		c.r = texture(TEXTURE, uv + vec2(d, 0.0)).r;
		c.b = texture(TEXTURE, uv - vec2(d, 0.0)).b;
	}
	c.rgb += brightness;
	c.rgb = (c.rgb - 0.5) * contrast + 0.5;
	c.rgb = mix(vec3(dot(c.rgb, vec3(0.299, 0.587, 0.114))), c.rgb, saturation);
	c.r += warmth * 0.12;
	c.b -= warmth * 0.12;
	if (fx == 2) c.rgb *= 0.88 + 0.12 * sin(UV.y * 700.0 + t * 20.0);
	if (fx == 5) c.rgb += pow(1.0 - fract(t * 2.0), 6.0) * 0.8;
	if (fx == 7) {
		float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		c.rgb = mix(c.rgb, mix(vec3(0.08, 0.0, 0.3), vec3(1.0, 0.25, 0.75), l) * 1.15, 0.85);
	}
	if (fx == 10) {
		vec3 sepia = vec3(dot(c.rgb, vec3(0.393, 0.769, 0.189)), dot(c.rgb, vec3(0.349, 0.686, 0.168)), dot(c.rgb, vec3(0.272, 0.534, 0.131)));
		c.rgb = mix(c.rgb, sepia, 0.85) * (0.9 + 0.1 * rnd(floor(t * 18.0)));
		if (rnd(floor(t * 10.0) + floor(UV.x * 60.0)) > 0.993) c.rgb += 0.3;
	}
	if (grain > 0.0) c.rgb += (rnd2(UV * 900.0 + fract(t) * 50.0) - 0.5) * grain;
	c.rgb *= 1.0 - vignette * smoothstep(0.25, 0.75, distance(UV, vec2(0.5)));
	c.rgb *= tint;
	if (UV.y < bars || UV.y > 1.0 - bars) c = vec4(0.0, 0.0, 0.0, 1.0);
	COLOR = vec4(clamp(c.rgb, 0.0, 1.0), c.a);
}
