extends Control
## Кинематографическая вступительная заставка — Prestige TV Opening Title Sequence (Director's Cut V5)
## Вдохновлена титрами Luther (BBC), Jessica Jones (Netflix) и True Detective S2 (Elastic).
## Синхронизирована строго по тактам и битам трека res://Assets/Audio/Music/Intro/Latvian-Spy.ogg (2:10):
## - Бессеточный C-infinity органический шейдер (0 квадратиков, 0 мозаичных швов на любом GPU!)
## - 4 гладких срежиссированных нуарных перехода строго в музыкальные доли
## - Твои культовые оригинальные тексты вынесены ближе к началу (без лишнего кринжа), во второй половине — чистое кино
## - Референсный акварельный кадр Данилы и Генерала Джонни + чистый багровый финал Luther с Данилой

signal splash_finished

const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"
const INTRO_MUSIC_PATH := "res://Assets/Audio/Music/Intro/Latvian-Spy.ogg"
const INTRO_MUSIC_FOLDER := "res://Assets/Audio/Music/Intro"

# Все авторские нуарные арты заставки
const TEX_01 := "res://Assets/Textures/Splash/splash_01_fingerprint.jpg"
const TEX_02 := "res://Assets/Textures/Splash/splash_02_window.jpg"
const TEX_03 := "res://Assets/Textures/Splash/splash_03_danila.jpg"
const TEX_04 := "res://Assets/Textures/Splash/splash_04_alley.jpg"
const TEX_05 := "res://Assets/Textures/Splash/splash_05_kebab.jpg"
const TEX_06 := "res://Assets/Textures/Splash/splash_06_factory.jpg"
const TEX_07 := "res://Assets/Textures/Splash/splash_07_clocks.jpg"
const TEX_08 := "res://Assets/Textures/Splash/splash_08_hearth.jpg"
const TEX_09 := "res://Assets/Textures/Splash/splash_09_threads.jpg"
const TEX_10 := "res://Assets/Textures/Splash/splash_10_general.jpg"
const TEX_11 := "res://Assets/Textures/Splash/splash_11_wiretap.jpg"
const TEX_12 := "res://Assets/Textures/Splash/splash_12_train.jpg"
const TEX_13 := "res://Assets/Textures/Splash/splash_13_province_rain.jpg"
const TEX_14 := "res://Assets/Textures/Splash/splash_14_parchment_horizon.jpg"
const TEX_15 := "res://Assets/Textures/Splash/splash_15_orphanage_gates.jpg"
const TEX_16 := "res://Assets/Textures/Splash/splash_16_cards_smoke.jpg"
const TEX_17 := "res://Assets/Textures/Splash/splash_17_apartment_rain.jpg"
const TEX_18 := "res://Assets/Textures/Splash/splash_18_dossier_ember.jpg"
const TEX_19 := "res://Assets/Textures/Splash/splash_19_opposing_agents.jpg"

# Реальный игровой спрайт Данилы (для чистой киношной светотени в начале и финале Luther)
const CHR_DANILA_CASUAL := "res://Characters/Danila/danila_casual_serious.png"

const COL_CREAM := Color(0.955, 0.925, 0.855, 1.0)
const COL_INK := Color(0.068, 0.065, 0.080, 1.0)
const COL_CRIMSON := Color(0.86, 0.14, 0.20, 1.0)
const COL_BRASS := Color(0.91, 0.73, 0.35, 1.0)

