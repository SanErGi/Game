# Auto-battler de insectos

Compras escuadrones de insectos, los colocas y pelean solos contra los de un rival que también compra, funde y
mejora los suyos. Son 12 rondas, en la última saca a su jefe, y tienes 3 vidas. Entre ronda y ronda eliges camino en un mapa.

## Probarlo en Windows

1. Descarga **Godot 4.8** (Standard, no .NET) de https://godotengine.org/download/archive/4.8-stable/ y descomprímelo. No se instala.
2. Descarga este proyecto (botón verde **Code → Download ZIP**), haz clic derecho sobre el ZIP y elige **Extraer todo**.
3. Abre Godot, pulsa **Importar** y elige el archivo `project.godot` de la carpeta que has extraído.
4. Con el proyecto abierto, pulsa **F5**.

## Cómo se juega

- La primera partida va guiada: cinco avisos dicen qué hacer y dónde (comprar, fundir, colocar, activar una sinergia y
  pelear). Se pueden pasar o quitar, y se repiten desde el menú con **Partida guiada**.
- Cada ronda da 6 de oro. Haz clic en una carta para comprarla: va al banquillo.
- Arrastra los escuadrones del banquillo a tu mitad del tablero (hasta 8). Puedes recolocarlos en cada ronda.
- Para vender, arrastra un escuadrón encima de la tienda.
- Tres escuadrones iguales se funden en uno de nivel superior (hasta el 3).
- Desde la ronda 2 eliges a dónde ir en un **mapa** que ves entero desde el principio: puedes seguir por tu fila o por la
  de al lado. El botón **Mapa** lo enseña mientras compras. Hay cuatro paradas:
  - **Combate**: el de siempre.
  - **Combate difícil**: los mejores escuadrones del rival suben un nivel solo en ese combate. Ganarlo da oro y ámbar de más.
  - **Tienda especial**: no se pelea. Todo se vende a nivel 2 por lo que cuestan dos copias. Al venderlo recuperas lo que pagaste.
  - **Descanso**: no se pelea. Recuperas una vida a cambio de oro.
  En las rondas sin combate el rival también crece, pero no ve tu ejército. Son rondas que no dan ámbar.
- Tras las rondas 3, 6 y 9 eliges una mejora de tres. Dura toda la partida.
- Tener unidades distintas de la misma familia o rol activa sinergias (a la izquierda).
- La armadura se resta de cada golpe: frena mucho los golpes pequeños y poco los grandes. Siempre pasa al menos un
  tercio del golpe, y el veneno la ignora.
- Pasa el ratón por encima de una carta, un escuadrón o una sinergia para ver qué hace.
- La partida se guarda sola tras cada compra, movimiento y combate: puedes cerrar el juego cuando quieras y seguir con
  **Continuar**. Si lo cierras en pleno combate, se repite el mismo combate con el mismo ejército.
- Cada ronda ganada da 1 de **ámbar**, y el jefe 5 más, aunque pierdas o abandones. En la **Colección** se gasta en bichos
  nuevos para tu tienda y en ventajas, de las que eliges una por partida. Ahí mismo está **Desbloquear todo (para probar)**.
- El rival recuerda el ejército que sacaste en la ronda anterior y ensaya contra él antes de comprar. Si eso le hace
  elegir otra cosa, lo verás arriba a la izquierda: «Te ha visto y trae: …». El que preparas en esta ronda no lo conoce.
- Contra el jefe de la ronda 12 hay que ganar: si pierdes o empatas, se acaba la partida aunque te queden vidas.
- Pasa el ratón por el recuadro del rival para ver a su jefe y su punto débil. El titán Hércules, el del muro de caparazones, es el
  primero de los grandes: sale con menos escolta y cambia de forma de pelear a media vida. Su presentación se salta con un clic o una tecla.
  Para verlo sin esperar a que te toque: menú, **Colección**, **Probar el titán Hércules**. No da ámbar ni toca tu partida guardada.
