shader_type canvas_item;
// 14.8.4 (wlasciciel 10.12): chod smoka i jednorozcow z jednego obrazka.
// Dolna czesc obrazka (nogi) wychyla sie wahadlowo; faza zalezy od x, wiec
// sasiednie nogi ida na zmiane - jak krok konia albo jaszczurki.
uniform float phase = 0.0;
uniform float amp = 0.0;
uniform float leg_line = 0.6;
uniform float freq = 20.0;

void fragment() {
	vec2 uv = UV;
	if (uv.y > leg_line) {
		float k = (uv.y - leg_line) / (1.0 - leg_line);
		uv.x -= sin(phase + uv.x * freq) * amp * k;
	}
	COLOR = texture(TEXTURE, uv);
}
