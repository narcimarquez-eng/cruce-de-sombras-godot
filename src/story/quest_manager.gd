extends Node
## Gestor de misión del Capítulo 1: «El Juramento de Piedralta».

signal quest_changed(chapter_title: String, objective_text: String, step: int)
signal skill_awakened(skill_name: String)
signal armor_granted()

enum Step {
	TALK_TORIN,
	INSPECT_STELE,
	DEFEAT_FENROK,
	RETURN_TORIN,
	COMPLETED,
}

const CHAPTER_TITLE := "Cap. I · El Juramento de Piedralta"

var current_step: int = Step.TALK_TORIN
var skill_unlocked: bool = false
var armor_unlocked: bool = false
var fenrok_defeated: bool = false


func get_objective_text() -> String:
	match current_step:
		Step.TALK_TORIN:
			return "Habla con Torin junto a la fuente de Piedralta"
		Step.INSPECT_STELE:
			return "Examina la Estela de los Veladores al este de la plaza"
		Step.DEFEAT_FENROK:
			return "Derrota a Fenrok en el Bosque Sombrío"
		Step.RETURN_TORIN:
			return "Regresa con Torin en Piedralta"
		Step.COMPLETED:
			return "Capítulo completado · Explora el cruce"
	return ""


func advance_to(step: int) -> void:
	if step <= current_step:
		return
	current_step = step
	quest_changed.emit(CHAPTER_TITLE, get_objective_text(), current_step)


func on_torin_talked() -> void:
	if current_step == Step.TALK_TORIN:
		advance_to(Step.INSPECT_STELE)
	elif current_step == Step.RETURN_TORIN:
		if not armor_unlocked:
			armor_unlocked = true
			armor_granted.emit()
		advance_to(Step.COMPLETED)


func on_stele_inspected() -> void:
	if not skill_unlocked:
		skill_unlocked = true
		skill_awakened.emit("Tajo de Ceniza")
	if current_step < Step.DEFEAT_FENROK:
		advance_to(Step.DEFEAT_FENROK)


func on_fenrok_defeated() -> void:
	fenrok_defeated = true
	if current_step < Step.RETURN_TORIN:
		advance_to(Step.RETURN_TORIN)


func reset_chapter() -> void:
	current_step = Step.TALK_TORIN
	skill_unlocked = false
	armor_unlocked = false
	fenrok_defeated = false
	quest_changed.emit(CHAPTER_TITLE, get_objective_text(), current_step)
