class_name DialogueData
extends Resource
## Recurso modular de diálogo con soporte de nodos lineales y elecciones ramificadas.

@export var speaker_name: String = "Bram"
@export var speaker_title: String = "Guarda del Cruce de Umbría"
## Cada nodo: { "text": String, "next": int (-1 cierra), "choices": Array[Dictionary] }
## Cada elección: { "label": String, "next": int }
@export var nodes: Array[Dictionary] = []


static func create_bram_dialogue(already_met: bool) -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Bram"
	data.speaker_title = "Guarda del Cruce de Umbría"

	if already_met:
		data.nodes = [
			{
				"text": "Sigues en pie, forastero. El ocaso no perdona en este cruce. ¿Qué necesitas saber?",
				"next": -1,
				"choices": [
					{"label": "1. ¿Qué acecha en el Bosque Sombrío?", "next": 1},
					{"label": "2. Háblame de la Aldea de Umbría.", "next": 2},
					{"label": "3. Nada más, seguiré alerta.", "next": -1},
				],
			},
			{
				"text": "Un lobo demoníaco llamado Fenrok ronda entre los robles al este del cruce. Tiene grietas de fuego en el lomo... Nadie se atreve a seguir el sendero solo.",
				"next": 3,
				"choices": [],
			},
			{
				"text": "Aldea de Umbría resiste tras el muro bajo. Las familias trancan las puertas al caer el sol y solo nos queda este empedrado para vigilar el camino.",
				"next": 3,
				"choices": [],
			},
			{
				"text": "Mantén la espada a mano y no te confíes con la niebla. Si necesitas refugio, el farol de la plaza sigue encendido.",
				"next": -1,
				"choices": [
					{"label": "1. Preguntar por otro asunto.", "next": 0},
					{"label": "2. Gracias, Bram.", "next": -1},
				],
			},
		]
	else:
		data.nodes = [
			{
				"text": "Alto ahí, viajero... Ah, perdona mi recelo. Llevas acero digno de un caballero, y en este cruce hace días que no llegan buenas noticias.",
				"next": 1,
				"choices": [],
			},
			{
				"text": "Soy Bram, guarda del camino. El anochecer cae rápido sobre Umbría y el bosque ha vuelto a murmurar. ¿Qué te trae por aquí?",
				"next": -1,
				"choices": [
					{"label": "1. ¿Qué ocurre en el Bosque Sombrío?", "next": 2},
					{"label": "2. ¿Es segura la Aldea de Umbría?", "next": 3},
					{"label": "3. Solo estoy de paso.", "next": 4},
				],
			},
			{
				"text": "Una bestia demoníaca con grietas de fuego ronda entre los robles al este del cruce. Lo llaman Fenrok... Alza el escudo antes de que salte.",
				"next": 5,
				"choices": [],
			},
			{
				"text": "De momento sí. Levantamos el muro de piedra y encendimos los faroles de la plaza, pero el miedo pesa más que el hierro cuando cae la niebla.",
				"next": 5,
				"choices": [],
			},
			{
				"text": "Nadie pasa de largo por Umbría sin que la noche le ponga a prueba. Si decides quedarte, hallarás un respiro junto a la fuente.",
				"next": -1,
				"choices": [],
			},
			{
				"text": "Si te adentras hacia el bosque, protege tu flanco izquierdo y aprovecha la calzada para maniobrar. ¿Deseas preguntar algo más?",
				"next": -1,
				"choices": [
					{"label": "1. Volver a las preguntas.", "next": 1},
					{"label": "2. Iré con cuidado, Bram.", "next": -1},
				],
			},
		]

	return data
