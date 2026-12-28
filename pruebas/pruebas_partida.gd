extends SceneTree
## Pruebas de la tienda, el tablero, las sinergias y las habilidades, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_partida.gd

## Ejércitos fijos y variados, para enfrentarlos consigo mismos.
const EJERCITOS := {
	"Emboscada alada": [["mantis", 3, 0], ["mantis", 5, 0], ["libelula", 0, 0, 2], ["avispa", 7, 0, 2], ["hormiga_soldado", 4, 0], ["saltamontes", 2, 0, 2], ["arana_tejedora", 4, 2, 2]],
	"Muro de caparazones": [["escarabajo_rinoceronte", 2, 0], ["escarabajo_rinoceronte", 5, 0], ["mariquita", 3, 0, 2], ["mariquita", 4, 0, 2], ["escarabajo_bombardero", 3, 1, 2], ["escarabajo_bombardero", 5, 1, 2], ["milpies", 1, 0]],
	"Cazadoras": [["mantis", 1, 0, 2], ["mantis", 6, 0, 2], ["libelula", 0, 1, 2], ["libelula", 7, 1, 2], ["escorpion", 3, 0, 2], ["hormiga_soldado", 4, 0, 2], ["arana_tejedora", 3, 2, 2], ["avispa", 4, 1]],
	"La reina escorpión": [["escorpion", 3, 0, 3], ["mantis", 6, 0, 2], ["escarabajo_rinoceronte", 1, 0, 2], ["hormiga_soldado", 4, 0, 2], ["hormiga_obrera", 4, 1, 3], ["arana_tejedora", 2, 2, 2], ["escarabajo_bombardero", 3, 1, 2]],
}

var _fallos := 0


func _initialize() -> void:
	_tienda()
	_tablero()
	_rondas()
	_mapa()
	_paradas()
	_rivales()
	_rival_que_mira()
	_rival_que_elige()
	_sinergias()
	_mejoras()
	_armadura()
	_habilidades()
	_habilidades_nuevas()
	_gestos()
	_azar_de_los_bandos()
	_empujones()
	_agotamiento()
	_jefe()
	_ejercitos_iguales()
	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(1 if _fallos else 0)


func _con_oferta(p: Partida, tipo: String) -> String:
	p.tienda[0] = tipo
	return p.comprar(0)


func _tienda() -> void:
	var p := Partida.new(1)
	_comprobar(p.tienda == Partida.new(1).tienda, "misma semilla, mismas ofertas")
	p.oro = 2
	_comprobar(_con_oferta(p, "mantis") != "" and p.oro == 2, "sin oro no se compra ni se cobra")
	_comprobar(_con_oferta(p, "mariquita") == "" and p.oro == 1 and p.tienda[0] == "", "comprar cobra y vacía la oferta")
	_comprobar(p.comprar(0) != "", "una oferta vendida no se compra otra vez")
	p.oro = 100
	p.colocar(p.escuadrones[0].id, 3, 1)
	for n in 2:
		_con_oferta(p, "mariquita")
	_comprobar(p.escuadrones.size() == 1 and p.escuadrones[0].nivel == 2 and p.escuadrones[0].columna == 3,
		"tres copias se funden en una de nivel 2, en el tablero")
	for n in 6:
		_con_oferta(p, "mariquita")
	_comprobar(p.escuadrones.size() == 1 and p.escuadrones[0].nivel == 3, "nueve copias dan una de nivel 3")
	_comprobar(p.precio_de_venta(p.escuadrones[0]) == 9, "se vende por lo que costó")
	for tipo: String in ["mantis", "mantis", "libelula", "escorpion", "hormiga_bala", "hormiga_obrera"]:
		_con_oferta(p, tipo)
	var oro := p.oro
	_comprobar(_con_oferta(p, "hormiga_soldado") != "" and p.oro == oro, "con el banquillo lleno no se compra")
	_comprobar(_con_oferta(p, "mantis") == "", "salvo si completa un trío")
	var fundida: Dictionary = p.escuadrones.filter(func(e: Dictionary) -> bool: return e.tipo == "mantis")[0]
	_comprobar(fundida.nivel == 2 and fundida.hueco >= 0, "y la fundida se queda en el banquillo, no fuera del tablero")
	p.vender(p.escuadrones[0].id)
	_comprobar(p.oro == oro - 3 + 9, "vender devuelve el oro")


