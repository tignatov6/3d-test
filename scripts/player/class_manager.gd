extends Node
class_name ClassManager

signal level_up(new_level)

# Синхронизируемые переменные
var xp: int = 0
var level: int = 1

@export var current_class_data: PlayerClassData

func add_xp(amount: int):
	if not multiplayer.is_server(): 
		return # Только сервер меняет XP
	xp += amount
	if xp >= 100 * level:
		level += 1
		xp = 0
		level_up.emit(level)