# ============================================================
# SELF-CONTAINED STAGE SLOT SHADER (V5 — 100% GRIDLESS & ARTIFACT-FREE!)
# Uses pure C-infinity domain-warped trigonometric organic_fbm() —
# ZERO floor(), ZERO fract(), ZERO square grid cells, ZERO mosaic seams!
# ============================================================
const SHADER_STAGE_SLOT := """
shader_type canvas_item;

uniform sampler2D tex_base : source_color, filter_linear_mipmap;
uniform sampler2D tex_de : source_color, filter_linear_mipmap;
uniform sampler2D tex_char1 : source_color, filter_linear_mipmap;
uniform sampler2D tex_char1_fill : source_color, filter_linear_mipmap;

uniform vec2 vp_size = vec2(1920.0, 1080.0);

uniform float scale_a = 1.06;
uniform vec2 offset_a = vec2(0.0);
uniform float rot_a = 0.0;

uniform float scale_b = 1.12;
uniform vec2 offset_b = vec2(0.0);
uniform float rot_b = 0.0;

uniform float de_amt : hint_range(0.0, 1.0) = 0.0;
uniform float smear_amt : hint_range(0.0, 1.0) = 0.0;

// Filmic Chiaroscuro Real Danila Layer (0=Warm Parchment Watercolor, 1=BBC Luther Crimson Darkroom)
uniform float char1_strength : hint_range(0.0, 1.0) = 0.0;
uniform float char1_style = 0.0;
uniform vec2 char1_pos = vec2(0.73, 0.61);
uniform float char1_height = 1.02;
uniform float char1_flip = 0.0;

// Luther Finale Darkroom Halo + Smooth Rain Shimmer (ZERO blocky squares!)
uniform float luther_finale : hint_range(0.0, 1.0) = 0.0;

// 4 Silky Gridless Noir Transitions (0=InkBurn, 1=RainWaterfall, 2=LutherSweep, 3=GhostMelt)
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform int trans_type = 0;
uniform float burn_edge : hint_range(0.0, 1.0) = 0.65;
uniform float bass_glow : hint_range(0.0, 0.30) = 0.0;
uniform float fade_black : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tint_col : source_color = vec3(0.85, 0.14, 0.18);
uniform float tint_amt : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

vec2 cover_uv(vec2 uv, vec2 tsize, vec2 vpsize) {
	float tex_a = tsize.x / max(tsize.y, 1.0);
	float vp_a = vpsize.x / max(vpsize.y, 1.0);
	vec2 p = uv - vec2(0.5);
	if (vp_a > tex_a) {
		p.y *= tex_a / vp_a;
	} else {
		p.x *= vp_a / tex_a;
	}
	return p + vec2(0.5);
}

vec2 transform_uv(vec2 uv, float sc, vec2 off, float deg) {
	vec2 p = uv - vec2(0.5);
	float rad = radians(deg);
	float cs = cos(rad);
	float sn = sin(rad);
	p = vec2(p.x * cs - p.y * sn, p.x * sn + p.y * cs);
	p = (p / max(sc, 0.2)) + vec2(0.5) + off;
	return clamp(p, vec2(0.002), vec2(0.998));
}

vec2 char_uv(vec2 uv, vec2 pos, float h_frac, vec2 tsize, vec2 vpsize, float flip_x) {
	float sp_a = tsize.x / max(tsize.y, 1.0);
	float vp_a = vpsize.x / max(vpsize.y, 1.0);
	float w_frac = h_frac * sp_a / max(vp_a, 0.5);
	vec2 local = (uv - pos) / vec2(max(w_frac, 0.01), max(h_frac, 0.01)) + vec2(0.5);
	if (flip_x > 0.5) {
		local.x = 1.0 - local.x;
	}
	return local;
}

// 100% C-infinity smooth, gridless watercolor/smoke FBM (ZERO floor/fract -> ZERO square artifacts!)
float organic_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.50;
	float wsum = 0.0;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		vec2 q = p + vec2(sin(p.y * 1.13 + 0.7), cos(p.x * 1.07 - 0.5)) * 0.62;
		float wave = 0.5 + 0.5 * (sin(q.x) * cos(q.y));
		v += a * wave;
		wsum += a;
		p = rot * p * 1.88 + vec2(2.31, 1.73);
		a *= 0.48;
	}
	return clamp(v / max(wsum, 0.001), 0.0, 1.0);
}

// Smooth gridless vertical watercolor paint-streak field for Jessica Jones rain transitions
float rain_streak_field(vec2 uv, float t) {
	float x1 = sin(uv.x * 23.0 + sin(uv.y * 3.1 - t * 0.4) * 0.6);
	float x2 = cos(uv.x * 41.0 - uv.y * 1.7 + 1.3);
	float x3 = sin(uv.x * 13.0 + uv.y * 2.4 + t * 0.25);
	return clamp(0.5 + 0.24 * x1 + 0.14 * x2 + 0.18 * x3, 0.0, 1.0);
}

vec3 sample_smeared(sampler2D tex, vec2 uv, float amt) {
	vec3 base = texture(tex, uv).rgb;
	if (amt <= 0.005) {
		return base;
	}
	vec3 acc = base * 0.44;
	float wsum = 0.44;
	for (int k = 1; k <= 4; k++) {
		float fk = float(k);
		float dy = fk * 0.014 * amt;
		vec3 s1 = texture(tex, clamp(uv + vec2(0.0, dy), vec2(0.002), vec2(0.998))).rgb;
		vec3 s2 = texture(tex, clamp(uv - vec2(0.0, dy * 0.65), vec2(0.002), vec2(0.998))).rgb;
		float w = 0.15 / (0.65 + fk * 0.35);
		acc += max(s1, s2 * 0.86) * w;
		wsum += w;
	}
	vec3 smeared = acc / wsum;
	float lum = dot(smeared, vec3(0.299, 0.587, 0.114));
	return mix(base, max(base, smeared * 1.12), amt * smoothstep(0.10, 0.72, lum) * 0.90 + amt * 0.22);
}

vec3 composite_noir_character(
	vec3 bg_col, vec2 uv, sampler2D t_char, sampler2D t_fill, vec2 uv_fill,
	vec2 pos, float h_frac, float flip_x, float strength, float style
) {
	if (strength <= 0.005) {
		return bg_col;
	}
	vec2 tsize = vec2(textureSize(t_char, 0));
	vec2 cuv = char_uv(uv, pos, h_frac, tsize, vp_size, flip_x);
	if (cuv.x < 0.004 || cuv.x > 0.996 || cuv.y < 0.004 || cuv.y > 0.996) {
		return bg_col;
	}
	vec4 cs = texture(t_char, cuv);
	float a0 = cs.a;
	float a1 = texture(t_char, clamp(cuv + vec2(0.0024, 0.0016), vec2(0.002), vec2(0.998))).a;
	float a2 = texture(t_char, clamp(cuv + vec2(-0.0024, 0.0016), vec2(0.002), vec2(0.998))).a;
	float a3 = texture(t_char, clamp(cuv + vec2(0.0016, -0.0024), vec2(0.002), vec2(0.998))).a;
	float a4 = texture(t_char, clamp(cuv + vec2(-0.0016, -0.0024), vec2(0.002), vec2(0.998))).a;
	float raw_a = smoothstep(0.18, 0.76, a0 * 0.48 + (a1 + a2 + a3 + a4) * 0.13);
	if (raw_a <= 0.004) {
		return bg_col;
	}

	float bot_fade = smoothstep(0.96, 0.66, cuv.y);
	float mask = raw_a * bot_fade;

	vec3 src = cs.rgb;
	float lum = dot(src, vec3(0.299, 0.587, 0.114));
	float sc_lum = smoothstep(0.06, 0.92, lum);
	vec3 fill_col = texture(t_fill, uv_fill).rgb;

	// Double-exposure lives strictly BELOW the collar (jacket/torso) — face stays crisp & clear!
	float coat_mask = smoothstep(0.42, 0.74, cuv.y);
	float paper_grain = 0.94 + 0.10 * organic_fbm(uv * vec2(12.0, 9.0));

	vec3 char_col;
	if (style < 0.5) {
		// STYLE 0: Warm Watercolor Chiaroscuro on Parchment
		vec3 warm_sepia = mix(vec3(0.075, 0.062, 0.072), vec3(0.94, 0.84, 0.70), sc_lum);
		vec3 harmonized = mix(warm_sepia, src * vec3(0.98, 0.91, 0.82), 0.58);
		float side_key = smoothstep(0.76, 0.22, cuv.x);
		vec3 lit = harmonized * mix(vec3(0.56, 0.52, 0.58), vec3(1.12, 1.04, 0.94), side_key);
		lit += vec3(0.16, 0.07, 0.04) * pow(side_key, 2.2) * sc_lum;
		vec3 coat_de = mix(lit * 0.52, fill_col * 1.15, 0.62) + fill_col * 0.20;
		char_col = mix(lit, coat_de, coat_mask * 0.86) * paper_grain;
	} else {
		// STYLE 1: BBC Luther Ruby-Crimson Darkroom Chiaroscuro (Final Title Card!)
		vec3 noir_grade = mix(vec3(0.042, 0.030, 0.040), vec3(0.96, 0.82, 0.72), sc_lum);
		vec3 base_tone = mix(noir_grade, src * vec3(1.02, 0.86, 0.78), 0.54);
		float side_key = smoothstep(0.74, 0.20, cuv.x);
		vec3 shadow_col = base_tone * vec3(0.36, 0.25, 0.30);
		vec3 key_col = base_tone * vec3(1.14, 0.86, 0.74) + vec3(0.26, 0.05, 0.04) * pow(sc_lum, 1.2);
		vec3 lit = mix(shadow_col, key_col, side_key);
		// Subtle ruby darkroom wrap on far-right shoulder/hair edge
		lit += vec3(0.72, 0.12, 0.14) * pow(1.0 - side_key, 2.2) * sc_lum * 0.34;
		// Dark wet crimson-amber Warsaw alley glowing inside lower leather jacket (ZERO white sleeve patches!)
		vec3 dark_fill = clamp(fill_col * vec3(1.12, 0.78, 0.68), 0.0, 0.85);
		vec3 coat_de = mix(lit * 0.44, dark_fill, 0.62) + dark_fill * vec3(0.22, 0.06, 0.05);
		char_col = mix(lit, coat_de, coat_mask * 0.84) * paper_grain;
	}

	float ink_n = organic_fbm(uv * vec2(8.0, 6.0) + vec2(time_sec * 0.05, 0.0));
	float final_mask = clamp(mask * smoothstep(0.08, 0.38, ink_n * 0.18 + mask * 0.92), 0.0, 1.0);
	return mix(bg_col, clamp(char_col, 0.0, 1.0), final_mask * strength);
}

void fragment() {
	if (reveal <= 0.001) {
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	} else {
		vec2 base_sz = vec2(textureSize(tex_base, 0));
		vec2 de_sz = vec2(textureSize(tex_de, 0));
		vec2 uva = transform_uv(cover_uv(UV, base_sz, vp_size), scale_a, offset_a, rot_a);
		vec2 uvb = transform_uv(cover_uv(UV, de_sz, vp_size), scale_b, offset_b, rot_b);

		float rev_peak = sin(reveal * 3.14159265);
		float trans_smear = (trans_type == 1) ? (rev_peak * 0.56) : (rev_peak * 0.24);
		float eff_smear = clamp(smear_amt + trans_smear, 0.0, 1.0);

		vec3 col_a = sample_smeared(tex_base, uva, eff_smear);
		vec3 final_col = col_a;

		// Live Counter-Parallax Double-Exposure
		if (de_amt > 0.01) {
			vec3 col_b = sample_smeared(tex_de, uvb, eff_smear * 0.85);
			float lum_a = dot(col_a, vec3(0.299, 0.587, 0.114));
			vec3 screen_ab = 1.0 - (1.0 - col_a) * (1.0 - col_b * 0.92);
			vec3 mult_ab = col_a * mix(vec3(1.0), col_b * 1.60, 0.72);
			float shadow_mask = 1.0 - smoothstep(0.08, 0.68, lum_a);
			vec3 de_col = mix(mult_ab, screen_ab, shadow_mask * 0.78 + 0.18);
			final_col = mix(col_a, de_col, de_amt);
		}

		// Optional Luther crimson/dusk grade
		if (tint_amt > 0.005) {
			float l = dot(final_col, vec3(0.299, 0.587, 0.114));
			vec3 graded = mix(vec3(0.03, 0.02, 0.026), tint_col * 1.15, smoothstep(0.08, 0.84, l));
			final_col = mix(final_col, graded, tint_amt);
		}

		// BBC LUTHER FINALE DARKROOM STAGE (100% silky gridless smoke & ruby glow — ZERO squares!)
		if (luther_finale > 0.01) {
			float smoke_n = organic_fbm(UV * vec2(5.5, 4.0) + vec2(-time_sec * 0.18, time_sec * 0.12));
			vec2 halo_d = (UV - vec2(0.74, 0.45)) * vec2(1.05, 1.38);
			float halo = exp(-dot(halo_d, halo_d) * 5.0) * (0.76 + 0.34 * smoke_n);
			float left_velvet = smoothstep(0.20, 0.66, UV.x);
			vec3 darkroom = final_col * (0.14 + 0.44 * left_velvet);
			darkroom += vec3(0.80, 0.10, 0.13) * halo * 0.92;
			darkroom += vec3(0.92, 0.40, 0.15) * pow(halo, 2.4) * 0.36;
			final_col = mix(final_col, darkroom, luther_finale);
		}

		// Composite Filmic Chiaroscuro Real Danila
		if (char1_strength > 0.005) {
			vec2 fill1_sz = vec2(textureSize(tex_char1_fill, 0));
			vec2 uv_f1 = transform_uv(cover_uv(UV, fill1_sz, vp_size), scale_b, offset_b, rot_b);
			final_col = composite_noir_character(final_col, UV, tex_char1, tex_char1_fill, uv_f1,
				char1_pos, char1_height, char1_flip, char1_strength, char1_style);
		}

		// Silky atmospheric slanted rain shimmer on Luther Finale (strictly zero square blobs, clears face!)
		if (luther_finale > 0.01) {
			float r_coord = UV.x * 78.0 + UV.y * 14.0;
			float r_wave = pow(0.5 + 0.5 * sin(r_coord + sin(UV.y * 7.0 - time_sec * 3.8) * 1.4), 10.0);
			float r_pulse = 0.5 + 0.5 * sin(UV.y * 9.0 - time_sec * 5.2 + UV.x * 11.0);
			// Keep subtle diagonal rain strictly around shoulders/background, clear off face center!
			vec2 face_d = (UV - vec2(0.74, 0.32)) * vec2(1.6, 1.0);
			float away_face = smoothstep(0.10, 0.28, length(face_d));
			float right_zone = smoothstep(0.36, 0.78, UV.x);
			final_col += vec3(0.95, 0.68, 0.60) * r_wave * r_pulse * right_zone * away_face * 0.14 * luther_finale;
		}

		// Subtle music bass breath + fade to black
		final_col *= (1.0 + bass_glow + rev_peak * 0.05);
		final_col = mix(final_col, vec3(0.0), fade_black);

		// 4 SILKY GRIDLESS NOIR TRANSITIONS (ZERO mosaic squares, ZERO harsh cuts!)
		float alpha = 1.0;
		if (reveal < 0.999) {
			float n = organic_fbm(UV * vec2(4.6, 3.2) + vec2(time_sec * 0.14, -time_sec * 0.10));
			float lum_in = dot(final_col, vec3(0.299, 0.587, 0.114));

			if (trans_type == 1) {
				// TYPE 1: Jessica Jones Silky Vertical Rain-Smear Waterfall
				float streak = rain_streak_field(UV, time_sec);
				float mask_val = clamp(UV.y * 0.56 + streak * 0.28 + n * 0.16, 0.0, 1.0);
				float thresh = reveal * 1.44 - 0.22;
				float wet_a = smoothstep(mask_val - 0.20, mask_val + 0.20, thresh);
				alpha = clamp(mix(wet_a, reveal, 0.24), 0.0, 1.0);
				float edge = (1.0 - abs(wet_a * 2.0 - 1.0)) * rev_peak;
				final_col += mix(vec3(0.84, 0.15, 0.19), vec3(0.94, 0.64, 0.26), streak) * edge * 0.24;
			} else if (trans_type == 2) {
				// TYPE 2: BBC Luther Sleek Diagonal Crimson Darkroom Sweep (musical beat drop!)
				float diag = clamp(UV.x * 0.66 + UV.y * 0.22 + n * 0.22 - 0.06, 0.0, 1.0);
				float thresh = reveal * 1.40 - 0.20;
				float sweep_a = smoothstep(diag - 0.18, diag + 0.18, thresh);
				alpha = clamp(sweep_a, 0.0, 1.0);
				float slash = (1.0 - abs(sweep_a * 2.0 - 1.0)) * rev_peak;
				final_col += mix(vec3(0.90, 0.13, 0.18), vec3(0.98, 0.72, 0.34), n) * slash * 0.40;
			} else if (trans_type == 3) {
				// TYPE 3: True Detective Poetic Double-Exposure Ghost Melt
				float mask_val = clamp(mix(1.0 - lum_in, n, 0.48), 0.0, 1.0);
				float thresh = reveal * 1.50 - 0.25;
				float ghost_a = smoothstep(mask_val - 0.25, mask_val + 0.25, thresh);
				alpha = clamp(mix(ghost_a, reveal, 0.38), 0.0, 1.0);
				final_col += vec3(0.18, 0.12, 0.09) * rev_peak * lum_in;
			} else {
				// TYPE 0: Signature Organic Watercolor Ink-Bleed + 35mm Crimson-Amber Film Burn!
				float mask_val = clamp(mix(1.0 - lum_in, n, 0.62) * 0.78 + 0.11, 0.0, 1.0);
				float thresh = reveal * 1.40 - 0.20;
				float organic_a = smoothstep(mask_val - 0.18, mask_val + 0.18, thresh);
				alpha = clamp(mix(organic_a, reveal, 0.20), 0.0, 1.0);
				float frontier = (1.0 - abs(organic_a * 2.0 - 1.0)) * rev_peak * burn_edge;
				vec3 burn_col = mix(vec3(0.84, 0.12, 0.16), vec3(0.96, 0.58, 0.20), n);
				final_col += burn_col * frontier * 0.32;
			}
		}

		COLOR = vec4(clamp(final_col, 0.0, 1.0), alpha);
	}
}
"""