func _tablero() -> void:
	var p := Partida.new(2)
	p.oro = 100
	for tipo: String in ["hormiga_obrera", "mariquita", "libelula"]:
		_con_oferta(p, tipo)
	var obrera: int = p.escuadrones[0].id
	var mariquita: int = p.escuadrones[1].id
	var libelula: int = p.escuadrones[2].id
	_comprobar(p.colocar(obrera, 7, 0) != "", "un enjambre no cabe a medias en el borde")
	_comprobar(p.colocar(mariquita, 0, 4) != "", "no se coloca fuera de tu mitad")
	p.colocar(obrera, 2, 0)
	p.colocar(mariquita, 5, 0)
	_comprobar(p.colocar(mariquita, 3, 0) == "" and p.buscar(obrera).columna == 5, "si está ocupada, se cambian el sitio")
	p.colocar(libelula, 6, 1)
	p.colocar(mariquita, 5, 1)
	_comprobar(p.colocar(obrera, 5, 1) != "" and p.buscar(obrera).fila == 0, "no se cambia el sitio con dos a la vez")
	_comprobar(p.al_banquillo(mariquita, 0) == "" and p.buscar(mariquita).columna == -1, "vuelve al banquillo")
	_comprobar(p.colocar(mariquita, 6, 1) == "" and p.buscar(libelula).hueco == 0, "del banquillo se cambia con el del tablero")
	p.escuadrones.clear()
	for n in 9:
		p.escuadrones.append({"id": 100 + n, "tipo": "mariquita", "nivel": 3, "columna": -1, "fila": -1, "hueco": n})
	for n in 8:
		p.colocar(100 + n, n, 0)
	_comprobar(p.colocar(108, 0, 1) != "" and p.en_tablero().size() == 8, "no se pasa de 8 escuadrones")


func _rondas() -> void:
	var p := Partida.new(3)
	p.cerrar_ronda(Combate.ROJO)
	_comprobar(p.vidas == 2 and p.ronda == 2 and p.oro == 12, "perder quita una vida y se sigue")
	p.cerrar_ronda(Combate.EMPATE)
	_comprobar(p.vidas == 2, "empatar no quita vida")
	p.ronda = p.rondas_totales()
	p.cerrar_ronda(Combate.EMPATE)
	_comprobar(p.final == Partida.Final.DERROTA, "contra el jefe hay que ganar")
	p = Partida.new(3)
	p.ronda = p.rondas_totales()
	p.cerrar_ronda(Combate.AZUL)
	_comprobar(p.final == Partida.Final.VICTORIA, "ganar al jefe gana la partida")


func _mapa() -> void:
	var reglas := DatosJuego.partida()
	var bien := true
	var elige := true
	var seguidas := false
	var distintos := {}
	for semilla in 200:
		var mapa := Mapa.crear(semilla, reglas)
		distintos[str(mapa)] = true
		bien = bien and Mapa.valido(mapa, reglas.rondas) and mapa[0] == ["combate"] and mapa[-1] == ["combate"] and mapa[-2].has("tienda")
		var todas: Array = mapa.reduce(func(suma: Array, sitios: Array) -> Array: return suma + sitios, [])
		bien = bien and todas.has("descanso") and todas.has("tienda")
		for columna in range(1, reglas.rondas - 1):
			seguidas = seguidas or (_sin_combate(mapa[columna]) and _sin_combate(mapa[columna - 1]))
			for desde: int in mapa[columna - 1].size():
				var hay := {}
				for sitio in Mapa.salidas(mapa, columna, desde):
					hay[mapa[columna][sitio]] = true
				elige = elige and hay.size() >= 2
	_comprobar(bien, "el mapa empieza con un combate, acaba en el jefe y tiene tiendas y descansos")
	_comprobar(elige, "desde cualquier sitio se puede elegir entre al menos dos cosas distintas")
	_comprobar(not seguidas, "no se pueden encadenar dos paradas sin combate")
	_comprobar(distintos.size() > 100 and Mapa.crear(7, reglas) == Mapa.crear(7, reglas), "cada partida tiene su mapa, y la misma semilla el mismo")


func _sin_combate(sitios: Array) -> bool:
	return sitios.any(func(p: String) -> bool: return p in Mapa.SIN_COMBATE)


