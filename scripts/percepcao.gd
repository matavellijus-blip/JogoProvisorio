class_name Percepcao
extends ColorRect
## O que Sebastião consegue perceber: as pálpebras que se abrem e se fecham, e a vista embaçada.

const SOMBREADOR := "
shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float abertura = 0.0;
uniform float embaco = 1.0;
void fragment() {
	vec2 meio = SCREEN_UV - 0.5;
	vec3 cor = vec3(0.0);
	float lod = embaco * 4.0;
	for (int i = 0; i < 6; i++) {
		float volta = float(i) * 1.0472;
		cor += textureLod(tela, SCREEN_UV + vec2(cos(volta), sin(volta)) * embaco * 0.014, lod).rgb / 6.0;
	}
	float palpebra = abertura * (0.78 - meio.x * meio.x * 0.9);
	float dentro = smoothstep(0.0, 0.16, palpebra - abs(meio.y));
	COLOR = vec4(mix(vec3(0.0), cor, abertura >= 1.0 ? 1.0 : dentro), 1.0);
}
"

var abertura := 0.0:
	set(valor):
		abertura = valor
		_atualizar()
var embaco := 1.0:
	set(valor):
		embaco = valor
		_atualizar()

var _material := ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sombreador := Shader.new()
	sombreador.code = SOMBREADOR
	_material.shader = sombreador
	material = _material
	_atualizar()


func _atualizar() -> void:
	_material.set_shader_parameter("abertura", abertura)
	_material.set_shader_parameter("embaco", embaco)
	# Aberto e nítido, não há nada a desenhar.
	visible = abertura < 1.0 or embaco > 0.005


func abrir(quanto: float, duracao: float) -> void:
	var animacao := create_tween().set_trans(Tween.TRANS_SINE)
	animacao.tween_property(self, "abertura", quanto, duracao)
	await animacao.finished


func clarear(quanto: float, duracao: float) -> void:
	create_tween().tween_property(self, "embaco", quanto, duracao)


## Acorda aos poucos: abre um pouco, quase dorme de novo, e abre.
func acordar(quanto: float) -> void:
	await abrir(quanto * 0.45, 1.0)
	await abrir(quanto * 0.12, 0.5)
	await abrir(quanto, 1.1)


func piscar() -> void:
	var antes := abertura
	await abrir(0.1, 0.16)
	await abrir(antes, 0.3)