# Rich 35mm Cinema Grain + Warm Anamorphic Edge Light Leak + Noir Vignette
const SHADER_CINEMA_FINISH := """
shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float grain_strength : hint_range(0.0, 0.12) = 0.034;
uniform float vignette_strength : hint_range(0.0, 0.85) = 0.38;
uniform float leak_strength : hint_range(0.0, 0.35) = 0.085;
uniform float beat_flash : hint_range(0.0, 0.25) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 dv = (uv - vec2(0.5)) * vec2(1.14, 1.0);
	float vig = smoothstep(0.42, 1.06, length(dv) * 1.24) * vignette_strength;

	float wave = 0.5 + 0.5 * sin(time_sec * 0.55 + uv.y * 2.2);
	float edge_r = smoothstep(0.72, 1.05, uv.x) * wave * (leak_strength + beat_flash * 0.5);
	float edge_l = smoothstep(0.24, -0.05, uv.x) * (1.0 - wave) * (leak_strength * 0.65 + beat_flash * 0.3);
	vec3 leak_col = vec3(0.84, 0.15, 0.18) * edge_r + vec3(0.90, 0.58, 0.22) * edge_l;

	float g = (hash12(FRAGCOORD.xy + vec2(floor(time_sec * 24.0) * 17.3, floor(time_sec * 24.0) * 31.7)) - 0.5) * grain_strength;

	vec3 col = leak_col + vec3(max(g, 0.0) * 0.82);
	float alpha = clamp(vig + edge_r * 0.44 + edge_l * 0.34 + abs(g) * 0.82, 0.0, 0.82);
	COLOR = vec4(col, alpha);
}
"""

var _font_bold: Font = null
var _textures: Dictionary = {}
var _dummy_transparent_tex: ImageTexture
var _cues: Array[Dictionary] = []

var _active_cue_idx: int = -1
var _out_cue_idx: int = -1
var _last_finale_stage: int = -1

var _music_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _song_time: float = 0.0
var _boot_time: float = 0.0
var _skip_requested: bool = false
var _finishing: bool = false
var _test_seek_offset: float = -1.0

# Dual-Slot Ping-Pong GPU Stage
var _stage_pivot: Control
var _slot_rects: Array[ColorRect] = []
var _slot_mats: Array[ShaderMaterial] = []
var _in_slot: int = 0
var _out_slot: int = 1
var _trans_start_t: float = 0.0
var _trans_dur: float = 0.0

var _cinema_grade: ColorRect
var _grade_mat: ShaderMaterial
var _flash_rect: ColorRect
var _bar_top: ColorRect
var _bar_bot: ColorRect
var _curtain: ColorRect
var _open_tw: Tween

# Prestige TV Editorial Credit Block
var _credit_wrap: Control
var _credit_rule: ColorRect
var _credit_role: Label
var _credit_main: Label
var _credit_sub: Label
var _credit_base_pos: Vector2 = Vector2(104, 410)
var _credit_drift_x: float = 20.0
var _credit_has_text: bool = false
var _credit_block_w: float = 760.0

# Finale Staccato Luther Title Assembly (125.95s .. 131.65s)
var _finale_layer: Control
var _fin_left_scrim: ColorRect
var _fin_card_box: Control
var _fin_word1: Label
var _fin_word2: Label
var _fin_word3: Label
var _fin_slash: ColorRect
var _fin_sub: Label
var _fin_meta: Label

# Discreet mouse-only skip whisper (100% invisible when watching untouched!)
var _ghost_skip_btn: Button
var _mouse_idle_timer: float = 0.0
var _last_mouse_pos: Vector2 = Vector2(-9999, -9999)