## Una partida en la ronda 5, que acaba de ir a la parada indicada.
func _en_parada(cual: String) -> Partida:
	var p := Partida.new(3)
	for ronda in 4:
		p.mejoras_ofrecidas.clear()
		p.cerrar_ronda(Combate.AZUL)
	p.mapa[4] = ["combate", "combate", "combate"]
	p.mapa[4][p.salidas()[0]] = cual
	_comprobar(p.elegir_camino(p.salidas()[0]) == "" and p.parada() == cual, "se puede ir a: %s" % cual)
	return p


func _paradas() -> void:
	var p := Partida.new(3)
	_comprobar(not p.toca_elegir and p.salidas().is_empty(), "en la primera ronda no hay nada que elegir")
	p.cerrar_ronda(Combate.AZUL)
	p.elegir_camino(0)
	p.cerrar_ronda(Combate.AZUL)
	_comprobar(p.salidas() == [0, 1] and p.elegir_camino(2) != "" and p.toca_elegir, "no se salta de un lado del mapa al otro")

	p = _en_parada("descanso")
	_comprobar(p.vidas == 4 and p.oro == 30 - p.reglas.coste_descanso, "descansar da una vida y cuesta oro")
	_comprobar(not p.hay_combate() and p.crear_combate().escuadrones.is_empty(), "y no hay rival enfrente")
	p.pasar_de_ronda()
	_comprobar(p.ronda == 6 and p.vidas == 4 and p.rondas_ganadas == 4 and p.toca_elegir and p.rival.ronda == 6, "se pasa de ronda sin ganarla ni perderla")
	p = Partida.new(3)
	p.cerrar_ronda(Combate.AZUL)
	p.mapa[1] = ["descanso", "descanso", "descanso"]
	p.oro = 1
	_comprobar(p.elegir_camino(0) != "" and p.toca_elegir and p.vidas == 3 and p.oro == 1, "sin oro no se descansa")

	p = _en_parada("tienda")
	p.oro = 100
	_comprobar(_con_oferta(p, "mariquita") == "" and p.oro == 98 and p.escuadrones[0].nivel == 2, "la tienda especial vende a nivel 2 por dos copias")
	p.vender(p.escuadrones[0].id)
	_comprobar(p.oro == 100, "y revender no da oro")
	for n in 3:
		_con_oferta(p, "mantis")
	_comprobar(p.escuadrones.size() == 1 and p.escuadrones[0].nivel == 3 and p.oro == 82, "tres de nivel 2 se funden en uno de nivel 3")
	p.vender(p.escuadrones[0].id)
	_comprobar(p.oro == 100, "que se vende por lo que costó")
	p.pasar_de_ronda()
	_comprobar(p.nivel_de_oferta() == 1, "en la ronda siguiente la tienda es la de siempre")

	p = _en_parada("dificil")
	var normal := p.rival.en_tablero().reduce(func(suma: int, e: Dictionary) -> int: return suma + e.nivel, 0) as int
	var niveles := p.crear_combate().escuadrones.reduce(func(suma: int, e: Dictionary) -> int: return suma + e.nivel, 0) as int
	_comprobar(niveles == normal + p.rival.reforzados.size() and p.rival.reforzados.size() >= 1, "en el difícil el rival sube niveles")
	var gana := p.oro
	p.cerrar_ronda(Combate.AZUL)
	_comprobar(p.oro == gana + p.oro_por_ronda() + p.reglas.premio_dificil and p.dificiles_ganados == 1, "ganarlo da el premio")
	_comprobar(p.rival.reforzados.is_empty(), "y el rival vuelve a lo suyo")
	p = _en_parada("dificil")
	gana = p.oro
	p.cerrar_ronda(Combate.ROJO)
	_comprobar(p.oro == gana + p.oro_por_ronda() and p.dificiles_ganados == 0 and p.vidas == 2, "perderlo quita una vida y no da premio")


