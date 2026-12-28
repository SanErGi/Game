extends SceneTree
## Enfrenta ejércitos y juega partidas solo, para ver qué está descompensado.
##   godot --headless --path . --script res://pruebas/simulador.gd -- duelos
##   godot --headless --path . --script res://pruebas/simulador.gd -- sensato 100
##   godot --headless --path . --script res://pruebas/simulador.gd -- azar 100
## Se puede añadir "base" (solo los bichos sin desbloquear) o "todo", y una ventaja de datos/progreso.json:
##   ... -- sensato 100 base olfato
## Por dónde va en el mapa: "camino=" y sensato (si no se dice), combate, dificil, tienda, descanso, azar o ninguno (doce
## combates normales). Para repartir una tanda larga entre varios procesos, "semilla=" y por cuál empieza:
##   ... -- sensato 50 camino=dificil semilla=51


var _camino := "sensato"
var _primera := 1


func _initialize() -> void:
	var opciones := []
	for opcion in OS.get_cmdline_user_args():
		if opcion.begins_with("camino="):
			_camino = opcion.trim_prefix("camino=")
		elif opcion.begins_with("semilla="):
			_primera = int(opcion.trim_prefix("semilla="))
		else:
			opciones.append(opcion)
	var que: String = opciones[0] if opciones.size() > 0 else "duelos"
	var cuantas := int(opciones[1]) if opciones.size() > 1 else 60
	if que == "duelos":
		_duelos()
	else:
		_partidas(JugadorAutomatico.Estilo.SENSATO if que == "sensato" else JugadorAutomatico.Estilo.AL_AZAR, cuantas,
			Progreso.new().bichos() if opciones.has("base") else [], opciones[3] if opciones.size() > 3 else "")
	quit()


## Cada unidad contra cada otra, con 6 de oro por bando.
func _duelos() -> void:
	var unidades := DatosJuego.unidades()
	print("Victorias de la fila sobre la columna, de 10. Cada bando lleva 6 de oro de una sola unidad.")
	var cabecera := " ".repeat(24)
	for b: String in unidades:
		cabecera += b.right(6).rpad(8)
	print(cabecera + "total")
	for a: String in unidades:
		var linea := a.rpad(24)
		var total := 0
		for b: String in unidades:
			var gana := 0
			for semilla in 10:
				var c := Combate.new(unidades, _seis_de_oro(unidades, a), _seis_de_oro(unidades, b), semilla)
				c.separar_mas()
				while c.ganador == Combate.EN_CURSO:
					c.avanzar()
				gana += int(c.ganador == Combate.AZUL)
			total += gana
			linea += str(gana).rpad(8)
		print(linea + str(total))


func _seis_de_oro(unidades: Dictionary, tipo: String) -> Array:
	var ejercito := []
	var ancho: int = unidades[tipo].ancho
	for n: int in 6 / unidades[tipo].precio:
		if ancho == 2:
			ejercito.append([tipo, (n % 3) * 2 + 1, n / 3])
		else:
			ejercito.append([tipo, [3, 4, 2, 5, 1, 6][n], 0])
	return ejercito


func _partidas(estilo: JugadorAutomatico.Estilo, cuantas: int, disponibles := [], ventaja := "") -> void:
	var jugadas := {}
	var ganadas := {}
	var duracion := {}
	var completas := 0
	var llega := 0
	var ambar := 0
	var progreso := Progreso.new()
	var empates := 0
	var uso := {}
	var con_mejora := {}
	var por_rival := {}
	var por_parada := {}
	for semilla in range(_primera, _primera + cuantas):
		var p := Partida.new(semilla, disponibles, ventaja)
		var jugador := JugadorAutomatico.new(estilo, semilla)
		while p.final == Partida.Final.JUGANDO:
			if _camino != "ninguno":
				jugador.elegir_camino(p, _camino)
			jugador.preparar_ronda(p)
			var visitas: Array = por_parada.get_or_add("jefe" if p.es_final() else p.parada(), [0, 0])
			visitas[0] += 1
			if not p.hay_combate():
				p.pasar_de_ronda()
				continue
			var c := p.crear_combate()
			while c.ganador == Combate.EN_CURSO:
				c.avanzar()
			visitas[1] += int(c.ganador == Combate.AZUL)
			for e in p.en_tablero():
				var u: Array = uso.get_or_add(e.tipo, [0, 0, 0])
				u[0] += 1
				u[1] += int(c.ganador == Combate.AZUL)
			for e in c.escuadrones:
				if e.bando == Combate.AZUL:
					uso[e.tipo][2] += e.cargas
			for m in p.mis_mejoras:
				var u: Array = con_mejora.get_or_add(m, [0, 0])
				u[0] += 1
				u[1] += int(c.ganador == Combate.AZUL)
			jugadas[p.ronda] = jugadas.get(p.ronda, 0) + 1
			ganadas[p.ronda] = ganadas.get(p.ronda, 0) + int(c.ganador == Combate.AZUL)
			duracion[p.ronda] = duracion.get(p.ronda, 0) + c.paso / Combate.PASOS_POR_SEGUNDO
			empates += int(c.ganador == Combate.EMPATE)
			p.cerrar_ronda(c.ganador)
		completas += int(p.final == Partida.Final.VICTORIA)
		llega += p.ronda
		ambar += progreso.ambar_de(p)
		var suyo: Array = por_rival.get_or_add(p.rival.nombre, [0, 0])
		suyo[0] += 1
		suyo[1] += int(p.final == Partida.Final.VICTORIA)
	for nombre: String in por_rival:
		print("  contra %s: gana %d de %d partidas" % [nombre, por_rival[nombre][1], por_rival[nombre][0]])
	print("%d partidas: gana al jefe %d %%, ronda media %.1f, empates %d, ámbar por partida %.1f" % [
		cuantas, completas * 100 / cuantas, float(llega) / cuantas, empates, float(ambar) / cuantas])
	for cual: String in por_parada:
		print("  parada %s: %d veces%s" % [cual, por_parada[cual][0],
			", gana %d %%" % (por_parada[cual][1] * 100 / por_parada[cual][0]) if cual == "jefe" or cual in Mapa.CON_COMBATE else ""])
	for r: int in jugadas:
		print("  ronda %2d: gana %3d %% de %d, dura %d s" % [
			r, ganadas[r] * 100 / jugadas[r], jugadas[r], duracion[r] / jugadas[r]])
	for tipo: String in uso:
		print("  %s: usada %d veces, gana %d %%, %.1f habilidades por combate" % [
			tipo, uso[tipo][0], uso[tipo][1] * 100 / uso[tipo][0], float(uso[tipo][2]) / uso[tipo][0]])
	for m: String in con_mejora:
		print("  con %s: %d combates, gana %d %%" % [m, con_mejora[m][0], con_mejora[m][1] * 100 / con_mejora[m][0]])