var _shake_amp: float = 0.0
var _last_vp: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)

	_create_dummy_texture()
	_preload_textures()
	_build_timeline_cues()
	_build_ui(_get_vp())
	_start_music()

	_activate_cue(0, false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_layout_responsive(_get_vp())


func _get_vp() -> Vector2:
	var sz := get_viewport_rect().size
	if sz.x < 100.0 or sz.y < 100.0:
		return Vector2(1920.0, 1080.0)
	return sz


func _create_dummy_texture() -> void:
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_dummy_transparent_tex = ImageTexture.create_from_image(img)


func _apply_font(ctrl: Control, font_size: int, color: Color, outline_px: int = 0, outline_col: Color = Color.BLACK) -> void:
	if _font_bold:
		ctrl.add_theme_font_override("font", _font_bold)
	ctrl.add_theme_font_size_override("font_size", font_size)
	ctrl.add_theme_color_override("font_color", color)
	if outline_px > 0:
		ctrl.add_theme_constant_override("outline_size", outline_px)
		ctrl.add_theme_color_override("font_outline_color", outline_col)
	else:
		ctrl.add_theme_constant_override("outline_size", 0)


func _preload_textures() -> void:
	var all_paths := [
		TEX_01, TEX_02, TEX_03, TEX_04, TEX_05, TEX_06,
		TEX_07, TEX_08, TEX_09, TEX_10, TEX_11, TEX_12,
		TEX_13, TEX_14, TEX_15, TEX_16, TEX_17, TEX_18, TEX_19,
		CHR_DANILA_CASUAL,
	]
	for p in all_paths:
		if ResourceLoader.exists(p):
			_textures[p] = load(p)


# ============================================================
# 18 EXACT BEAT-LOCKED CUES FOR Latvian-Spy.ogg (129.994s)
# Every single cut hits an exact musical phrase downbeat!
# All user's iconic original texts brought right to the front — ZERO cringe filler!
# trans_type: 0=InkBurn, 1=RainWaterfall, 2=LutherSweep, 3=GhostMelt
# ============================================================

func _build_timeline_cues() -> void:
	_cues = [
		# --- ACT 0: WHISPER ACAPELLA PROLOGUE (0.00s - 10.68s) ---
		{
			# Phrase 1 (0.00s): Crimson Warsaw fingerprint map
			"t0": 0.00, "t1": 5.35, "trans": 0.0, "trans_type": 0,
			"tex_a": TEX_01, "tex_b": TEX_01, "de": 0.0, "smear": 0.08,
			"sa0": 1.24, "sa1": 1.03, "oa0": Vector2(0.03, 0.01), "oa1": Vector2(-0.01, -0.01), "ra0": -1.4, "ra1": 0.6,
			"role": "",
			"main": "БЫДЛО ГЕЙМС",
			"sub": "п р е д с т а в л я е т",
			"align": "left", "on_light": false, "flash": 0.0
		},
		{
			# Phrase 2 (5.35s): Rainy barred orphanage window + Classic #1!
			"t0": 5.35, "t1": 10.68, "trans": 1.35, "trans_type": 1,
			"tex_a": TEX_02, "tex_b": TEX_02, "de": 0.0, "smear": 0.34,
			"sa0": 1.04, "sa1": 1.18, "oa0": Vector2(-0.02, 0.01), "oa1": Vector2(0.02, -0.01), "ra0": 0.8, "ra1": -0.6,
			"role": "ВНИМАНИЕ",
			"main": "ПОВЕДЕНИЕ ПЕРСОНАЖЕЙ\nНЕ ПРИМЕР ДЛЯ ПОДРАЖАНИЯ",
			"sub": "оно является смыслом жизни",
			"align": "left", "on_light": false, "flash": 0.0
		},

		# --- ACT I: CHORUS 1 BEAT DROP (10.68s - 33.55s) ---
		{
			# EXACT BEAT DROP (10.68s): Real Danila warm watercolor chiaroscuro on Parchment Highway!
			"t0": 10.68, "t1": 18.20, "trans": 0.80, "trans_type": 2,
			"tex_a": TEX_14, "tex_b": TEX_04, "de": 0.0, "smear": 0.04,
			"sa0": 1.12, "sa1": 1.03, "oa0": Vector2(0.01, 0.01), "oa1": Vector2(-0.01, 0.0), "ra0": -0.5, "ra1": 0.3,
			"sb0": 1.16, "sb1": 1.04, "ob0": Vector2(-0.02, 0.01), "ob1": Vector2(0.02, -0.01), "rb0": 0.6, "rb1": -0.4,
			"char1": CHR_DANILA_CASUAL, "char1_fill": TEX_04, "char1_str": 0.96, "char1_style": 0.0,
			"char1_pos0": Vector2(0.73, 0.61), "char1_pos1": Vector2(0.70, 0.58),
			"char1_h0": 1.00, "char1_h1": 1.07, "char1_flip": 0.0,
			"role": "В ГЛАВНОЙ РОЛИ",
			"main": "ДАНИЛА КОВАЛЬСКИЙ",
			"sub": "",
			"align": "left", "on_light": true, "flash": 0.40
		},
		{
			# Exact bar (18.20s): Pure Wet Warsaw Alley + Classic Broken Keyboards (silky Rain Waterfall transition!)
			"t0": 18.20, "t1": 25.85, "trans": 1.35, "trans_type": 1,
			"tex_a": TEX_04, "tex_b": TEX_04, "de": 0.0, "smear": 0.36,
			"sa0": 1.03, "sa1": 1.17, "oa0": Vector2(0.0, 0.02), "oa1": Vector2(-0.02, -0.01), "ra0": 1.0, "ra1": -0.5,
			"role": "ОФИЦИАЛЬНОЕ ПРЕДУПРЕЖДЕНИЕ",
			"main": "РАЗРАБОТЧИКИ НЕ НЕСУТ\nОТВЕТСТВЕННОСТИ ЗА",
			"sub": "сломанные клавиатуры • испорченное настроение\nпотерянное время • утраченную веру в человечество",
			"align": "right", "on_light": false, "flash": 0.0
		},
		{
			# Exact bar (25.85s): Pure Vintage Cards & Crimson Cigarette Smoke + Classic Ministry of Health!
			"t0": 25.85, "t1": 33.55, "trans": 1.35, "trans_type": 0,
			"tex_a": TEX_16, "tex_b": TEX_16, "de": 0.0, "smear": 0.14,
			"sa0": 1.04, "sa1": 1.16, "oa0": Vector2(-0.02, 0.01), "oa1": Vector2(0.02, -0.01), "ra0": -0.7, "ra1": 0.5,
			"role": "МИНЗДРАВ ПРЕДУПРЕЖДАЕТ",
			"main": "КУРЕНИЕ УБИВАЕТ",
			"sub": "...но персонажей нашей игры\nэто никогда не останавливало",
			"align": "upper_left", "on_light": false, "flash": 0.0
		},

		# --- ACT II: VERSE 2 DRIVING GROOVE (33.55s - 56.55s) ---
		{
			# EXACT DOWNBEAT (33.55s): Pure Factory Tycoon Double-Exposure + Classic No Workers Harmed!
			"t0": 33.55, "t1": 41.20, "trans": 1.15, "trans_type": 2,
			"tex_a": TEX_06, "tex_b": TEX_06, "de": 0.0, "smear": 0.12,
			"sa0": 1.16, "sa1": 1.03, "oa0": Vector2(-0.02, 0.01), "oa1": Vector2(0.01, -0.01), "ra0": 0.9, "ra1": -0.4,
			"role": "",
			"main": "НИ ОДИН РАБОЧИЙ\nНЕ ПОСТРАДАЛ",
			"sub": "...физически. Морально — это другой вопрос",
			"align": "right", "on_light": false, "flash": 0.24
		},
		{
			# Exact bar (41.20s): Pure Antique Pocket Watch & Magnifying Glass + Classic 18+ Warning!
			"t0": 41.20, "t1": 48.90, "trans": 1.35, "trans_type": 0,
			"tex_a": TEX_07, "tex_b": TEX_07, "de": 0.0, "smear": 0.16,
			"sa0": 1.04, "sa1": 1.17, "oa0": Vector2(0.02, -0.01), "oa1": Vector2(-0.01, 0.01), "ra0": -1.1, "ra1": 0.7,
			"role": "18+",
			"main": "БУДЬТЕ ГОТОВЫ\nК ДУШЕВНОЙ ТРАВМЕ",
			"sub": "экзистенциальному кризису\nи переоценке жизненных ценностей",
			"align": "left", "on_light": false, "flash": 0.0
		},
		{
			# Exact bar (48.90s): Pure Midnight Foil Kebab Still Life
			"t0": 48.90, "t1": 56.55, "trans": 1.35, "trans_type": 3,
			"tex_a": TEX_05, "tex_b": TEX_05, "de": 0.0, "smear": 0.18,
			"sa0": 1.04, "sa1": 1.18, "oa0": Vector2(-0.02, 0.01), "oa1": Vector2(0.01, -0.01), "ra0": -0.8, "ra1": 0.6,
			"role": "СЦЕНАРИЙ НАПИСАН",
			"main": "ЖИЗНЬЮ И НЕХВАТКОЙ\nЗЛОТЫХ",
			"sub": "",
			"align": "left", "on_light": false, "flash": 0.0
		},

		# --- ACT III: CHORUS 2 FULL HOOK (56.55s - 79.45s) ---
		{
			# EXACT CHORUS 2 DROP (56.55s): Pure Officer Peaked Cap + Smoke + Red Map + Classic Coincidences!
			"t0": 56.55, "t1": 64.20, "trans": 0.90, "trans_type": 2,
			"tex_a": TEX_10, "tex_b": TEX_10, "de": 0.0, "smear": 0.12,
			"sa0": 1.16, "sa1": 1.03, "oa0": Vector2(-0.01, 0.01), "oa1": Vector2(0.02, -0.01), "ra0": 0.8, "ra1": -0.5,
			"role": "ВСЕ СОВПАДЕНИЯ С РЕАЛЬНЫМИ ЛЮДЬМИ",
			"main": "АБСОЛЮТНО\nНЕСЛУЧАЙНЫ",
			"sub": "они знают за что",
			"align": "left", "on_light": false, "flash": 0.34
		},
		{
			# Exact bar (64.20s): Pure Bunker Wiretap Reel & Warm Vacuum Tubes + Classic Godot Engine!
			"t0": 64.20, "t1": 71.85, "trans": 1.35, "trans_type": 0,
			"tex_a": TEX_11, "tex_b": TEX_11, "de": 0.0, "smear": 0.26,
			"sa0": 1.15, "sa1": 1.03, "oa0": Vector2(-0.02, -0.01), "oa1": Vector2(0.02, 0.01), "ra0": -0.7, "ra1": 0.5,
			"role": "СОЗДАНО НА ДВИЖКЕ",
			"main": "GODOT ENGINE",
			"sub": "потому что на Unity мы не потянули,\nа на Unreal даже не пытались",
			"align": "right", "on_light": false, "flash": 0.0
		},
		{
			# Exact bar (71.85s): Pure Smoldering Dossier & Red Twine
			"t0": 71.85, "t1": 79.45, "trans": 1.35, "trans_type": 3,
			"tex_a": TEX_18, "tex_b": TEX_18, "de": 0.0, "smear": 0.14,
			"sa0": 1.16, "sa1": 1.04, "oa0": Vector2(-0.01, 0.01), "oa1": Vector2(0.02, -0.01), "ra0": 0.7, "ra1": -0.5,
			"role": "ДЕЛО № 000",
			"main": "СОВЕРШЕННО\nСЕКРЕТНО",
			"sub": "архивная реконструкция событий",
			"align": "left", "on_light": false, "flash": 0.0
		},

		# --- ACT IV: BRIDGE BREAKDOWN (79.45s - 101.75s) ---
		{
			# EXACT BRIDGE DROP (79.45s): Pure Night Train Tracks & Crimson Taillight Streak
			"t0": 79.45, "t1": 87.10, "trans": 0.90, "trans_type": 2,
			"tex_a": TEX_12, "tex_b": TEX_12, "de": 0.0, "smear": 0.24,
			"sa0": 1.04, "sa1": 1.19, "oa0": Vector2(0.02, -0.01), "oa1": Vector2(-0.02, 0.02), "ra0": -0.6, "ra1": 0.9,
			"role": "МАРШРУТ ОПЕРАЦИИ",
			"main": "ВАРШАВА → ОБОЯНЬ",
			"sub": "ночной плацкарт • билет в один конец",
			"align": "upper_left", "on_light": false, "flash": 0.24
		},
		{
			# Exact bar (87.10s): Pure Wet Midnight Provincial Street (Jessica Jones rain!)
			"t0": 87.10, "t1": 94.45, "trans": 1.40, "trans_type": 1,
			"tex_a": TEX_13, "tex_b": TEX_13, "de": 0.0, "smear": 0.36,
			"sa0": 1.16, "sa1": 1.04, "oa0": Vector2(-0.02, 0.01), "oa1": Vector2(0.02, -0.01), "ra0": 0.7, "ra1": -0.5,
			"role": "МЕСТО ДЕЙСТВИЯ",
			"main": "ТИХИЙ ПРОВИНЦИАЛЬНЫЙ\nГОРОД",
			"sub": "где чужаков замечают сразу",
			"align": "right", "on_light": false, "flash": 0.0
		},
		{
			# Exact bar (94.45s): Live Rainy Double-Exposure (Tenement Rain + Orphanage Gates)
			"t0": 94.45, "t1": 101.75, "trans": 1.40, "trans_type": 3,
			"tex_a": TEX_17, "tex_b": TEX_15, "de": 0.44, "smear": 0.42,
			"sa0": 1.04, "sa1": 1.16, "oa0": Vector2(0.01, 0.01), "oa1": Vector2(-0.02, -0.01), "ra0": -0.6, "ra1": 0.5,
			"sb0": 1.18, "sb1": 1.04, "ob0": Vector2(-0.02, 0.0), "ob1": Vector2(0.02, 0.01), "rb0": 0.8, "rb1": -0.6,
			"role": "БЕЗ ИМЕНИ И ДОКУМЕНТОВ",
			"main": "ПРИЗРАК\nВ ЧУЖОЙ СТРАНЕ",
			"sub": "ошибки здесь не прощаются",
			"align": "left", "on_light": false, "flash": 0.0
		},

		# --- ACT V: FINAL CHORUS CLIMAX SYMPHONY (101.75s - 125.95s) ---
		{
			# EXACT FINAL CHORUS DROP (101.75s): BESPOKE REF-PAINTED DANILA & GENERAL JOHNNY WATERCOLOR MASTERPIECE!
			"t0": 101.75, "t1": 108.60, "trans": 0.85, "trans_type": 2,
			"tex_a": TEX_19, "tex_b": TEX_19, "de": 0.0, "smear": 0.05,
			"sa0": 1.03, "sa1": 1.12, "oa0": Vector2(0.0, 0.01), "oa1": Vector2(0.0, -0.01), "ra0": -0.3, "ra1": 0.3,
			"role": "КУРАТОР И ИСПОЛНИТЕЛЬ",
			"main": "НИКАКИХ\nГАРАНТИЙ",
			"sub": "каждый план рушится к третьему дню",
			"align": "center_high", "on_light": true, "flash": 0.36
		},
		{
			# Exact bar (108.60s): Live Counter-Parallax Double-Exposure (Crimson Threads + Warsaw Fingerprint!) + Classic Closing Line!
			"t0": 108.60, "t1": 115.40, "trans": 1.35, "trans_type": 0,
			"tex_a": TEX_09, "tex_b": TEX_01, "de": 0.56, "smear": 0.22,
			"sa0": 1.20, "sa1": 1.04, "oa0": Vector2(0.02, -0.01), "oa1": Vector2(-0.02, 0.01), "ra0": 1.0, "ra1": -0.7,
			"sb0": 1.04, "sb1": 1.24, "ob0": Vector2(-0.02, 0.01), "ob1": Vector2(0.02, -0.01), "rb0": -0.9, "rb1": 0.8,
			"role": "",
			"main": "ЕСЛИ ВАМ\nНЕ ПОНРАВИТСЯ ИГРА",
			"sub": "вы просто не поняли глубокий замысел автора —\nпопробуйте ещё раз",
			"align": "left", "on_light": false, "flash": 0.20
		},
		{
			# Exact bar (115.40s): Hand-Painted Danila Warsaw Tram Profile + Blazing Hearth Echo!
			"t0": 115.40, "t1": 121.20, "trans": 1.30, "trans_type": 3,
			"tex_a": TEX_03, "tex_b": TEX_08, "de": 0.28, "smear": 0.14,
			"sa0": 1.03, "sa1": 1.15, "oa0": Vector2(0.01, 0.0), "oa1": Vector2(-0.01, 0.0), "ra0": -0.5, "ra1": 0.4,
			"sb0": 1.18, "sb1": 1.04, "ob0": Vector2(-0.02, 0.01), "ob1": Vector2(0.02, -0.01), "rb0": 0.7, "rb1": -0.6,
			"role": "ОПЕРАЦИЯ НАЧАЛАСЬ",
			"main": "НАЗАД\nДОРОГИ НЕТ",
			"sub": "",
			"align": "left", "on_light": true, "flash": 0.18
		},
		{
			# Exact final surge (121.20s .. 125.95s): Counter-Parallax Climax into 0.53s Silence Breath!
			"t0": 121.20, "t1": 125.95, "trans": 1.15, "trans_type": 2,
			"tex_a": TEX_03, "tex_b": TEX_12, "de": 0.60, "smear": 0.34,
			"sa0": 1.04, "sa1": 1.24, "oa0": Vector2(0.0, 0.0), "oa1": Vector2(-0.02, -0.01), "ra0": -0.5, "ra1": 1.0,
			"sb0": 1.24, "sb1": 1.04, "ob0": Vector2(-0.02, 0.02), "ob1": Vector2(0.02, -0.01), "rb0": 1.2, "rb1": -0.9,
			"role": "", "main": "", "sub": "",
			"align": "none", "on_light": false, "flash": 0.24
		},
	]


# ============================================================
# UI CONSTRUCTION (Pure Clean 2.35:1 Prestige Cinema Frame)
# ============================================================

func _build_ui(vp: Vector2) -> void:
	var base := ColorRect.new()
	base.set_anchors_preset(PRESET_FULL_RECT)
	base.color = Color.BLACK
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	# 1. Dual-Slot GPU Stage Container
	_stage_pivot = Control.new()
	_stage_pivot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage_pivot)

	var slot_shader := Shader.new()
	slot_shader.code = SHADER_STAGE_SLOT
	for i in range(2):
		var rect := ColorRect.new()
		rect.set_anchors_preset(PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = slot_shader
		mat.set_shader_parameter("tex_char1", _dummy_transparent_tex)
		mat.set_shader_parameter("reveal", 1.0 if i == 0 else 0.0)
		rect.material = mat
		rect.visible = (i == 0)
		_stage_pivot.add_child(rect)
		_slot_rects.append(rect)
		_slot_mats.append(mat)

	# 2. Subtle 35mm Cinema Grain + Warm Anamorphic Leak + Vignette
	_cinema_grade = ColorRect.new()
	_cinema_grade.set_anchors_preset(PRESET_FULL_RECT)
	_cinema_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gsh := Shader.new()
	gsh.code = SHADER_CINEMA_FINISH
	_grade_mat = ShaderMaterial.new()
	_grade_mat.shader = gsh
	_cinema_grade.material = _grade_mat
	add_child(_cinema_grade)

	# 3. Prestige TV Minimal Asymmetric Editorial Credit Block
	_credit_wrap = Control.new()
	_credit_wrap.size = Vector2(_credit_block_w, 340)
	_credit_wrap.modulate.a = 0.0
	_credit_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_credit_wrap)

	_credit_rule = ColorRect.new()
	_credit_rule.position = Vector2(0, 0)
	_credit_rule.size = Vector2(52, 3)
	_credit_rule.color = COL_CRIMSON
	_credit_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credit_wrap.add_child(_credit_rule)

	_credit_role = Label.new()
	_credit_role.position = Vector2(0, 14)
	_credit_role.size = Vector2(_credit_block_w, 28)
	_credit_role.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(_credit_role, 16, COL_BRASS, 2, Color(0, 0, 0, 0.72))
	_credit_wrap.add_child(_credit_role)

	_credit_main = Label.new()
	_credit_main.position = Vector2(0, 44)
	_credit_main.size = Vector2(_credit_block_w, 170)
	_credit_main.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credit_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(_credit_main, 42, COL_CREAM, 3, Color(0, 0, 0, 0.80))
	_credit_wrap.add_child(_credit_main)

	_credit_sub = Label.new()
	_credit_sub.position = Vector2(0, 152)
	_credit_sub.size = Vector2(_credit_block_w, 96)
	_credit_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credit_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(_credit_sub, 19, Color(0.84, 0.80, 0.73, 0.92), 2, Color(0, 0, 0, 0.74))
	_credit_wrap.add_child(_credit_sub)

	# 4. Finale 6-Stab Luther Title Assembly (125.95s .. 131.65s)
	_build_finale_layer()

	# 5. Soft Impact Flash Layer
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(PRESET_FULL_RECT)
	_flash_rect.color = Color(1.0, 0.96, 0.88, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)

	# 6. Pure Matte Velvet 2.35:1 Prestige Cinema Bars
	_bar_top = ColorRect.new()
	_bar_top.set_anchors_preset(PRESET_TOP_WIDE)
	_bar_top.color = Color(0.018, 0.018, 0.024, 1.0)
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_top)

	_bar_bot = ColorRect.new()
	_bar_bot.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_bar_bot.color = Color(0.018, 0.018, 0.024, 1.0)
	_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_bot)

	# Discreet mouse-only skip whisper strictly centered inside bottom cinema bar
	_ghost_skip_btn = Button.new()
	_ghost_skip_btn.text = "ESC — пропустить"
	_ghost_skip_btn.flat = true
	_ghost_skip_btn.focus_mode = Control.FOCUS_NONE
	_ghost_skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_ghost_skip_btn.modulate.a = 0.0
	_ghost_skip_btn.visible = false
	_apply_font(_ghost_skip_btn, 13, Color(0.76, 0.73, 0.67, 0.90))
	_ghost_skip_btn.add_theme_color_override("font_hover_color", COL_CREAM)
	_ghost_skip_btn.pressed.connect(func():
		if has_node("/root/AudioManager"):
			AudioManager.play_event("ui_click")
		_trigger_skip()
	)
	_bar_bot.add_child(_ghost_skip_btn)

	# 7. Master Velvet Curtain
	_curtain = ColorRect.new()
	_curtain.set_anchors_preset(PRESET_FULL_RECT)
	_curtain.color = Color(0.0, 0.0, 0.0, 1.0)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)
	_open_tw = create_tween()
	_open_tw.tween_property(_curtain, "color:a", 0.0, 1.15).set_trans(Tween.TRANS_SINE)

	_layout_responsive(vp)