## El rival juega con las reglas del jugador: ni se pisa, ni gasta de más, y su ejército crece.
func _rivales() -> void:
	for cual: String in DatosJuego.rivales():
		var r := Rival.new(7, cual)
		var bien := true
		var fuerza := [0, 0]
		for ronda in range(1, r.reglas.rondas + 1):
			if ronda > 1:
				r.empezar_ronda(ronda)
			var usadas := {}
			for puesto: Array in r.mi_ejercito():
				for n: int in r.unidades[puesto[0]].ancho:
					var casilla := Vector2i(puesto[1] + n, puesto[2])
					bien = bien and not usadas.has(casilla) and casilla.x < 8 and casilla.y < 4
					usadas[casilla] = true
			bien = bien and r.oro >= 0 and r.en_tablero().size() <= r.maximo_en_tablero() + int(ronda == r.reglas.rondas)
			for puesto: Array in r.mi_ejercito():
				fuerza[int(ronda > 1)] += Combate.POR_NIVEL[puesto[3] - 1] if ronda in [1, r.reglas.rondas] else 0
		_comprobar(bien, "%s: juega limpio" % r.nombre)
		_comprobar(fuerza[1] > fuerza[0] * 3 and r.mis_mejoras.size() == 3, "%s: crece y elige tres mejoras" % r.nombre)
		_comprobar(r.mi_ejercito().any(func(p: Array) -> bool: return p[0] == r.jefe.tipo and p[3] >= r.jefe.get("nivel", r.reglas.nivel_del_jefe)), "%s: saca a su jefe" % r.nombre)
	_comprobar(Partida.new(5).rival.mi_ejercito() == Partida.new(5).rival.mi_ejercito(), "misma semilla, mismo rival")


func _rival_que_mira() -> void:
	var enjambres := [["hormiga_obrera", 0, 0, 2], ["hormiga_obrera", 2, 0, 2], ["hormiga_obrera", 4, 0, 2], ["hormiga_obrera", 6, 0, 2]]
	var solitarios := [["escorpion", 1, 0, 2], ["milpies", 3, 0, 2], ["escarabajo_rinoceronte", 4, 0, 2], ["ciempies", 6, 0, 2]]
	var distintos := 0
	var responde := 0
	var limpio := true
	for semilla in range(1, 5):
		var ejercitos := []
		for visto: Array in [enjambres, solitarios]:
			var r := Rival.new(semilla)
			for ronda in range(2, 9):
				r.empezar_ronda(ronda, visto)
				limpio = limpio and r.oro >= 0 and not r.escuadrones.any(func(e: Dictionary) -> bool: return e.id == 0)
				responde += int(not r.respuestas.is_empty())
			ejercitos.append(r.mi_ejercito())
		distintos += int(ejercitos[0] != ejercitos[1])
	_comprobar(distintos >= 3, "el rival saca otro ejército según lo que ha visto: %d de 4" % distintos)
	_comprobar(responde > 0 and limpio, "dice con qué responde, y los ensayos no le dejan nada en el tablero")
	var rivales := []
	for adelantado: bool in [false, true]:
		var p := Partida.new(3)
		for ronda in 5:
			JugadorAutomatico.new(JugadorAutomatico.Estilo.SENSATO, ronda).preparar_ronda(p)
			if adelantado:
				p.adelantar_rival()
			p.cerrar_ronda(Combate.AZUL)
		rivales.append(p.rival.guardar())
	_comprobar(rivales[0] == rivales[1], "pensar en otro hilo da el mismo rival")
	var abandonada := Partida.new(3)
	JugadorAutomatico.new(JugadorAutomatico.Estilo.SENSATO, 1).preparar_ronda(abandonada)
	abandonada.adelantar_rival()
	abandonada = null
	_comprobar(true, "se puede abandonar la partida mientras piensa")


func _rival_que_elige() -> void:
	var elige := func(ejercito: Array, ofrecidas: Array, ronda := 4) -> String:
		var c := Colonia.new()
		c.ronda = ronda
		for n in ejercito.size():
			c.escuadrones.append({"id": n + 1, "tipo": ejercito[n], "nivel": 1, "columna": n, "fila": 0, "hueco": -1})
		c.mejoras_ofrecidas.assign(ofrecidas)
		JugadorAutomatico.new(JugadorAutomatico.Estilo.SENSATO, 1).preparar_ronda(c)
		return c.mis_mejoras[0]
	var hormigas := ["hormiga_obrera", "hormiga_soldado", "hormiga_bala"]
	_comprobar(elige.call(hormigas, ["tiro_lejano", "sangre_acida", "a_por_ellos"]) == "sangre_acida", "con hormigas elige Sangre ácida")
	_comprobar(elige.call(["arana_tejedora", "escarabajo_bombardero"], ["tiro_lejano", "sangre_acida", "primera_linea"]) == "tiro_lejano",
		"con tiradores elige Tiro lejano")
	_comprobar(elige.call(hormigas, ["despensa", "sangre_caliente", "hermandad"]) == "despensa"
		and elige.call(hormigas, ["despensa", "sangre_caliente", "hermandad"], 12) != "despensa", "la Despensa la quiere pronto, no al final")
	var datos := DatosJuego.mejoras().keys()
	var jugador := JugadorAutomatico.new(JugadorAutomatico.Estilo.SENSATO, 1)
	_comprobar(datos.all(func(m: String) -> bool: return jugador.valor_de_mejora(Rival.new(2), m) >= 0.0), "sabe valorar todas las mejoras")


