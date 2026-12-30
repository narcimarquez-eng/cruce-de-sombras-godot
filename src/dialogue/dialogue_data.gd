class_name DialogueData
extends Resource
## Recurso modular de diálogo ramificado en español para el Capítulo 1: «El Juramento de Piedralta».

@export var speaker_name: String = "Torin"
@export var speaker_title: String = "Herrero de Piedralta"
## Cada nodo: { "text": String, "next": int (-1 cierra), "choices": Array[Dictionary] }
@export var nodes: Array[Dictionary] = []


static func create_torin_dialogue(step: int) -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Torin"
	data.speaker_title = "Herrero de Piedralta"

	match step:
		QuestManager.Step.TALK_TORIN:
			data.nodes = [
				{
					"text": "Kaelen, al fin despiertas. Anoche se apagó el Brasero del Juramento y el aire del bosque huele a ceniza y azufre.",
					"next": 1,
					"choices": [],
				},
				{
					"text": "Una bestia llamada Fenrok ha descendido por el sendero del este. Antes de salir a enfrentarla, escucha lo que dejó escrito Alden en la Estela de los Veladores.",
					"next": -1,
					"choices": [
						{"label": "1. ¿Dónde está la Estela?", "next": 2},
						{"label": "2. ¿Qué es el Brasero del Juramento?", "next": 3},
						{"label": "3. Iré de inmediato.", "next": -1},
					],
				},
				{
					"text": "Junto al muro bajo de piedra, saliendo de la plaza hacia el cruce. Toca sus runas: tu sangre siempre ha sabido despertar lo que guarda.",
					"next": -1,
					"choices": [],
				},
				{
					"text": "Durante generaciones mantuvo lejos las sombras del Bosque Sombrío. Si se apagó anoche, no es casualidad: algo está rompiendo la calma del valle.",
					"next": 2,
					"choices": [],
				},
			]
		QuestManager.Step.INSPECT_STELE:
			data.nodes = [
				{
					"text": "La Estela está justo al este de la plaza, frente al muro bajo de piedra. Examínala antes de cruzar al bosque.",
					"next": -1,
					"choices": [],
				},
			]
		QuestManager.Step.DEFEAT_FENROK:
			data.nodes = [
				{
					"text": "Siento el calor de la Estela en tu espada... Has despertado el Tajo de Ceniza. Ve al este del cruce y acaba con Fenrok antes de que entre en Piedralta.",
					"next": -1,
					"choices": [
						{"label": "1. ¿Algún consejo para el combate?", "next": 1},
						{"label": "2. Volveré cuando caiga.", "next": -1},
					],
				},
				{
					"text": "Aléjate cuando brille su placa al atacar, esquiva hacia un lado y responde con un golpe doble o tu Tajo de Ceniza a distancia.",
					"next": -1,
					"choices": [],
				},
			]
		QuestManager.Step.RETURN_TORIN:
			data.nodes = [
				{
					"text": "¡Lo conseguiste, Kaelen! Desde aquí escuché el último aullido de Fenrok. Piedralta puede respirar tranquila esta noche.",
					"next": 1,
					"choices": [],
				},
				{
					"text": "Forjé esta Armadura de Centinela para quien demostrara ser digno del juramento. Llévala con orgullo: el verdadero peligro apenas comienza más allá del cruce.",
					"next": -1,
					"choices": [
						{"label": "1. Aceptar la Armadura de Centinela.", "next": -1},
					],
				},
			]
		_:
			data.nodes = [
				{
					"text": "Esa armadura te sienta como si hubiera nacido para ti, hijo. El camino más allá del Cruce de Sombras espera cuando estés listo.",
					"next": -1,
					"choices": [
						{"label": "1. Seguiré vigilando el valle.", "next": -1},
					],
				},
			]

	return data


static func create_sira_dialogue(step: int) -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Sira"
	data.speaker_title = "Vigía de Piedralta"

	if step >= QuestManager.Step.RETURN_TORIN:
		data.nodes = [
			{
				"text": "El sendero del este vuelve a estar en silencio. Nunca pensé ver caer a una bestia así con una sola espada... Habla con Torin en la plaza, lleva días preparando algo para ti.",
				"next": -1,
				"choices": [],
			},
		]
	elif step == QuestManager.Step.DEFEAT_FENROK:
		data.nodes = [
			{
				"text": "Vaya fulgor llevas ahora en la hoja... Fenrok ronda justo tras este poste, entre los robles del Bosque Sombrío. Que el acero te acompañe, Kaelen.",
				"next": -1,
				"choices": [
					{"label": "1. ¿Qué has visto en el bosque?", "next": 1},
					{"label": "2. Despejaré el camino.", "next": -1},
				],
			},
			{
				"text": "Grietas de fuego bajo el pelaje y una embestida veloz. Cuando se detenga en seco, ¡prepárate para esquivar!",
				"next": -1,
				"choices": [],
			},
		]
	else:
		data.nodes = [
			{
				"text": "No cruces más allá del poste todavía, Kaelen. Una bestia de fuego merodea entre los robles al este. Ve a ver a Torin y examina la Estela antes de enfrentarla.",
				"next": -1,
				"choices": [
					{"label": "1. ¿Qué tal está el camino al oeste?", "next": 1},
					{"label": "2. Entendido, Sira.", "next": -1},
				],
			},
			{
				"text": "Piedralta sigue en pie, aunque todos trancaron las puertas al caer el sol. Mantén encendida la esperanza.",
				"next": -1,
				"choices": [],
			},
		]

	return data


static func create_stele_dialogue(already_inspected: bool) -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Estela de los Veladores"
	data.speaker_title = "Inscripción de Alden"

	if already_inspected:
		data.nodes = [
			{
				"text": "Las runas arden con calma bajo tu mano. El arte «Tajo de Ceniza» sigue despierto en tu espada.",
				"next": -1,
				"choices": [],
			},
		]
	else:
		data.nodes = [
			{
				"text": "«Cuando el Brasero de Piedralta se apague, no huyas de la grieta: corta primero la sombra que la anuncia.» — Juramento de Alden.",
				"next": 1,
				"choices": [],
			},
			{
				"text": "Al rozar la piedra, una brasa dorada recorre tu espada. Has despertado el arte «Tajo de Ceniza» (botón Tajo o [R]/[Clic der]).",
				"next": -1,
				"choices": [
					{"label": "1. Empuñar la espada con fuerza.", "next": -1},
				],
			},
		]

	return data
