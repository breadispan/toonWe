bien necesito diseñar varias narrativas.

La narrativa se animará con software, y se utilizara para probar las capacidades del sistema. Hasta ahora probamos existosamente animaciones  posición, nos faltan ejemplos narrativos apr aprobar escala, y  rotacion.


La tematica tiene que ser infantil, con SINTAXIS tipica de niños de 6 a 9 años.  Debes dar al menos un ejemplo de cada transformacion 

La narrativa puede ser una oracion simple o compleja



Usa la estructura narrativa 
No puedes usar ninguno de estos ejemplos.
N debes copiar la narrativa de los ejemplos. 




_______________________________________________________________
	 __   __   __   __   ___  __   _____
	/__` /  \ /  ` /  ` |__  |__)   | |
	.__/ \__/ \__, \__, |___ |  \  _|_|_


	Usarás para fondo: soccer01.png,soccer02.png,soccer03.png,soccer04.png
para los assets usarás: child.png para el jugador principal y man.png para el resto de jugadores.

la posicion del eje Y debe ser entre "y"=0.6 hasta "y"=0.8
la scale de los sprites debe ser siempre 1.0 y en el caso de bicycle 0.3

los jugadores seben moverse de derecha a izquierda y de derecha a izquierda por pero deben entrar y salir de la pantalla por lo tanto deben moverse siempre de  a "x"=-1.0 a  hasta "x"=1.0 y el final entre 0

debe haber u jugador en el timestamp final ubicado en la derecha en "x"= 0.9"y"=0.6  que aparecerá solo al cargarse el último background soccer04.png en la escena final.
debes agregar al menos 20 jugadores en total de cada tipo
deben avanzar a velocidades distintas ¿puedes hacerlo?

__________________________________________________________________
         __                     
 |__| | / _` |__| |  |  /\  \ / 
 |  | | \__> |  | |/\| /~~\  |
-

usarás para fondo: highway.png
para los assets 

bicyle.png
automobile.png
ambulance.png
bus.png

	La posicion del eje Y debe ser entre "y"=0.6 hasta "y"=0.8
la scale de los sprites debe ser simepre 1.0 y en el caso de bicycle 0.3

Deben moverse de derecha a izquierda por lo tanto el origen de la animacion debe ser  entre la posicion "x"=0.9 y "x"=1.5 y el final entre 0

debes agregar al menos dos de cada tipo
deben avanzar a velocidades distintas ¿puedes hacerlo?
__________________________________________________________________ __     __   __   __  
|__) | |__) |  \ /__` 
|__) | |  \ |__/ .__/ 
-
	1) cada pajaro está presente como instancia de una textura.
	2) cada uno se inicialzia en una sola  entidad, no hace falta agregar mas. 
	3) luego, cada uno tiene su posición inicial.
	4) en cada paso de la timeline la posicion de lospájaros cambia en 5 momentos
		"time": 0.0,
		"time": 0.5,
		"time": 5.0,
		"time": 9.5,
	6 ¿puedes agregar al menos 5 pajaros mas sin dañar el codigo actual respetando el schema o es muy complejo para ti?
	menciona los riesgos para ti de corrupcion y falla:
-
_________________________________________________________________________________
Soccer:
	 __   __   __   __   ___  __  
	/__` /  \ /  ` /  ` |__  |__) 
	.__/ \__/ \__, \__, |___ |  \ 

	crea otro json "we play soccer in school at afternoon"

	imágenes:
	cloud1.png
	cloud2.png
	school_yard.png 
	sun.png, 
	girl.png, 
	man.png 
	woman.png 
	boy.png 
	soccer_ball.png

	para los jugadores la posicion del eje Y debe ser entre "y"=0.85 hasta "y"=0.95 
	para las nubes y el sol  la posicion del eje Y debe ser entre "y"=0.0 hasta "y"=0.3 pueden moverse libremente en x y deben hacerlo

	la scale de los sprites debe ser simepre 1.0 y en el caso de la soccer ball 0.6

	la mitad de los personajes (4) deben moverse de derecha es decir desde "x"=0.0 hasta "x"=0.5  a izquierda hasta el centro de la pantalla 0.5 0.5 y volver  a su posicion original y puen moverse en el eje "y"  en el rango "y"=0.85 hasta "y"=0.95

	la otra mitad de los personajes (4) deben moverse de izquierda a derecha es decir desde "x"=0.95 hasta "x"=0.5   hasta el centro de la pantalla 0.5 0.5 y volver  a su posicion original en el eje "y"  en el rango "y"=0.85 hasta "y"=0.95

	debes agregar al menos dos de cada tipo con excepcion de pelota y sol 
	deben avanzar a velocidades distintas ¿puedes hacerlo?