func _sinergias() -> void:
	var unidades := DatosJuego.unidades()
	var datos := DatosJuego.sinergias()
	var c := Sinergias.contar(["mariquita", "mariquita"], unidades, datos)
	_comprobar(c.escarabajos.cuantas == 1 and c.escarabajos.nivel == 0, "las copias no suman para la sinergia")
	c = Sinergias.contar(["hormiga_obrera", "hormiga_soldado", "hormiga_bala"], unidades, datos)
	_comprobar(c.hormigas.nivel == 2 and c.venenoso.nivel == 0 and c.acorazado.nivel == 0, "niveles de sinergia")
	var rival := [["mariquita", 3, 0, 3], ["mariquita", 4, 0, 3]]
	var vuelven := _jugar(Combate.new(unidades,
		[["hormiga_obrera", 2, 0], ["hormiga_soldado", 4, 0], ["hormiga_bala", 5, 0]], rival, 1))
	_comprobar(_hubo(vuelven, "vuelve"), "tres hormigas: vuelven caídas")
	_comprobar(_hubo(_jugar(Combate.new(unidades, [["mantis", 3, 0], ["libelula", 4, 0]], rival, 1)), "esquiva"),
		"dos alados: esquivan")
	_comprobar(_hubo(_jugar(Combate.new(unidades,
		[["mariquita", 3, 0], ["escarabajo_bombardero", 3, 1], ["escarabajo_rinoceronte", 4, 0]], rival, 1)), "onda"),
		"tres escarabajos: el escudo empuja al romperse")


func _mejoras() -> void:
	var p := Partida.new(4)
	for ronda in range(1, 12):
		p.cerrar_ronda(Combate.AZUL)
		_comprobar(p.mejoras_ofrecidas.size() == (3 if ronda in [3, 6, 9] else 0), "tras la ronda %d, mejoras ofrecidas: %d" % [ronda, p.mejoras_ofrecidas.size()])
		if ronda in [3, 6, 9]:
			_comprobar(not p.mejoras_ofrecidas.any(p.mis_mejoras.has), "no se repite ninguna que ya tengas")
			p.elegir_mejora(p.mejoras_ofrecidas[0])
	_comprobar(p.mis_mejoras.size() == 3, "se eligen tres por partida")
	# Cada mejora de combate tiene que cambiar el combate de un ejército al que le afecta.
	var unidades := DatosJuego.unidades()
	var mio := [["hormiga_obrera", 2, 0], ["hormiga_soldado", 4, 0], ["escorpion", 5, 0], ["arana_tejedora", 3, 3]]
	var rival := [["mariquita", 2, 0, 2], ["mariquita", 4, 0, 2], ["escarabajo_bombardero", 3, 1, 2]]
	var sin := _jugar(Combate.new(unidades, mio, rival, 1)).huella()
	for cual: String in DatosJuego.mejoras():
		if cual not in ["noveno", "despensa"]:
			_comprobar(_jugar(Combate.new(unidades, mio, rival, 1, [cual])).huella() != sin, "mejora %s: hace algo" % cual)
	p = Partida.new(5)
	p.mejoras_ofrecidas.assign(["despensa", "noveno", "hermandad"])
	p.elegir_mejora("despensa")
	_comprobar(p.oro == 8 and p.oro_por_ronda() == 8, "despensa: 2 de oro más")
	p.mis_mejoras.append("noveno")
	_comprobar(p.maximo_en_tablero() == 9, "hormiguero ampliado: 9 escuadrones")


