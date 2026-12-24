class_name PlacePic
extends ColorRect
## BUILD 2026-12-20t (Jesse: "Improve anything and everything that looks cheesy"): a picture of
## a sculpted place (art/ui/places, made by tools/blender/menu_art) filling a box of any shape:
## it covers the box, cut where `focus` says, with round corners, darker where words stand on
## it, its fires breathing a little. The MODES cards and the Crypt Race's hall.

static var _shader: Shader
var _mat := ShaderMaterial.new()
var _tex: Texture2D


## `pic`: the file's name; `focus`: which part stays when the box is another shape (0..1 each
## way); `corner`: the corners' radius; `words`: how dark the lower left gets, for words on it.
func _init(pic: String, focus := Vector2(0.5, 0.5), corner := 12.0, words := 0.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	_mat.shader = _shader
	material = _mat
	var path := "res://art/ui/places/%s.webp" % pic
	if ResourceLoader.exists(path):
		_tex = load(path)
		_mat.set_shader_parameter("pic", _tex)
		_mat.set_shader_parameter("shape", float(_tex.get_width()) / _tex.get_height())
	_mat.set_shader_parameter("focus", focus)
	_mat.set_shader_parameter("corner", corner)
	_mat.set_shader_parameter("words", words)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	_mat.set_shader_parameter("size", size)


## Where point `p` of the picture (0..1 each way) stands in this box, and how many points of
## the box the picture's whole width takes.
func spot(p: Vector2) -> Vector2:
	var k := shape()
	var f: Vector2 = _mat.get_shader_parameter("focus")
	return (p * k - f * (k - size))


func shape() -> Vector2:
	var a := float(_tex.get_width()) / _tex.get_height() if _tex else 1.0
	return Vector2(size.x, size.x / a) if size.x / maxf(1.0, size.y) > a else Vector2(size.y * a, size.y)


const CODE := """
shader_type canvas_item;
uniform sampler2D pic : filter_linear_mipmap;
uniform vec2 size = vec2(100.0);
uniform vec2 focus = vec2(0.5);
uniform float shape = 1.0;
uniform float corner = 12.0;
uniform float words = 0.0;
void fragment() {
	float box = size.x / max(size.y, 1.0);
	vec2 span = box > shape ? vec2(1.0, shape / box) : vec2(box / shape, 1.0);
	vec3 c = texture(pic, focus * (1.0 - span) + UV * span).rgb;
	float hot = smoothstep(0.55, 0.95, c.r) * smoothstep(0.05, 0.35, c.r - c.b);
	c *= 1.0 + hot * (0.10 * sin(TIME * 7.3 + UV.x * 9.0) + 0.06 * sin(TIME * 17.1 + UV.x * 31.0));
	float w = words * smoothstep(0.98, 0.18, UV.x) * smoothstep(-0.10, 0.62, UV.y);
	c = mix(c, vec3(0.035, 0.022, 0.05), clamp(w, 0.0, 0.93));
	vec2 q = abs(UV * size - size * 0.5) - size * 0.5 + corner;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
	float edge = smoothstep(0.0, -min(size.y * 0.16, 26.0), d);
	COLOR = vec4(c * mix(0.62, 1.0, edge), COLOR.a * smoothstep(0.6, -0.6, d));
}
"""
