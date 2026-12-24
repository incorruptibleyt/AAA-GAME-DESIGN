class_name RevealStage
extends ColorRect
## BUILD 2026-12-20t (Jesse: "Improve anything and everything that looks cheesy"): the place a
## new Relic or a Final Form is shown in. It was a flat striped sunburst; now it is a dark niche
## of the crypt, a real stone wall lit from behind the prize, soft light falling from above and
## fanning out behind it, dust and sparks hanging in the air.

var col := Color.WHITE:
	set(v):
		col = v
		_mat.set_shader_parameter("col", Vector3(v.r, v.g, v.b))
## 0 = only a glimmer round the shape, 1 = the light is out.
var rise := 0.0:
	set(v):
		rise = v
		_mat.set_shader_parameter("rise", v)
var _mat: ShaderMaterial
var _worn := false   # its wall is on
var _up := 1.0       # how far the wall has come up out of the dark
static var _shader: Shader


func _init(corner := 0.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	material = _mat
	_mat.set_shader_parameter("corner", corner)


## The prize's middle is at `mid`, about `r` from there to its edge.
func place(mid: Vector2, r: float) -> void:
	if size.x < 2.0:
		return
	_mat.set_shader_parameter("size", size)
	_mat.set_shader_parameter("mid", mid)
	_mat.set_shader_parameter("reach", r)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:   # (the wall's pictures are held only while it shows)
		_up = 1.0
		if is_visible_in_tree():
			_wear()
		else:
			_mat.set_shader_parameter("wall_c", null)
			_mat.set_shader_parameter("wall_n", null)


## The wall behind the prize; one still on its way from storage comes up a moment later.
func _wear() -> void:
	var pair := MenuBackdrop.place_wall("crypt")
	_worn = not pair.is_empty()
	if _worn:
		_mat.set_shader_parameter("wall_c", pair[0])
		_mat.set_shader_parameter("wall_n", pair[1])
	else:
		_up = 0.0
	_mat.set_shader_parameter("up", _up)
	set_process(_up < 1.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		set_process(false)
	elif not _worn:
		_wear()
	else:
		_up = minf(1.0, _up + delta / 0.22)
		_mat.set_shader_parameter("up", _up)
		set_process(_up < 1.0)


const CODE := """
shader_type canvas_item;
uniform sampler2D wall_c : repeat_enable, filter_linear_mipmap;
uniform sampler2D wall_n : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform vec2 size = vec2(540.0, 1200.0);
uniform vec2 mid = vec2(270.0, 400.0);
uniform float reach = 200.0;
uniform vec3 col = vec3(1.0, 0.8, 0.5);
uniform float rise = 1.0;
uniform float up = 1.0;       // 0: the wall's picture is not here yet
uniform float corner = 0.0;   // round corners, for a tile

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float vn(float x) { float i = floor(x); float f = fract(x); return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f)); }
// noise round a circle that meets itself
float ringn(float a, float n, float s) { float x = a * n; float i = floor(x); float f = fract(x); return mix(h1(mod(i, n) + s), h1(mod(i + 1.0, n) + s), f * f * (3.0 - 2.0 * f)); }

void fragment() {
	vec2 p = UV * size;
	vec2 d = p - mid;
	float r = length(d) / reach;
	vec3 warm = mix(col, vec3(1.0, 0.86, 0.66), 0.35);
	// the wall behind, lit from the prize
	vec3 c = texture(wall_c, p / 620.0).rgb * up;
	vec3 m = texture(wall_n, p / 620.0).rgb;
	vec2 nn = m.xy * 2.0 - 1.0;
	vec3 n = vec3(nn, sqrt(max(1.0 - dot(nn, nn), 0.0)));
	vec3 l = normalize(vec3(-d, reach * 0.55));
	float fall = 1.0 / (1.0 + r * r * 1.5);
	float lit = max(dot(n, l), 0.0) * fall * fall * 1.5 * rise + 0.035;
	vec3 o = c * lit * warm;
	// a wide soft glow, closer in brighter
	o += col * (0.30 * exp(-r * r * 1.1) + 0.10 * exp(-r * 0.9)) * (0.25 + 0.75 * rise);
	// light fanning out behind it: many soft beams of every width, slowly changing
	float a = atan(d.y, d.x) / 6.2831853 + 0.5;
	float beams = ringn(a, 9.0, 3.0) * 0.5 + ringn(fract(a + TIME * 0.006), 23.0, 40.0) * 0.3 + ringn(fract(a - TIME * 0.009), 47.0, 90.0) * 0.2;
	beams = smoothstep(0.42, 0.85, beams);
	o += warm * beams * 0.34 * rise * smoothstep(0.15, 0.7, r) * exp(-max(r - 0.5, 0.0) * 0.85);
	// a shaft from above
	float w = reach * (0.35 + 0.55 * clamp(p.y / max(mid.y, 1.0), 0.0, 1.4));
	float sx = (p.x - mid.x) / w;
	float shaft = exp(-sx * sx * 1.7) * (0.75 + 0.5 * vn(sx * 5.0 + 7.0)) * clamp(1.0 - (p.y - mid.y) / (reach * 1.5), 0.0, 1.0);
	o += warm * shaft * 0.13 * rise;
	// dust in the light
	vec2 g = p / 46.0 + vec2(sin(TIME * 0.21) * 0.4, TIME * 0.16);
	vec2 id = floor(g);
	float k = h1(id.x * 3.7 + id.y * 71.3);
	vec2 q = fract(g) - vec2(0.5 + 0.34 * sin(TIME * 0.7 + k * 40.0), 0.5 + 0.34 * cos(TIME * 0.5 + k * 70.0));
	o += warm * smoothstep(0.075 * (0.4 + k), 0.0, length(q)) * step(0.45, k) * (0.4 + 0.6 * sin(TIME * 1.7 + k * 90.0)) * exp(-r * 0.55) * 0.85 * rise;
	// the corners fall away
	vec2 v = (UV - vec2(0.5, 0.45)) * vec2(1.1, 0.95);
	o *= 1.0 - 0.75 * smoothstep(0.25, 0.75, length(v));
	vec2 e = abs(p - size * 0.5) - size * 0.5 + corner;
	float cut = corner > 0.0 ? smoothstep(0.6, -0.6, length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - corner) : 1.0;
	COLOR = vec4(o, cut);
}
"""