func _armadura() -> void:
	var unidades := DatosJuego.unidades()
	unidades.hormiga_obrera.armadura = 0
	unidades.mariquita.armadura = 10
	var c := Combate.new(unidades, [["hormiga_obrera", 3, 0]], [["mariquita", 3, 0], ["mariquita", 5, 0, 2]], 1)
	var armado := c.cantidad - 6
	var esperado := {100: 90, 12: 3, 1: 1}
	for dano: int in esperado:
		c._borrar_golpes()
		c._anotar_golpe(0, armado, dano)
		_comprobar(c._golpes[armado] == esperado[dano], "armadura 10: de un golpe de %d pasan %d" % [dano, c._golpes[armado]])
	_comprobar(c.armadura[c.cantidad - 1] == 18, "la armadura sube con el nivel")
	c = Combate.new(DatosJuego.unidades(), [["mariquita", 3, 0], ["hormiga_soldado", 4, 0], ["escorpion", 5, 0],
		["mantis", 3, 1], ["libelula", 7, 1], ["escarabajo_rinoceronte", 6, 0], ["milpies", 2, 0]], [["mantis", 3, 0]], 1)
	var de := func(e: int) -> int: return c.armadura[c.escuadrones[e].primero]
	_comprobar(de.call(0) == DatosJuego.unidades().mariquita.armadura + 12, "acorazado completo: gana 12 de armadura")
	_comprobar(de.call(3) == DatosJuego.unidades().mantis.armadura + 5 and de.call(4) == DatosJuego.unidades().libelula.armadura,
		"acorazado, nivel 2: también el de justo detrás, y solo ese")


## Cualquier unidad tiene que poder llevar cualquier habilidad. Empiezan con la barra llena: así se
## prueba que se lanza, no si a cada unidad le da tiempo a cargarla.
func _habilidades() -> void:
	var habilidades := DatosJuego.habilidades()
	for habilidad: String in habilidades:
		var no_la_lanzan: Array[String] = []
		for tipo: String in DatosJuego.unidades():
			var unidades := DatosJuego.unidades()
			unidades[tipo].habilidad = habilidad
			var c := Combate.new(unidades, [[tipo, 3, 0]], [["mariquita", 3, 0, 3]], 1)
			c.escuadrones[0].carga = habilidades[habilidad].cuanto
			_jugar(c)
			if c.escuadrones[0].cargas == 0:
				no_la_lanzan.append(tipo)
		_comprobar(no_la_lanzan.is_empty(), "%s: la puede lanzar cualquiera %s" % [habilidad, no_la_lanzan])
	# Y con su propia habilidad, cada unidad llega a cargar la barra.
	for tipo: String in DatosJuego.unidades():
		var c := _jugar(Combate.new(DatosJuego.unidades(), [[tipo, 3, 0, 2]], [["mariquita", 2, 0, 2], ["mariquita", 4, 0, 2]], 1))
		_comprobar(c.escuadrones[0].cargas > 0, "%s: carga y lanza la suya" % tipo)


## Lo que promete el texto de cada habilidad de los bichos de la versión 8, y la sinergia de miriápodos.
func _habilidades_nuevas() -> void:
	var c := _lanzar_ya("picado", "avispa")
	var picados := {}
	for g in c._aplazados:
		picados[g.o] = true
	_comprobar(picados.size() == 3, "picado: cada avispa elige a un enemigo distinto")
	c = _hasta_el_gesto(_lanzar_ya("patada", "saltamontes"))
	_comprobar(c.salto_hasta[c.objetivo[0]] > c.paso and c._salto_y[c.objetivo[0]] < 0, "patada: manda lejos al rival")
	c = _hasta_el_gesto(_lanzar_ya("blindaje", "milpies"))
	_comprobar(c.escudo[0] > c.vida_maxima[0] * 25 / 100, "blindaje: da el escudo, menos lo que se lleva el primer golpe")
	c = _hasta_el_gesto(_lanzar_ya("mordisco_venenoso", "ciempies"))
	_comprobar(c.veneno_hasta[c.objetivo[0]] > c.paso, "mordisco: envenena")
	for tambien: bool in [false, true]:
		var mio := [["milpies", 3, 0]] + ([["ciempies", 5, 0]] if tambien else [])
		c = Combate.new(DatosJuego.unidades(), mio, [["mariquita", 3, 3]], 1)
		c.vida[0] = 500
		for paso in Combate.PASOS_POR_SEGUNDO:
			c.avanzar()
		_comprobar(c.vida[0] == 500 + (c.vida_maxima[0] * 3 / 100 if tambien else 0), "miriápodos: %s" % ("dos se recuperan" if tambien else "uno solo no se recupera"))


