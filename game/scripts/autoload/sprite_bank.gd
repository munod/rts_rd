extends Node
## SpriteBank: carrega os PNGs gerados e expõe textura + raio de conteúdo.
## Cache em memória; um PNG ausente cai no desenho procedural (placeholder).

var _units: Dictionary = {}
var _icons: Dictionary = {}
var _buildings: Dictionary = {}
var _radii: Dictionary = {}


func unit_texture(id: String) -> Texture2D:
	return _lookup(_units, "res://assets/sprites/units/%s.png" % id)


func building_texture(id: String) -> Texture2D:
	return _lookup(_buildings, "res://assets/sprites/buildings/%s.png" % id)


## Ícone 24×24 aparado (unidades e construções), para a sidebar.
func icon_texture(id: String) -> Texture2D:
	if _icons.has(id):
		return _icons[id]
	var path := "res://assets/sprites/icons/%s.png" % id
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	_icons[id] = tex
	return tex


func _lookup(cache: Dictionary, path: String) -> Texture2D:
	if cache.has(path):
		return cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	cache[path] = tex
	return tex


## Metade da maior dimensão OPAQA da textura (para centrar anéis/HP bars).
## Cacheado: varre a imagem uma única vez.
func content_half_extent(tex: Texture2D) -> float:
	if tex == null:
		return 0.0
	var key := tex.get_instance_id()
	if _radii.has(key):
		return _radii[key]
	var img := tex.get_image()
	if img == null:
		_radii[key] = 0.0
		return 0.0
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var min_x := w
	var max_x := -1
	var min_y := h
	var max_y := -1
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.15:
				if x < min_x:
					min_x = x
				if x > max_x:
					max_x = x
				if y < min_y:
					min_y = y
				if y > max_y:
					max_y = y
	if max_x < 0:
		_radii[key] = 0.0
		return 0.0
	var half_x := maxf(absf((min_x + max_x) * 0.5 - w * 0.5), absf(max_x - w * 0.5 + 1))
	var half_y := maxf(absf((min_y + max_y) * 0.5 - h * 0.5), absf(max_y - h * 0.5 + 1))
	# distância máxima do centro até a caixa de conteúdo
	var half := maxf(half_x, half_y)
	_radii[key] = half
	return half