func _build_finale_layer() -> void:
	_finale_layer = Control.new()
	_finale_layer.set_anchors_preset(PRESET_FULL_RECT)
	_finale_layer.visible = false
	_finale_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_finale_layer)

	_fin_left_scrim = ColorRect.new()
	_fin_left_scrim.set_anchors_preset(PRESET_FULL_RECT)
	_fin_left_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scrim_sh := Shader.new()
	scrim_sh.code = """
shader_type canvas_item;
void fragment() {
	float left_fade = 1.0 - smoothstep(0.18, 0.56, UV.x);
	COLOR = vec4(0.022, 0.018, 0.026, left_fade * 0.86);
}
"""
	var scrim_mat := ShaderMaterial.new()
	scrim_mat.shader = scrim_sh
	_fin_left_scrim.material = scrim_mat
	_finale_layer.add_child(_fin_left_scrim)

	_fin_card_box = Control.new()
	_fin_card_box.size = Vector2(980, 410)
	_fin_card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finale_layer.add_child(_fin_card_box)

	_fin_word1 = Label.new()
	_fin_word1.text = "ПОЛЬСКИЙ"
	_fin_word1.position = Vector2(0, 0)
	_fin_word1.visible = false
	_apply_font(_fin_word1, 88, COL_CREAM, 4, Color(0, 0, 0, 0.88))
	_fin_card_box.add_child(_fin_word1)

	_fin_word2 = Label.new()
	_fin_word2.text = "АГЕНТ"
	_fin_word2.position = Vector2(0, 88)
	_fin_word2.visible = false
	_apply_font(_fin_word2, 108, COL_CRIMSON, 4, Color(0, 0, 0, 0.90))
	_fin_card_box.add_child(_fin_word2)

	_fin_word3 = Label.new()
	_fin_word3.text = "В РОССИИ"
	_fin_word3.position = Vector2(0, 198)
	_fin_word3.visible = false
	_apply_font(_fin_word3, 84, COL_CREAM, 4, Color(0, 0, 0, 0.88))
	_fin_card_box.add_child(_fin_word3)

	_fin_slash = ColorRect.new()
	_fin_slash.position = Vector2(0, 304)
	_fin_slash.size = Vector2(0, 5)
	_fin_slash.color = COL_CRIMSON
	_fin_slash.visible = false
	_fin_card_box.add_child(_fin_slash)

	_fin_sub = Label.new()
	_fin_sub.text = "история, которую вы не заслужили, но которую получите"
	_fin_sub.position = Vector2(2, 322)
	_fin_sub.size = Vector2(900, 40)
	_fin_sub.visible = false
	_apply_font(_fin_sub, 22, COL_CREAM, 3, Color(0, 0, 0, 0.85))
	_fin_card_box.add_child(_fin_sub)

	_fin_meta = Label.new()
	_fin_meta.text = "ДЕЛО № 000   //   ВАРШАВА — ОБОЯНЬ"
	_fin_meta.position = Vector2(2, 358)
	_fin_meta.size = Vector2(720, 30)
	_fin_meta.visible = false
	_apply_font(_fin_meta, 15, COL_BRASS, 2, Color(0, 0, 0, 0.80))
	_fin_card_box.add_child(_fin_meta)