## Un escuadrón pegado a tres mariquitas, justo después de lanzar su habilidad.
func _lanzar_ya(habilidad: String, tipo: String) -> Combate:
	var c := Combate.new(DatosJuego.unidades(), [[tipo, 3, 0]], [["mariquita", 3, 0]], 1)
	for paso in 200:
		c.avanzar()
		if c.objetivo[0] >= 0 and c._distancia(0, c.objetivo[0]) < 2000:
			break
	c.escuadrones[0].habilidad = habilidad
	c.escuadrones[0].carga = c._habilidades[habilidad].cuanto
	while c.escuadrones[0].cargas == 0 and c.paso < 400:
		c.avanzar()
	return c


func _hasta_el_gesto(c: Combate) -> Combate:
	for n in c._habilidades[c.escuadrones[0].habilidad].gesto:
		c.avanzar()
	return c


## Ninguna habilidad hace efecto antes que el gesto, y nadie da un golpe normal mientras lo hace ni la lanza con uno a medias.
func _gestos() -> void:
	for habilidad: String in DatosJuego.habilidades():
		var c := _lanzar_ya(habilidad, "mantis")
		var h: Dictionary = c._habilidades[habilidad]
		_comprobar(c.escuadrones[0].cargas == 1, "%s: se lanza" % habilidad)
		_comprobar(not c._aplazados.is_empty(), "%s: el efecto espera al gesto" % habilidad)
		var antes: int = c.escuadrones[0].dano_hecho
		var ataque := c.paso_ataque[0]
		_comprobar(c.paso - ataque >= Combate.PASOS_DE_GOLPE, "%s: espera a que acabe el golpe normal" % habilidad)
		if habilidad not in ["embestida", "estampida"]:
			for n in h.gesto - 1:
				c.avanzar()
			_comprobar(c.escuadrones[0].dano_hecho == antes, "%s: hace daño antes que el gesto" % habilidad)
		while c.paso < c._ocupado_hasta[0] and c.ganador == Combate.EN_CURSO:
			c.avanzar()
		_comprobar(c.paso_ataque[0] == ataque, "%s: da un golpe normal durante el gesto" % habilidad)
	# A quien cae a medio gesto no le sale, y a quien inmovilizan se le retrasa.
	var c := _lanzar_ya("aguijonazo", "mantis")
	c.vida[0] = 0
	c.avanzar()
	_comprobar(c._aplazados.is_empty(), "un muerto no termina su habilidad")
	c = _lanzar_ya("aguijonazo", "mantis")
	var tocaba: int = c._aplazados[0].paso
	c.estados[Combate.Estado.ATURDIR][0] = c.paso + 6
	for n in 6:
		c.avanzar()
	_comprobar(c._aplazados.size() == 1 and c._aplazados[0].paso == tocaba + 6, "inmovilizado, el gesto se queda a medias")


## El azar de un bando no puede ser el del otro desplazado.
func _azar_de_los_bandos() -> void:
	var diferencias := {}
	for semilla in 200:
		var c := Combate.new(DatosJuego.unidades(), [["escorpion", 3, 0]], [["escorpion", 3, 0]], semilla)
		diferencias[c._listo_en[1] - c._listo_en[0]] = true
	_comprobar(diferencias.size() > 15, "el azar de cada bando es independiente: %d diferencias distintas" % diferencias.size())
	var libelulas := Combate.new(DatosJuego.unidades(), [["libelula", 3, 0]], [["libelula", 3, 0]], 1)
	_comprobar(libelulas._puesto == PackedInt32Array([0, 1, 2, 0, 1, 2]), "los dos bandos buscan rival en los mismos turnos")


## Si en el mismo paso uno salta y lo empujan, manda el empujón en los dos bandos.
func _empujones() -> void:
	var c := Combate.new(DatosJuego.unidades(), [["escorpion", 3, 0]], [["escorpion", 3, 0]], 1)
	c._lanzar_por_los_aires(0, c.x[0], c.y[0] - 100, 800)
	c._lanzar_por_los_aires(1, c.x[1], c.y[1] + 100, 800)
	c._saltar_a(0, c.x[0], c.y[0] - 800)
	c._saltar_a(1, c.x[1], c.y[1] + 800)
	c._aplicar_saltos()
	_comprobar(c._salto_y[0] > 0 and c._salto_y[1] == -c._salto_y[0], "un empujón manda sobre el salto propio, sea del bando que sea")


