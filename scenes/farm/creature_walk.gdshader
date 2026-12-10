shader_type canvas_item;
// 14.8.5 (wlasciciel 10.12): chod smoka i jednorozcow z jednego obrazka.
// Nogi to SZTYWNE kawalki: dwa pasy (przednie i tylne nogi) obracaja sie
// wokol "biodra" na linii brzucha, na zmiane. Ksztalt i rozmiar nog sie nie
// zmienia (14.8.4 wyginal je falowo - wygladaly jak z wody).
uniform float angle = 0.0;          // aktualny kat (radiany), przednie +, tylne -
uniform float leg_line = 0.63;      // gdzie zaczynaja sie nogi (czesc wysokosci)
uniform float joint = 0.06;         // pas pod linia, ktory zostaje (staw)
uniform vec2 front = vec2(0.2, 0.42);  // pas przednich nog (x od, do)
uniform vec2 hind = vec2(0.53, 0.73);  // pas tylnych nog
uniform float aspect = 1.0;         // szerokosc / wysokosc obrazka

bool in_band(vec2 uv, vec2 band) {
	return uv.y > leg_line && uv.x >= band.x && uv.x <= band.y;
}

vec4 rotated(vec2 uv, vec2 band, float th, sampler2D tex) {
	vec2 pivot = vec2((band.x + band.y) * 0.5, leg_line);
	vec2 d = (uv - pivot) * vec2(aspect, 1.0);
	float c = cos(-th);
	float s = sin(-th);
	vec2 r = vec2(c * d.x - s * d.y, s * d.x + c * d.y) / vec2(aspect, 1.0) + pivot;
	if (r.x < 0.0 || r.x > 1.0 || r.y < 0.0 || r.y > 1.0 || !in_band(r, band)) {
		return vec4(0.0);
	}
	return texture(tex, r);
}

void fragment() {
	vec4 orig = texture(TEXTURE, UV);
	vec4 col = orig;
	if (in_band(UV, front) || in_band(UV, hind)) {
		col = UV.y < leg_line + joint ? orig : vec4(0.0);
	}
	vec4 a = rotated(UV, front, angle, TEXTURE);
	vec4 b = rotated(UV, hind, -angle, TEXTURE);
	vec4 leg = a.a >= b.a ? a : b;
	if (leg.a > 0.04) {
		col = leg;
	}
	COLOR = col;
}