___________________________________________________

fall:
 ___                
|__   /\  |    |    
|    /~~\ |___ |___ 
-                  

imágenes:
sun
cloud1.png
cloud2.png
back_yard.png 
man.png 
woman.png 
leaf.png
tree.png

crea otro json "walk in the fall"


clouds and sun tienen que estar en eje arriba de backgroundque es z_index = -100 cualquier cosa por encima de eso está bien para "midground"
Tree deberia estar tambien en  midground digamos que seria z_index mismo de anterior
personas deberian estar 
leaves deberian estar en foreground arriba de todo esot seria eje z 2 o 5 ni idea no lo se no se si el json puede poner eso

para las personas la posicion del eje Y debe ser entre "y"=0.55 hasta "y"=0.65 
para las nubes y el sol  la posicion del eje Y debe ser entre "y"=0.0 hasta "y"=0.3 pueden moverse muy lentamente en x y deben hacerlo

la scale de los sprites debe ser simepre 1.0 y en el caso de las hojas  puden ser 0.3

el arbol debe estar en el centro de la pantalla y su escala debe ser 0.8

woman and man  deben moverse de derecha es decir desde "x"=0.0 hasta "x"=0.5  a izquierda hasta el centro de la pantalla 0.5 0.5 y volver  a su posicion original y puen moverse en el eje "y"  en el rango "y"=0.5 hasta "y"=0.7

las hojas deben generarse, nacer  en un rango: desde "x"=0.3 "y"=0.3  hasta "x"=0.4 "y"=0.4  y pueden acabar en caulquier lugar aleatorio de "x"=0.0 "y"=0.0 hasta "x"=0.9 "y"=0.9  necesitamos al menos 20 hojas deben avanzar a velocidades aleatorias distintas 
pudes usar dos posiciones de animacion en el timeline para inicio y fin  no requiers mas dos timelines.
__________________________________________________________________________________________________________________________________


Quédate en poc-godot-runner:
	git checkout poc-godot-runner
Súmale ese commit grande a tu branch:
	git cherry-pick c031d54
Si sale bien, empuja:
	git push origin poc-godot-runner


burbujas
peces
moscas

Una lluvia de hojas que caen del árbol.
Una fila de autos que arrancan simultáneamente.
Un grupo de luces que parpadean en secuencia.
Una nube de polvo que se dispersa por el viento.
Un enjambre de insectos moviéndose en patrones similares.
Un conjunto de monedas que caen al suelo.

un grupo de parguas se abre en lalluvia 
Un grupo de sombrillas que se abren simultáneamente.
Un conjunto de pelotas saltando al mismo tiempo.
Un enjambre de aviones despegando en formación.
Un conjunto de maletas rodando en la misma dirección.
Un grupo de mesas y sillas dispuestas de manera ordenada, moviéndose al unísono.
Un grupo de cajas que se apilan automáticamente.
Varias campanas que suenan juntas.
Una línea de robots que caminan en la misma dirección.

Un grupo de pelotas que saltan al unísono.
Un conjunto de flores que se abren al mismo tiempo.
Varias lámparas que se encienden y apagan de manera sincronizada.
Un montón de hojas secas que se levantan por el viento.

Un grupo de plantas que crecen y se expanden.
Un montón de velas que se encienden al mismo tiempo.
Un conjunto de paraguas que se abren por una ráfaga de viento.

Un conjunto de aspas de molino de viento que giran al unísono, pero con variaciones de velocidad.