## Un milpiés que se regenera no puede aguantar hasta el empate contra varios que no le hacen casi daño.
func _agotamiento() -> void:
	var c := Combate.new(DatosJuego.unidades(), [["mariquita", 3, 0, 2], ["mariquita", 4, 0, 2]],
		[["milpies", 3, 0, 2], ["ciempies", 5, 0]], 1)
	for i in c.cantidad:
		if c._familia(i) == "miriapodos" and c.escuadrones[c.escuadron[i]].tipo == "ciempies":
			c.vida[i] = 1
	_jugar(c)
	_comprobar(c.ganador != Combate.EMPATE and c.paso > Combate.PASOS_HASTA_AGOTARSE,
		"agotamiento: un combate atascado se decide (%d s)" % (c.paso / Combate.PASOS_POR_SEGUNDO))


## Con el mismo ejército a los dos lados, ninguno debe tener ventaja.
## El titán Hércules: sitio reservado, menos escolta y dos mitades.
func _jefe() -> void:
	var r := Rival.new(7, "caparazones")
	for ronda in range(2, r.reglas.rondas + 1):
		r.empezar_ronda(ronda)
	var titan: Dictionary = r.en_tablero()[-1]
	_comprobar(titan.tipo == "titan_hercules" and titan.columna == 3 and titan.fila == 0, "el titán sale en el centro del frente")
	_comprobar(r.en_tablero().size() <= r.reglas.escolta_del_jefe + 1, "con el titán sale menos escolta")
	_comprobar(r.ocupantes(3, 0, 2, [titan.id]).is_empty() and r.ocupantes(3, 1, 2, [titan.id]).is_empty(), "nadie pisa el sitio del titán")
	_comprobar(not Partida.new(3).disponibles.has("titan_hercules"), "el titán no se vende en la tienda")

	var unidades := DatosJuego.unidades_y_jefes()
	var pegadores := []
	for n in 8:
		pegadores.append(["hormiga_bala", n, 0, 3])
	var c := Combate.new(unidades, pegadores, [["titan_hercules", 3, 0]], 1)
	var media := c.vida_maxima[c.jefe] / 2
	var intacto := true
	var exacta := false
	while c.ganador == Combate.EN_CURSO:
		var estaba := c.cambiando()
		c.avanzar()
		if c.cambiando():
			intacto = intacto and c.vida[c.jefe] == media
			exacta = exacta or not estaba
	_comprobar(exacta and intacto, "el titán se para justo a media vida y mientras cambia no se le hiere")
	_comprobar(c.eventos.filter(func(e: Dictionary) -> bool: return e.que == "cambio").size() == 1, "el titán cambia una sola vez")
	_comprobar(c.escuadrones[-1].habilidad == "estampida" and c.armadura[c.jefe] == 0, "en la segunda mitad pierde la armadura y embiste")

	c = Combate.new(unidades, [["mariquita", 3, 0]], [["titan_hercules", 3, 0]], 1)
	c._poner_estado(Combate.Estado.ATURDIR, c.jefe, 50)
	c._lanzar_por_los_aires(c.jefe, 0, 0, 3000)
	c._aplicar_estados()
	_comprobar(c.estados[Combate.Estado.ATURDIR][c.jefe] == 20 and c.salto_hasta[c.jefe] < 0, "al titán no se le lanza, y se le inmoviliza menos tiempo")


func _ejercitos_iguales() -> void:
	var unidades := DatosJuego.unidades()
	for cual: String in EJERCITOS:
		var cuenta := [0, 0, 0]
		var mas_largo := 0
		for semilla in 100:
			var c := Combate.new(unidades, EJERCITOS[cual], EJERCITOS[cual], semilla)
			c.separar_mas()
			_jugar(c)
			cuenta[c.ganador] += 1
			mas_largo = maxi(mas_largo, c.paso / Combate.PASOS_POR_SEGUNDO)
		_comprobar(cuenta[0] >= 35 and cuenta[1] >= 35, "«%s» contra sí mismo: azul %d, rojo %d, empate %d; máximo %d s" % [
			cual, cuenta[0], cuenta[1], cuenta[2], mas_largo])


func _jugar(c: Combate) -> Combate:
	while c.ganador == Combate.EN_CURSO:
		c.avanzar()
	return c


func _hubo(c: Combate, que: String) -> bool:
	return c.eventos.any(func(e: Dictionary) -> bool: return e.que == que)


func _comprobar(bien: bool, texto: String) -> void:
	print(("bien   " if bien else "FALLO  ") + texto)
	if not bien:
		_fallos += 1
