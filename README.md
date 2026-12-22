# Auto-battler de insectos: prueba técnica

Hasta 128 bichos (y 192 para comparar) provisionales peleando en 3D, para contestar dos preguntas antes de hacer el juego:
**¿se distinguen?** y **¿va fluido en tu PC?** No hay tienda, sinergias ni mejoras.

## Probarlo en Windows

1. Descarga **Godot 4.8** (Standard, no .NET) de https://godotengine.org/download/archive/4.8-stable/ y descomprímelo. No se instala.
2. Descarga este proyecto (botón verde **Code → Download ZIP**), haz clic derecho sobre el ZIP y elige **Extraer todo**.
3. Abre Godot, pulsa **Importar** y elige el archivo `project.godot` de la carpeta que has extraído.
4. Con el proyecto abierto, pulsa **F5**.

| Tecla | Qué hace |
|---|---|
| 1, 2, 3, 4 | 8 contra 1 · los tres tamaños · máximo, 128 · tamaño anterior, 192 |
| R / N | Repetir exactamente el mismo combate / otro distinto |
| C | Cómo se marca el bando: círculo, suelo iluminado, contorno o cuerpo teñido |
| Tu color / Rival | Elegir el color de cada bando |
| B | Barras de vida: al recibir daño, siempre o una por escuadrón |
| S | Separación entre bichos: amplia o normal |
| T | Modelos detallados (la hormiga de Blender), o figuras sencillas |
| Espacio, rueda del ratón | Pausa, acercar y alejar |
| M | Medir el PC (unos 40 segundos). Copia el resultado para pegarlo en el chat |

## Cómo está organizado

- `datos/`: unidades y ejércitos. Los números se cambian aquí. Distancias en milímetros, tiempos en pasos de 1/20 s.
- `combate/`: las reglas. No sabe nada de gráficos y la misma semilla da siempre el mismo combate.
- `vista/`: dibuja lo que calcula `combate/`.
- `modelos/`: los modelos definitivos. Con dejar aquí `<tipo de unidad>.glb`, el juego lo usa (requisitos en `vista/modelos.gd`).
- `medidor.gd`: la medición de rendimiento.
- `pruebas/`: `godot --headless --path . --script res://pruebas/pruebas_combate.gd`

## Qué no mide

Las hormigas ya son un modelo de Blender con esqueleto, texturas y animaciones. Las demás criaturas son figuras
provisionales sin texturas, y faltan efectos, alas translúcidas y escenario, que también cuestan.
