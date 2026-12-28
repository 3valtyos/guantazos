class_name Ataque
extends RefCounted
## Un golpe en camino hacia el jugador.

var enemigo: Node
var lado := "derecha"  ## derecha, izquierda, alto, bajo
var tecla := "A"
var t_impacto := 0.0  ## momento (reloj de juego de la pelea) en que llega
var resuelto := ""  ## "", "esquivado" o "fallado"
var pos_jugador_inicio := Vector3.ZERO
var dano := 8.0
var especial := ""  ## agarre, vaso, botellazo...
## Amago ([DOC] «Los amagos»): parece un golpe pero no llega. Lo correcto es
## no pulsar nada; si se pulsa una dirección, el enemigo mete el combo entero.
var amago := false
## Combos del campeón: solo se puede esquivar el golpe al que le toca (los
## siguientes se ven en la fila, pero aún no cuentan).
var abierto := true


func _init(e: Node, l: String, impacto: float, d: float) -> void:
	enemigo = e
	lado = l
	tecla = Dificultad.tecla_para(l)
	t_impacto = impacto
	dano = d