- A los 40 segundos de combate llega el agotamiento: la armadura deja de proteger y los miriápodos no se curan.
- Tras cada combate, el resumen dice qué escuadrón hizo más daño, cuál aguantó más y quién te hizo más daño a ti. Mientras
  compras, el botón **Último combate** lo vuelve a enseñar. El daño es vida y escudo quitados de verdad (lo que sobra al
  rematar no cuenta); el aguante suma además lo que pararon la armadura y las esquivas.
- En combate: espacio para pausar; 1, 2 y 4 para la velocidad. La rueda del ratón acerca y aleja.
- En **Opciones** están los colores de cada bando, **Estilo**, que cambia entre el aspecto estilizado y el realista de antes, **Medir mi PC** y **Hierba y flores**, que quita las plantas de la
  pradera si el ordenador va justo, y **Vida en la pradera**, que quita la hierba del tablero que se aparta al pasar, el
  polen, las mariposas y las sombras de pájaro. También el volumen de la **música** y de los **efectos de sonido**, y
  **Chispas, polvo y temblor**, que quita los efectos visuales de los golpes, las manchas y la pausa mínima de los golpes fuertes. En **Sangre** se elige roja, verde (la de los insectos de verdad) o ninguna.

Aros sobre los bichos: amarillo, inmovilizado; verde, envenenado; morado, pega menos.

## Cómo está organizado

- `datos/`: unidades, habilidades, sinergias, mejoras, rivales y reglas de la partida. Los números se cambian aquí. Distancias en milímetros,
  tiempos en pasos de 1/20 s. Para pasar una habilidad de una unidad a otra, cambia `"habilidad"` en `unidades.json`.
  En `habilidades.json`, `"gesto"` es cuándo llega el efecto (el momento de la animación en que se ve el golpe) y `"ocupa"`, cuánto
  tarda en poder dar otro golpe normal.
- `datos/jefes.json`: los jefes grandes. Mismos campos que una unidad y, en `segunda`, lo que cambia a media vida. Para que un rival
  lo use, pon su clave como `tipo` del jefe en `rivales.json`.
- `combate/`: las reglas del combate. No sabe nada de gráficos y la misma semilla da siempre el mismo combate.
- `partida/`: oro, tienda, tablero y rondas. `colonia.gd` es lo que comparten jugador y rival, y `jugador_automatico.gd`
  juega por el rival y en las pruebas de equilibrio. El rival prepara cada ronda en otro hilo mientras se ve el combate
  anterior (`adelantar_rival`), porque ensayar le lleva un par de segundos. `guardado.gd` lee y escribe los archivos del jugador y `progreso.gd`
  lleva el ámbar y los desbloqueos (precios en `datos/progreso.json`). Lo nuevo que cambie durante una partida tiene que
  entrar en `guardar()` y `recuperar()`; `pruebas_guardado.gd` avisa si falta.
  La dificultad se ajusta con `oro_del_rival` en `datos/partida.json`.
  `mapa.gd` reparte las paradas del camino. En qué rondas las hay sin combate, lo que cuestan, el premio del combate difícil
  y cuántos escuadrones suben de nivel (`refuerzo`) también están en `datos/partida.json`. Se dibuja en `juego/vista_mapa.gd`.
  Los avisos de la primera partida están en `juego/guia.gd` (para añadir uno, otro diccionario en `_crear_pasos()`) y las
  ofertas de su primera ronda, en `tienda_guiada`, también en `datos/partida.json`.
