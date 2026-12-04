class_name UiStyle
## Estilo visual do Protocolo 96 — moldura 9-slice (SpriteCook) aplicada
## nos painéis e botões. A moldura foi gerada 1:1 e "assada" sobre o fundo
## escuro (panel_bg/panel_hover) para o centro ficar opaco.
##
## Comportamento 9-slice do StyleBoxTexture: cantos ficam no tamanho nativo
## (12 px) e só o MEIO das bordas estica — as bordas internas são listras
## horizontais/verticais limpas, então esticar não distorce.


static func frame(hover := false, margin := 12.0) -> StyleBoxTexture:
	var path := "res://assets/ui/panel_hover.png" if hover \
		else "res://assets/ui/panel_bg.png"
	var tex := load(path) as Texture2D
	var sb := StyleBoxTexture.new()
	if tex != null:
		sb.texture = tex
		sb.texture_margin_left = margin
		sb.texture_margin_right = margin
		sb.texture_margin_top = margin
		sb.texture_margin_bottom = margin
		sb.expand_margin_left = 0.0
		sb.expand_margin_right = 0.0
		sb.expand_margin_top = 0.0
		sb.expand_margin_bottom = 0.0
	return sb


## Retângulo com a moldura pura (sem fundo) — bordas/decorações.
static func border_only(margin := 12.0) -> StyleBoxTexture:
	var tex := load("res://assets/ui/panel_frame.png") as Texture2D
	var sb := StyleBoxTexture.new()
	if tex != null:
		sb.texture = tex
		sb.texture_margin_left = margin
		sb.texture_margin_right = margin
		sb.texture_margin_top = margin
		sb.texture_margin_bottom = margin
	return sb
