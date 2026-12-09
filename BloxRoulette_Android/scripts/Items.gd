extends RefCounted
class_name ItemDatabase

# Ported from Blox_Roulette_3D_v21.lua. Effects are fictional game mechanics.
const ITEMS := {
	"magnifying_glass": {"name": "Лупа", "description": "Показывает тип текущего патрона."},
	"screwdriver": {"name": "Отвёртка", "description": "Извлекает текущий патрон без потери хода."},
	"handsaw": {"name": "Ножовка", "description": "Следующий выстрел наносит 2 урона."},
	"handcuffs": {"name": "Наручники", "description": "Противник пропускает следующий ход."},
	"cigarettes": {"name": "Сигареты", "description": "Восстанавливают 1 единицу здоровья."},
	"inverter": {"name": "Реверсер", "description": "Меняет тип текущего патрона на противоположный."},
	"burner_phone": {"name": "Телефон", "description": "Показывает случайный следующий патрон."},
	"expired_medicine": {"name": "Просроченные таблетки", "description": "50% шанс: +2 или −2 здоровья."},
	"adrenaline": {"name": "Адреналин", "description": "Крадёт случайный предмет Дилера и сразу применяет его."}
}

static func get_name(item_id: String) -> String:
	return str(ITEMS.get(item_id, {}).get("name", item_id))
