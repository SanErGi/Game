class_name Barras
extends Control
## Alternativa a la barra de cada bicho: una por escuadrón y cuántos quedan.

var vista: VistaCombate
var camara: Camera3D


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if vista == null or vista.combate == null or vista.barras != VistaCombate.Vida.ESCUADRON:
		return
	var c := vista.combate
	var letra := get_theme_default_font()
	for e in c.escuadrones.size():
		var datos := c.escuadrones[e]
		var vida := c.vida_escuadron(e)
		if vida <= 0:
			continue
		var sitio := camara.unproject_position(vista.centro_escuadron(e))
		var caja := Rect2(sitio - Vector2(32, 10), Vector2(64, 8))
		draw_rect(caja.grow(2), Color(0, 0, 0, 0.75))
		var lleno := Rect2(caja.position, Vector2(caja.size.x * vida / datos.vida_total, caja.size.y))
		draw_rect(lleno, vista.colores[datos.bando].lightened(0.15))
		if datos.bichos > 1:
			var vivos := 0
			for i in range(datos.primero, datos.primero + datos.bichos):
				vivos += int(c.vida[i] > 0)
			var donde := caja.position + Vector2(68, 10)
			draw_string_outline(letra, donde, str(vivos), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color.BLACK)
			draw_string(letra, donde, str(vivos), HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