func _layout_responsive(vp: Vector2) -> void:
	_last_vp = vp
	var bar_h := clampf(vp.y * 0.056, 48.0, 78.0)

	if _stage_pivot:
		_stage_pivot.position = Vector2(-20.0, -20.0)
		_stage_pivot.size = vp + Vector2(40.0, 40.0)
	for mat in _slot_mats:
		mat.set_shader_parameter("vp_size", vp + Vector2(40.0, 40.0))

	if _bar_top:
		_bar_top.offset_top = 0.0
		_bar_top.offset_bottom = bar_h
	if _bar_bot:
		_bar_bot.offset_top = -bar_h
		_bar_bot.offset_bottom = 0.0

	if _ghost_skip_btn:
		_ghost_skip_btn.set_anchors_preset(PRESET_CENTER_RIGHT)
		_ghost_skip_btn.offset_left = -204.0
		_ghost_skip_btn.offset_right = -28.0
		_ghost_skip_btn.offset_top = -14.0
		_ghost_skip_btn.offset_bottom = 14.0

	if _fin_card_box:
		var fx := clampf(vp.x * 0.062, 76.0, 168.0)
		_fin_card_box.position = Vector2(fx, vp.y * 0.5 - 196.0)

	if _active_cue_idx >= 0 and _active_cue_idx < _cues.size():
		_position_credit_for_cue(_cues[_active_cue_idx], vp)


# ============================================================
# MUSIC & INPUT
# ============================================================

func _start_music() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = AudioManager.BUS_MUSIC if has_node("/root/AudioManager") else "Master"
	_music_player.volume_db = -30.0
	add_child(_music_player)

	var stream: AudioStream = null
	if ResourceLoader.exists(INTRO_MUSIC_PATH):
		stream = load(INTRO_MUSIC_PATH)
	else:
		var d := DirAccess.open(INTRO_MUSIC_FOLDER)
		if d:
			d.list_dir_begin()
			var f := d.get_next()
			while f != "":
				var clean := f.replace(".import", "").replace(".remap", "")
				if not d.current_is_dir() and (clean.ends_with(".ogg") or clean.ends_with(".mp3") or clean.ends_with(".wav")):
					var fp := INTRO_MUSIC_FOLDER + "/" + clean
					if ResourceLoader.exists(fp):
						stream = load(fp)
						break
				f = d.get_next()

	if stream:
		_music_player.stream = stream
		_music_player.play()
		var tw := create_tween()
		tw.tween_property(_music_player, "volume_db", -5.5, 0.55).set_trans(Tween.TRANS_SINE)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = AudioManager.BUS_SFX if has_node("/root/AudioManager") else "Master"
	_sfx_player.volume_db = -5.0
	add_child(_sfx_player)


func _unhandled_input(event: InputEvent) -> void:
	if _finishing or _boot_time < 0.45:
		return
	if event is InputEventMouseMotion:
		var mp: Vector2 = event.position
		if _last_mouse_pos.x < -1000.0:
			_last_mouse_pos = mp
		elif mp.distance_to(_last_mouse_pos) > 16.0:
			_last_mouse_pos = mp
			_mouse_idle_timer = 1.8
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_trigger_skip()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_trigger_skip()
		elif event.keycode == KEY_RIGHT:
			get_viewport().set_input_as_handled()
			_jump_to_next_cue()


func _jump_to_next_cue() -> void:
	var target_t := 126.40
	for c in _cues:
		if float(c["t0"]) > _song_time + 0.35:
			target_t = float(c["t0"])
			break
	seek_to_time(target_t)


func seek_to_time(sec: float) -> void:
	_song_time = clampf(sec, 0.0, 131.2)
	_test_seek_offset = _song_time
	if _music_player and _music_player.stream:
		if _song_time < _music_player.stream.get_length() - 0.1:
			_music_player.play(_song_time)
	if sec > 1.2 and _curtain:
		if _open_tw and _open_tw.is_valid():
			_open_tw.kill()
		_curtain.color.a = 0.0
	_active_cue_idx = -1
	_out_cue_idx = -1
	_last_finale_stage = -1
	_trans_dur = 0.0
	_update_timeline(0.0)


func seek_mid_transition(cue_idx: int, progress: float) -> void:
	var clamped_idx := clampi(cue_idx, 1, _cues.size() - 1)
	var prev_idx := clamped_idx - 1
	var cue: Dictionary = _cues[clamped_idx]
	var tr: float = maxf(float(cue.get("trans", 1.3)), 0.7)
	_song_time = float(cue["t0"]) + tr * clampf(progress, 0.05, 0.95)
	_test_seek_offset = _song_time
	if _curtain:
		if _open_tw and _open_tw.is_valid():
			_open_tw.kill()
		_curtain.color.a = 0.0
	_last_finale_stage = -1
	_active_cue_idx = prev_idx
	_out_cue_idx = -1
	_configure_slot_static(_in_slot, _cues[prev_idx])
	_update_slot_motion(_in_slot, _cues[prev_idx], _song_time)
	_slot_mats[_in_slot].set_shader_parameter("reveal", 1.0)
	_slot_rects[_in_slot].visible = true
	_activate_cue(clamped_idx, true)
	_update_timeline(0.0)


func _trigger_skip() -> void:
	if _skip_requested or _finishing:
		return
	_skip_requested = true
	_finish()


# ============================================================
# FRAME-EXACT AUDIO-LOCKED DIRECTOR LOOP
# ============================================================

func _process(delta: float) -> void:
	if _finishing:
		return
	_boot_time += delta

	var vp := _get_vp()
	if vp != _last_vp:
		_layout_responsive(vp)

	if _ghost_skip_btn:
		if _mouse_idle_timer > 0.0:
			_mouse_idle_timer = maxf(0.0, _mouse_idle_timer - delta)
			_ghost_skip_btn.visible = true
			var target_a := clampf(_mouse_idle_timer / 0.55, 0.0, 1.0) * 0.42
			_ghost_skip_btn.modulate.a = lerpf(_ghost_skip_btn.modulate.a, target_a, clampf(delta * 8.0, 0.0, 1.0))
		else:
			_ghost_skip_btn.modulate.a = lerpf(_ghost_skip_btn.modulate.a, 0.0, clampf(delta * 6.0, 0.0, 1.0))
			if _ghost_skip_btn.modulate.a < 0.01:
				_ghost_skip_btn.modulate.a = 0.0
				_ghost_skip_btn.visible = false

	# Sync master clock strictly to AudioServer playback position
	if _test_seek_offset >= 0.0:
		_song_time += delta
		if _music_player and _music_player.playing:
			var ap := _music_player.get_playback_position() + AudioServer.get_time_since_last_mix()
			if absf(ap - _song_time) < 1.2:
				_song_time = maxf(_song_time, ap)
	elif _music_player and _music_player.playing:
		var ap := _music_player.get_playback_position() + AudioServer.get_time_since_last_mix()
		if ap > _song_time - 0.05:
			_song_time = ap
		else:
			_song_time += delta
	else:
		_song_time += delta

	# Beat-locked noir pulse (105 BPM exact phase after 10.68s beat drop!)
	var beat_pulse := 0.0
	var bass := 0.0
	if _song_time >= 10.65 and _song_time < 125.95:
		var bpm_phase := fmod(maxf(_song_time - 10.68, 0.0) * (105.0 / 60.0), 1.0)
		beat_pulse = pow(1.0 - bpm_phase, 4.5)
		if has_node("/root/AudioManager"):
			bass = AudioManager.get_bass_intensity() * 0.08 + beat_pulse * 0.04
		else:
			bass = beat_pulse * 0.045

	if _grade_mat:
		_grade_mat.set_shader_parameter("time_sec", _song_time)
		_grade_mat.set_shader_parameter("beat_flash", beat_pulse * 0.09)

	for mat in _slot_mats:
		mat.set_shader_parameter("time_sec", _song_time)
		mat.set_shader_parameter("bass_glow", bass)

	if _shake_amp > 0.1:
		_stage_pivot.position = Vector2(-20.0, -20.0) + Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
		_shake_amp = lerpf(_shake_amp, 0.0, clampf(delta * 13.0, 0.0, 1.0))
	else:
		_stage_pivot.position = Vector2(-20.0, -20.0)
		_shake_amp = 0.0

	_update_timeline(delta)


