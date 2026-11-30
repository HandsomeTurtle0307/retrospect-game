shader_type canvas_item;

// 主菜单背景：冷暖之间的近黑渐变 + 缓慢下移的潮气条纹 + 细颗粒。
// 刻意避开纯黑、避开高对比、避开任何"戏剧性"光效 —— 目标只是让画面"不那么干净"。

uniform vec4 color_top : source_color = vec4(0.066, 0.067, 0.071, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.100, 0.096, 0.086, 1.0);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.34;
uniform float grain_amount : hint_range(0.0, 0.2) = 0.030;
uniform float streak_amount : hint_range(0.0, 0.2) = 0.045;
uniform vec2 reference_resolution = vec2(1600.0, 900.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

// 平滑插值的值噪声：比逐格 hash 更柔和，不会出现方块
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;

	// 垂直渐变
	vec3 col = mix(color_top.rgb, color_bottom.rgb, smoothstep(0.0, 1.0, uv.y));

	// 轻微四周压暗，把注意力收到中间偏左
	vec2 centered = (uv - vec2(0.42, 0.5)) * vec2(0.85, 1.0);
	float falloff = smoothstep(0.95, 0.20, length(centered));
	col *= mix(1.0 - vignette_strength, 1.0, falloff);

	// 潮气：两层竖向拉长的平滑噪声，极慢下移。只做极淡的亮度起伏，不画"条纹"。
	float wisp_a = vnoise(vec2(uv.x * 21.0, uv.y * 1.7 + TIME * 0.020));
	float wisp_b = vnoise(vec2(uv.x * 8.0 + 17.0, uv.y * 3.1 - TIME * 0.013));
	float wisps = smoothstep(0.70, 1.0, wisp_a * 0.62 + wisp_b * 0.38);
	col += vec3(0.74, 0.76, 0.74) * wisps * streak_amount;

	// 颗粒：按像素量化 + 低频更新，避免逐帧闪烁
	vec2 pixel = floor(uv * reference_resolution);
	float tick = floor(TIME * 10.0);
	float grain = hash(pixel + vec2(tick * 37.0, tick * 11.0));
	col += (grain - 0.5) * grain_amount;

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