- `vista/`: dibuja lo que calcula `combate/`. El escenario es `pradera.gd` (plantas y piedras) y `suelo.gdshader` (el
  tablero); sus texturas salen de `vista/texturas/generar.py`.
  Lo que se mueve en ella es `vida_de_fondo.gd` (polen, mariposas y pájaro) y `pisadas.gd` (la hierba que apartan los bichos).
  `estilizado.gd` dice qué estilo se ve y de dónde salen sus modelos y pinturas: `modelos/estilizado/`. Se generan con
  `modelos/estilizado/fuente/pinta.py` a partir de los de `modelos/`, así que hay que volver a pasarlo (`python3 pinta.py mantis ..`)
  si cambia un modelo o una animación. La mariquita se diseñó ya en este estilo y no pasa por ahí: su modelo solo está en `modelos/estilizado/`, y
  sus movimientos de base salen de `modelos/fuente/mariquita.py`. La hormiga obrera estilizada también es un diseño aparte, sin lanza: tras volver a exportarla
  hay que pasar `modelos/estilizado/fuente/hormiga_obrera.py`, que le escribe todas las animaciones (la realista sigue con las suyas). Los colores de cada criatura están en `PAL` y lo que se agranda, en `ESC`.
  Los efectos de golpes y habilidades son `efectos.gd` y `efectos.gdshader`.
  Al morir, los bichos se rompen: `rotura.gd` parte la malla de cualquier modelo por los huesos (lista `CORTES`) y
  `golpe.gd` averigua con qué, por dónde y hacia dónde le ha dado el último golpe, según el punto por el que pasa el arma en la animación de quien ataca. `pedazos.gd` lleva la física: corta las articulaciones por las que pasa el arma y deja caer lo demás como un cuerpo articulado. Los restos y las manchas se quedan hasta el siguiente combate. Un modelo nuevo no necesita nada especial si nombra los huesos como los demás.
- `sonido/`: música y efectos. Volúmenes, límites y qué suena en cada ataque se cambian en `datos/efectos.json`. Para
  sustituir un sonido, pon otro `.wav` con el mismo nombre. Origen y licencias, en `sonido/LICENCIAS.md`.
- `modelos/fuente/`: los tres ataques de cada criatura, distintos según su cuerpo, salen de `ataques.py`: se cambian allí sus
  poses y se regeneran con `python3 modelos/fuente/ataques.py mantis` (solo necesita numpy; no toca la malla ni las otras
  animaciones). Esperar, andar y recibir un golpe (cuatro: de frente, por la espalda y por cada lado) salen de `movimientos.py`,
  y la animación de cada habilidad, de `habilidades.py`; los gestos mientras espera y la celebración, de `gestos.py`. Todos se usan igual. Hasta dónde dobla cada articulación, qué parte del
  cuerpo arranca antes y cuáles van sueltas está en `articulaciones.py`, y vale para todos. Los de las figuras provisionales
  están en `vista/animaciones.gd`. `vista/ataques.gd` alterna los ataques en combate, y en `otros_ataques` de
  `datos/efectos.json` se dice cuáles suenan distinto que el de `ataques`. El hilo de la araña es `vista/hilos.gd`.
- `juego/`: la pantalla de juego y la prueba de rendimiento.
- `modelos/`: los modelos definitivos. Con dejar aquí `<tipo de unidad>.glb`, el juego lo usa (requisitos en `vista/modelos.gd`).
- `pruebas/`: combate, partida, guardado, sonido, vida de fondo, muertes en pedazos e interfaz , además del estilo (`pruebas_*.gd`). Se lanzan sin ventana, por ejemplo `godot --headless --path . --script res://pruebas/pruebas_partida.gd`.
  `simulador.gd` juega partidas solo y dice qué unidades y rondas están descompensadas.

## Qué falta

- Solo un rival tiene jefe grande. Los otros cuatro sacan una unidad normal con más nivel. El titán usa el modelo del rinoceronte agrandado, con un
  cuerno añadido, hasta que exista `modelos/titan_hercules.glb`.
- La hormiga obrera, la libélula, el escarabajo rinoceronte, el escorpión, la mantis, la araña tejedora, la avispa, el saltamontes, el ciempiés, el milpiés y la mariquita usan su modelo de Blender. La hormiga soldado, la hormiga bala y el escarabajo bombardero son figuras provisionales.
- La música y los sonidos son una primera versión, hecha por programa y sin oído humano que la haya revisado.
- El rival solo mira tu ejército para comprar: no mueve sus escuadrones según dónde pones los tuyos.
- El equilibrio se ha ajustado con un jugador automático, no con personas.