func _update_timeline(_delta: float) -> void:
	if _song_time >= 125.95:
		_update_finale()
		return

	var idx := _cues.size() - 1
	for i in range(_cues.size()):
		if _song_time < float(_cues[i]["t1"]):
			idx = i
			break

	if idx != _active_cue_idx:
		_activate_cue(idx, _active_cue_idx >= 0)

	var cue: Dictionary = _cues[idx]
	_update_slot_motion(_in_slot, cue, _song_time)

	var end_fade := 0.0
	if idx == _cues.size() - 1 and _song_time > 125.42:
		end_fade = clampf((_song_time - 125.42) / 0.50, 0.0, 1.0)
	_slot_mats[_in_slot].set_shader_parameter("fade_black", end_fade)

	# Silky Gridless Dual-Slot Noir Transition!
	if _out_cue_idx >= 0 and _trans_dur > 0.05:
		var elapsed := _song_time - _trans_start_t
		if elapsed < _trans_dur:
			var p := clampf(elapsed / _trans_dur, 0.0, 1.0)
			var ep := p * p * p * (p * (p * 6.0 - 15.0) + 10.0)
			_slot_mats[_in_slot].set_shader_parameter("reveal", ep)
			_slot_mats[_out_slot].set_shader_parameter("reveal", 1.0)
			_slot_rects[_out_slot].visible = true
			_update_slot_motion(_out_slot, _cues[_out_cue_idx], _song_time)
		else:
			_slot_mats[_in_slot].set_shader_parameter("reveal", 1.0)
			_slot_rects[_out_slot].visible = false
			_out_cue_idx = -1
			_trans_dur = 0.0
	else:
		_slot_mats[_in_slot].set_shader_parameter("reveal", 1.0)
		_slot_rects[_out_slot].visible = false

	# Smooth editorial credit fade & subtle drift locked to _song_time
	if _credit_has_text:
		_credit_wrap.visible = true
		var t0: float = float(cue["t0"])
		var t1: float = float(cue["t1"])
		var u := clampf((_song_time - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0)
		var elapsed_in := _song_time - t0
		var time_left := t1 - _song_time
		var fade_in_a := clampf((elapsed_in - 0.42) / 0.72, 0.0, 1.0)
		var fade_out_a := clampf((time_left - 0.16) / 0.68, 0.0, 1.0)
		fade_in_a = fade_in_a * fade_in_a * (3.0 - 2.0 * fade_in_a)
		fade_out_a = fade_out_a * fade_out_a * (3.0 - 2.0 * fade_out_a)
		_credit_wrap.modulate.a = minf(fade_in_a, fade_out_a)
		_credit_wrap.position.x = _credit_base_pos.x + _credit_drift_x * u
	else:
		_credit_wrap.visible = false
		_credit_wrap.modulate.a = 0.0


func _activate_cue(idx: int, allow_transition: bool) -> void:
	var prev_idx := _active_cue_idx
	_active_cue_idx = idx
	_finale_layer.visible = false

	var cue: Dictionary = _cues[idx]
	var tr_dur: float = float(cue.get("trans", 1.3))
	var tr_type: int = int(cue.get("trans_type", 0))

	if allow_transition and prev_idx >= 0 and tr_dur > 0.05:
		_out_cue_idx = prev_idx
		_out_slot = _in_slot
		_in_slot = 1 - _in_slot
		_trans_start_t = float(cue["t0"])
		_trans_dur = tr_dur

		_stage_pivot.move_child(_slot_rects[_in_slot], _stage_pivot.get_child_count() - 1)
		_configure_slot_static(_in_slot, cue)
		_slot_mats[_in_slot].set_shader_parameter("trans_type", tr_type)
		_update_slot_motion(_in_slot, cue, _song_time)
		_slot_mats[_in_slot].set_shader_parameter("reveal", 0.0)
		_slot_rects[_in_slot].visible = true
		_slot_mats[_out_slot].set_shader_parameter("reveal", 1.0)
		_slot_rects[_out_slot].visible = true
	else:
		_out_cue_idx = -1
		_trans_dur = 0.0
		_configure_slot_static(_in_slot, cue)
		_slot_mats[_in_slot].set_shader_parameter("trans_type", tr_type)
		_update_slot_motion(_in_slot, cue, _song_time)
		_slot_mats[_in_slot].set_shader_parameter("reveal", 1.0)
		_slot_rects[_in_slot].visible = true
		_slot_rects[_out_slot].visible = false

	var fl: float = float(cue.get("flash", 0.0))
	if fl > 0.05 and allow_transition:
		_trigger_flash(fl * 0.80, 0.28, Color(1.0, 0.92, 0.82))
		_shake_amp = maxf(_shake_amp, fl * 12.0)

	_show_credit(cue)


func _configure_slot_static(slot: int, cue: Dictionary) -> void:
	var mat: ShaderMaterial = _slot_mats[slot]
	var tex_a: Texture2D = _textures.get(str(cue.get("tex_a", TEX_01)), null)
	var tex_b: Texture2D = _textures.get(str(cue.get("tex_b", cue.get("tex_a", TEX_01))), tex_a)

	if tex_a:
		mat.set_shader_parameter("tex_base", tex_a)
	if tex_b:
		mat.set_shader_parameter("tex_de", tex_b)

	mat.set_shader_parameter("de_amt", float(cue.get("de", 0.0)))
	mat.set_shader_parameter("smear_amt", float(cue.get("smear", 0.1)))
	mat.set_shader_parameter("fade_black", 0.0)
	mat.set_shader_parameter("tint_amt", 0.0)
	mat.set_shader_parameter("luther_finale", 0.0)

	var c1_path := str(cue.get("char1", ""))
	if not c1_path.is_empty() and _textures.has(c1_path):
		var c1_fill: Texture2D = _textures.get(str(cue.get("char1_fill", cue.get("tex_b", TEX_01))), tex_a)
		mat.set_shader_parameter("tex_char1", _textures[c1_path])
		mat.set_shader_parameter("tex_char1_fill", c1_fill if c1_fill else tex_a)
		mat.set_shader_parameter("char1_strength", float(cue.get("char1_str", 0.95)))
		mat.set_shader_parameter("char1_style", float(cue.get("char1_style", 0.0)))
		mat.set_shader_parameter("char1_flip", float(cue.get("char1_flip", 0.0)))
	else:
		mat.set_shader_parameter("tex_char1", _dummy_transparent_tex)
		mat.set_shader_parameter("char1_strength", 0.0)


func _update_slot_motion(slot: int, cue: Dictionary, t_sec: float) -> void:
	var mat: ShaderMaterial = _slot_mats[slot]
	var t0: float = float(cue["t0"])
	var t1: float = float(cue["t1"])
	var u := clampf((t_sec - t0) / maxf(t1 - t0, 0.01), 0.0, 1.25)

	var sa := lerpf(float(cue["sa0"]), float(cue["sa1"]), u)
	var oa: Vector2 = (cue["oa0"] as Vector2).lerp(cue["oa1"] as Vector2, u)
	var ra := lerpf(float(cue["ra0"]), float(cue["ra1"]), u)
	mat.set_shader_parameter("scale_a", maxf(sa, 1.01))
	mat.set_shader_parameter("offset_a", oa)
	mat.set_shader_parameter("rot_a", ra)

	var sb := lerpf(float(cue.get("sb0", 1.14)), float(cue.get("sb1", 1.04)), u)
	var ob: Vector2 = (cue.get("ob0", Vector2.ZERO) as Vector2).lerp(cue.get("ob1", Vector2.ZERO) as Vector2, u)
	var rb := lerpf(float(cue.get("rb0", 0.5)), float(cue.get("rb1", -0.5)), u)
	mat.set_shader_parameter("scale_b", maxf(sb, 1.01))
	mat.set_shader_parameter("offset_b", ob)
	mat.set_shader_parameter("rot_b", rb)

	if cue.has("char1"):
		var p1: Vector2 = (cue.get("char1_pos0", Vector2(0.73, 0.61)) as Vector2).lerp(cue.get("char1_pos1", Vector2(0.70, 0.58)) as Vector2, u)
		var h1 := lerpf(float(cue.get("char1_h0", 1.00)), float(cue.get("char1_h1", 1.07)), u)
		mat.set_shader_parameter("char1_pos", p1)
		mat.set_shader_parameter("char1_height", h1)


func _show_credit(cue: Dictionary) -> void:
	var align_mode := str(cue.get("align", "none"))
	var main_txt := str(cue.get("main", ""))
	if align_mode == "none" or main_txt.is_empty():
		_credit_has_text = false
		_credit_wrap.visible = false
		_credit_wrap.modulate.a = 0.0
		return

	_credit_has_text = true
	_credit_wrap.visible = true

	var on_light := bool(cue.get("on_light", false))
	var role_col := COL_CRIMSON if on_light else COL_BRASS
	var main_col := COL_INK if on_light else COL_CREAM
	var sub_col := Color(0.22, 0.19, 0.16, 0.94) if on_light else Color(0.86, 0.82, 0.74, 0.92)
	var out_px := 0 if on_light else 3

	var role_txt := str(cue.get("role", ""))
	var sub_txt := str(cue.get("sub", ""))
	_credit_rule.color = COL_CRIMSON
	_credit_role.text = role_txt
	_credit_role.visible = not role_txt.is_empty()
	_credit_main.text = main_txt
	_credit_sub.text = sub_txt
	_credit_sub.visible = not sub_txt.is_empty()

	var main_size := 34 if align_mode == "center_high" else (38 if main_txt.length() > 26 else 44)
	_apply_font(_credit_role, 15 if align_mode == "center_high" else 16, role_col, 0 if on_light else 2, Color(0, 0, 0, 0.76))
	_apply_font(_credit_main, main_size, main_col, out_px, Color(0, 0, 0, 0.84))
	_apply_font(_credit_sub, 18 if align_mode == "center_high" else 19, sub_col, 0 if on_light else 2, Color(0, 0, 0, 0.78))

	var main_y := 16.0 if role_txt.is_empty() else 44.0
	_credit_main.position.y = main_y
	var line_count := main_txt.count("\n") + 1
	var line_h := 43.0 if main_size <= 34 else (48.0 if main_size <= 38 else 54.0)
	_credit_sub.position.y = main_y + float(line_count) * line_h + 10.0

	_position_credit_for_cue(cue, _get_vp())
	_credit_wrap.modulate.a = 0.0


func _position_credit_for_cue(cue: Dictionary, vp: Vector2) -> void:
	var align_mode := str(cue.get("align", "left"))
	var margin_x := clampf(vp.x * 0.06, 76.0, 168.0)
	var bar_h := clampf(vp.y * 0.056, 48.0, 78.0)
	var bw := minf(520.0 if align_mode == "center_high" else _credit_block_w, vp.x * 0.48)
	_credit_wrap.size.x = bw
	_credit_role.size.x = bw
	_credit_main.size.x = bw
	_credit_sub.size.x = bw

	var base_pos := Vector2(margin_x, vp.y * 0.39)
	var h_align := HORIZONTAL_ALIGNMENT_LEFT
	var drift_x := 20.0

	match align_mode:
		"right":
			base_pos = Vector2(vp.x - margin_x - bw, vp.y * 0.39)
			h_align = HORIZONTAL_ALIGNMENT_RIGHT
			drift_x = -20.0
		"upper_left":
			base_pos = Vector2(margin_x, bar_h + vp.y * 0.085)
			h_align = HORIZONTAL_ALIGNMENT_LEFT
			drift_x = 20.0
		"lower_left":
			base_pos = Vector2(margin_x, vp.y - bar_h - 270.0)
			h_align = HORIZONTAL_ALIGNMENT_LEFT
			drift_x = 20.0
		"center_high":
			base_pos = Vector2((vp.x - bw) * 0.5, bar_h + vp.y * 0.075)
			h_align = HORIZONTAL_ALIGNMENT_CENTER
			drift_x = 0.0
		_:
			base_pos = Vector2(margin_x, vp.y * 0.39)
			h_align = HORIZONTAL_ALIGNMENT_LEFT
			drift_x = 20.0

	_credit_role.horizontal_alignment = h_align
	_credit_main.horizontal_alignment = h_align
	_credit_sub.horizontal_alignment = h_align
	if h_align == HORIZONTAL_ALIGNMENT_RIGHT:
		_credit_rule.position.x = bw - 52.0
	elif h_align == HORIZONTAL_ALIGNMENT_CENTER:
		_credit_rule.position.x = (bw - 52.0) * 0.5
	else:
		_credit_rule.position.x = 0.0

	_credit_base_pos = base_pos
	_credit_drift_x = drift_x
	_credit_wrap.position = base_pos


# ============================================================
# ACT VI: THE 6 STACCATO FINALE STABS -> SPOTLESS BBC LUTHER DARKROOM FINALE!
# ============================================================

func _update_finale() -> void:
	_credit_has_text = false
	_credit_wrap.visible = false
	_credit_wrap.modulate.a = 0.0
	_slot_rects[_out_slot].visible = false
	_out_cue_idx = -1
	_trans_dur = 0.0

	var mat: ShaderMaterial = _slot_mats[_in_slot]
	_slot_rects[_in_slot].visible = true
	mat.set_shader_parameter("reveal", 1.0)
	mat.set_shader_parameter("de_amt", 0.0)

	var stage := 0
	if _song_time >= 131.65:
		_finish()
		return
	elif _song_time >= 129.22:
		stage = 6
	elif _song_time >= 128.48:
		stage = 5
	elif _song_time >= 128.22:
		stage = 4
	elif _song_time >= 127.72:
		stage = 3
	elif _song_time >= 127.10:
		stage = 2
	elif _song_time >= 126.48:
		stage = 1
	else:
		stage = 0

	if stage == 6:
		var u := clampf((_song_time - 129.22) / 2.40, 0.0, 1.0)
		mat.set_shader_parameter("scale_a", lerpf(1.12, 1.04, u))
		mat.set_shader_parameter("char1_height", lerpf(1.06, 1.13, u))
		mat.set_shader_parameter("char1_pos", Vector2(lerpf(0.75, 0.73, u), 0.62))

	if stage == _last_finale_stage:
		return
	_last_finale_stage = stage

	match stage:
		0:
			_finale_layer.visible = false
			mat.set_shader_parameter("fade_black", 1.0)
			mat.set_shader_parameter("luther_finale", 0.0)
			mat.set_shader_parameter("char1_strength", 0.0)
		1:
			_finale_layer.visible = true
			mat.set_shader_parameter("fade_black", 0.34)
			mat.set_shader_parameter("luther_finale", 0.0)
			mat.set_shader_parameter("tex_base", _textures.get(TEX_01))
			mat.set_shader_parameter("scale_a", 1.16)
			mat.set_shader_parameter("offset_a", Vector2.ZERO)
			mat.set_shader_parameter("rot_a", 0.0)
			mat.set_shader_parameter("tint_col", Vector3(0.78, 0.12, 0.16))
			mat.set_shader_parameter("tint_amt", 0.52)
			mat.set_shader_parameter("char1_strength", 0.0)
			_fin_word1.visible = true
			_fin_word2.visible = false
			_fin_word3.visible = false
			_fin_slash.visible = false
			_fin_sub.visible = false
			_fin_meta.visible = false
			_trigger_flash(0.45, 0.18, Color(1.0, 0.25, 0.25))
			_shake_amp = 14.0
		2:
			_finale_layer.visible = true
			mat.set_shader_parameter("fade_black", 0.24)
			mat.set_shader_parameter("tex_base", _textures.get(TEX_04))
			mat.set_shader_parameter("scale_a", 1.14)
			mat.set_shader_parameter("tint_amt", 0.42)
			_fin_word1.visible = true
			_fin_word2.visible = true
			_trigger_flash(0.45, 0.18, Color(1.0, 0.94, 0.84))
			_shake_amp = 16.0
		3:
			_finale_layer.visible = true
			mat.set_shader_parameter("fade_black", 0.18)
			mat.set_shader_parameter("tex_base", _textures.get(TEX_12))
			mat.set_shader_parameter("scale_a", 1.13)
			mat.set_shader_parameter("tint_amt", 0.34)
			_fin_word1.visible = true
			_fin_word2.visible = true
			_fin_word3.visible = true
			_trigger_flash(0.50, 0.20, Color(1.0, 0.28, 0.24))
			_shake_amp = 18.0
		4:
			_finale_layer.visible = true
			_fin_word1.visible = true
			_fin_word2.visible = true
			_fin_word3.visible = true
			_fin_slash.visible = true
			_fin_slash.size.x = 0.0
			var stw := create_tween()
			stw.tween_property(_fin_slash, "size:x", 680.0, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_shake_amp = 12.0
		5:
			_finale_layer.visible = true
			_fin_word1.visible = true
			_fin_word2.visible = true
			_fin_word3.visible = true
			_fin_slash.visible = true
			_fin_slash.size.x = 680.0
			_fin_sub.visible = true
			_fin_meta.visible = true
			_shake_amp = 10.0
		6:
			# SPOTLESS BBC LUTHER DARKROOM FINALE (ZERO square artifacts, ZERO white sleeve patches!)
			_finale_layer.visible = true
			mat.set_shader_parameter("fade_black", 0.0)
			mat.set_shader_parameter("tex_base", _textures.get(TEX_09))
			mat.set_shader_parameter("scale_a", 1.12)
			mat.set_shader_parameter("offset_a", Vector2(-0.02, 0.0))
			mat.set_shader_parameter("rot_a", 0.0)
			mat.set_shader_parameter("smear_amt", 0.10)
			mat.set_shader_parameter("tint_amt", 0.0)
			mat.set_shader_parameter("luther_finale", 1.0)
			if _textures.has(CHR_DANILA_CASUAL):
				mat.set_shader_parameter("tex_char1", _textures[CHR_DANILA_CASUAL])
				mat.set_shader_parameter("tex_char1_fill", _textures.get(TEX_04))
				mat.set_shader_parameter("char1_strength", 0.98)
				mat.set_shader_parameter("char1_style", 1.0)
				mat.set_shader_parameter("char1_pos", Vector2(0.75, 0.62))
				mat.set_shader_parameter("char1_height", 1.06)
				mat.set_shader_parameter("char1_flip", 0.0)
			_fin_word1.visible = true
			_fin_word2.visible = true
			_fin_word3.visible = true
			_fin_slash.visible = true
			_fin_slash.size.x = 680.0
			_fin_sub.visible = true
			_fin_meta.visible = true
			_trigger_flash(0.72, 0.34, Color(1.0, 0.96, 0.88))
			_shake_amp = 20.0


func _trigger_flash(peak: float, decay_s: float, col: Color) -> void:
	_flash_rect.color = Color(col.r, col.g, col.b, peak)
	var tw := create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, decay_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _finish() -> void:
	if _finishing:
		return
	_finishing = true

	var fade_s := 0.28 if _skip_requested else 0.95
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_curtain, "color:a", 1.0, fade_s).set_trans(Tween.TRANS_SINE)
	if _ghost_skip_btn:
		tw.tween_property(_ghost_skip_btn, "modulate:a", 0.0, 0.15)
	if _music_player and _music_player.playing:
		tw.tween_property(_music_player, "volume_db", -60.0, fade_s)
	await tw.finished

	if _music_player:
		_music_player.stop()
	splash_finished.emit()
	queue_free()
