class_name Catalog
extends RefCounted
## Данные объектов игры. Деньги — тыс. $, время — секунды на скорости 1x, 60 с = 1 сутки.
## rock — тонны породы на стройку, trucks — скрытые рейсы, power — потребление, upkeep — тыс. $/мин.

const DAY := 60.0

const GROUPS := {
	"base": "Подземные залы",
	"cover": "Прикрытие",
	"legal": "Легальный бизнес",
}

## Без этих объектов база не считается готовой (по 10% готовности за каждый).
const REQUIRED: Array[String] = [
	"camo", "tunnel", "garage", "hangar", "warehouse",
	"barracks", "canteen", "medbay", "generator", "command",
]

const ORDER: Array[String] = [
	"hangar", "warehouse", "barracks", "canteen", "medbay", "generator", "command",
	"camo", "garage", "exchanger", "snowplow", "logistics", "runway",
	"sto", "crusher", "tunnel",
]

## Постройки отдельных биомов: в свободной игре их нет.
const ITEMS := {
	"sawmill": {
		"name": "Лесопилка", "group": "legal", "requires": [], "hidden": false,
		"desc": "Продаёт лес, который прячет базу. Рубку можно остановить внизу экрана.",
		"levels": [
			{"cost": 60, "time": 20, "rock": 0, "trucks": 0, "power": 1, "upkeep": 1, "income": 6, "effect": "+6 тыс./мин, рубит 4% полога в день по 6 тыс. за процент"},
			{"cost": 90, "time": 26, "rock": 0, "trucks": 0, "power": 1, "upkeep": 1, "income": 8, "effect": "Ещё +8 тыс./мин, рубит 7% в день, вырубка кажется законнее"},
		],
	},
	"nursery": {
		"name": "Лесной питомник", "group": "cover", "requires": [], "hidden": false,
		"desc": "Высаживает взрослые деревья там, где их срубила стройка.",
		"levels": [
			{"cost": 45, "time": 18, "rock": 0, "trucks": 0, "power": 0, "upkeep": 1, "effect": "Полог растёт ещё на 4% в день"},
			{"cost": 70, "time": 24, "rock": 0, "trucks": 0, "power": 0, "upkeep": 1, "effect": "Полог растёт ещё на 4% в день быстрее"},
		],
	},
	"hangar": {
		"name": "Ангар", "group": "base", "requires": ["warehouse"], "hidden": true,
		"desc": "Главный зал на отметке −30 м: техника, краны, ворота.",
		"levels": [
			{"cost": 170, "time": 66, "rock": 130, "trucks": 9, "power": 5, "upkeep": 4, "effect": "Главный зал базы, +10% готовности"},
			{"cost": 150, "time": 45, "rock": 20, "trucks": 6, "power": 3, "upkeep": 2, "effect": "Второй борт и мостовой кран; груз с трассы ускоряет стройку сильнее"},
		],
	},
	"warehouse": {
		"name": "Склад", "group": "base", "requires": [], "hidden": true,
		"desc": "Запас материалов под землёй: меньше рейсов — ровнее баланс транспорта.",
		"levels": [
			{"cost": 60, "time": 34, "rock": 55, "trucks": 4, "power": 2, "upkeep": 1, "effect": "Рейсов снабжения −40%"},
			{"cost": 75, "time": 30, "rock": 10, "trucks": 3, "power": 1, "upkeep": 1, "effect": "Рейсов снабжения −65%"},
		],
	},
	"barracks": {
		"name": "Казарма", "group": "base", "requires": [], "hidden": true,
		"desc": "Смена живёт внутри горы и не ездит через посты.",
		"levels": [
			{"cost": 55, "time": 30, "rock": 38, "trucks": 3, "power": 2, "upkeep": 2, "effect": "+1 одновременная стройка, скорость +10%"},
			{"cost": 80, "time": 30, "rock": 8, "trucks": 2, "power": 1, "upkeep": 2, "effect": "Ещё +1 стройка, скорость +10%"},
		],
	},
	"canteen": {
		"name": "Столовая", "group": "base", "requires": ["barracks"], "hidden": true,
		"desc": "Своя кухня вместо ежедневных фургонов с едой.",
		"levels": [
			{"cost": 50, "time": 28, "rock": 34, "trucks": 3, "power": 3, "upkeep": 1, "effect": "Рейсов снабжения −25%, скорость +10%"},
			{"cost": 60, "time": 24, "rock": 6, "trucks": 2, "power": 1, "upkeep": 1, "effect": "Скорость стройки ещё +10%"},
		],
	},
	"medbay": {
		"name": "Медблок", "group": "base", "requires": ["barracks"], "hidden": true,
		"desc": "Травмы лечат на месте: скорая у скалы — готовая улика.",
		"levels": [
			{"cost": 55, "time": 28, "rock": 28, "trucks": 3, "power": 2, "upkeep": 1, "effect": "Аварии в забое не создают подозрений"},
			{"cost": 60, "time": 24, "rock": 6, "trucks": 2, "power": 1, "upkeep": 1, "effect": "Аварии случаются вдвое реже и не стоят денег"},
		],
	},
	"generator": {
		"name": "Генераторная", "group": "base", "requires": [], "hidden": true,
		"desc": "Энергия без скачков в городской сети. Греет вентиляцию — нужен теплообменник.",
		"levels": [
			{"cost": 85, "time": 38, "rock": 46, "trucks": 4, "power": 0, "upkeep": 3, "effect": "+12 МВт, тепло из вентиляции"},
			{"cost": 110, "time": 36, "rock": 10, "trucks": 3, "power": 0, "upkeep": 3, "effect": "Всего +26 МВт"},
			{"cost": 150, "time": 40, "rock": 10, "trucks": 3, "power": 0, "upkeep": 3, "effect": "Всего +44 МВт"},
		],
	},
	"command": {
		"name": "Командный пункт", "group": "base", "requires": ["hangar", "generator"], "hidden": true,
		"desc": "Сердце базы. Когда готовность дойдёт до 100%, начнётся генеральная проверка.",
		"levels": [
			{"cost": 210, "time": 70, "rock": 55, "trucks": 6, "power": 7, "upkeep": 4, "effect": "Предупреждение о проверках +10 с, в финале +6 с"},
		],
	},
	"camo": {
		"name": "Маскировка входа", "group": "cover", "requires": [], "hidden": false,
		"desc": "Штольня в скале видна с воздуха, пока её не закроют.",
		"levels": [
			{"cost": 35, "time": 18, "rock": 0, "trucks": 0, "power": 0, "upkeep": 0, "effect": "Заметность входа −65%"},
			{"cost": 70, "time": 26, "rock": 0, "trucks": 0, "power": 1, "upkeep": 0, "effect": "Сдвижная скала: заметность −95%"},
		],
	},
	"garage": {
		"name": "Гараж с подъёмником", "group": "cover", "requires": [], "hidden": true,
		"desc": "Фура заезжает «на ремонт», а платформа уходит на −30 м.",
		"levels": [
			{"cost": 110, "time": 46, "rock": 48, "trucks": 3, "power": 3, "upkeep": 2, "effect": "Допуск баланса +3, рейсы идут через гараж"},
			{"cost": 90, "time": 30, "rock": 0, "trucks": 1, "power": 1, "upkeep": 1, "effect": "Ложный пол: допуск +6, проверка гаража слабее вдвое"},
		],
	},
	"exchanger": {
		"name": "Теплообменник", "group": "cover", "requires": ["generator"], "hidden": false,
		"desc": "Забирает тепло вентиляции и отдаёт его теплице у подножия.",
		"levels": [
			{"cost": 55, "time": 24, "rock": 0, "trucks": 0, "power": 1, "upkeep": 1, "effect": "Тепловой след −55%"},
			{"cost": 75, "time": 28, "rock": 0, "trucks": 0, "power": 1, "upkeep": 0, "income": 6, "effect": "Тепловой след −80%, теплица +6 тыс./мин"},
			{"cost": 110, "time": 32, "rock": 0, "trucks": 0, "power": 1, "upkeep": 0, "income": 4, "effect": "Тепловой след −93%, теплица ещё +4 тыс./мин"},
		],
	},
	"snowplow": {
		"name": "Снегоуборочная техника", "group": "cover", "requires": [], "hidden": false,
		"desc": "Чистит трассу и заодно стирает следы у скалы.",
		"levels": [
			{"cost": 40, "time": 16, "rock": 0, "trucks": 0, "power": 0, "upkeep": 1, "income": 4, "effect": "Следы на снегу −70%, подряд +4 тыс./мин"},
			{"cost": 55, "time": 18, "rock": 0, "trucks": 0, "power": 0, "upkeep": 1, "income": 4, "effect": "Следы −95%, снег не создаёт пробок"},
		],
	},
	"logistics": {
		"name": "Логистика и велодорожка", "group": "cover", "requires": [], "hidden": false,
		"desc": "Живой поток людей и грузов, в котором теряются лишние рейсы.",
		"levels": [
			{"cost": 60, "time": 24, "rock": 0, "trucks": 0, "power": 0, "upkeep": 1, "income": 6, "effect": "Велодорожка и веломаршрут: допуск баланса +2, +6 тыс./мин"},
			{"cost": 130, "time": 34, "rock": 0, "trucks": 0, "power": 1, "upkeep": 2, "income": 12, "effect": "Контейнерный терминал: допуск +5, +12 тыс./мин"},
		],
	},
	"runway": {
		"name": "Посадка на трассу", "group": "cover", "requires": ["tunnel"], "hidden": false,
		"desc": "Складные отбойники и огни: шоссе на минуту становится полосой.",
		"levels": [
			{"cost": 120, "time": 32, "rock": 0, "trucks": 0, "power": 1, "upkeep": 1, "effect": "Действие «Принять борт»: груз без рейсов через посты"},
		],
	},
	"sto": {
		"name": "СТО и дорожный сервис", "group": "legal", "requires": [], "hidden": false,
		"desc": "Заправка и ремонт: деньги и законный повод для грузовиков.",
		"levels": [
			{"cost": 60, "time": 20, "rock": 0, "trucks": 0, "power": 1, "upkeep": 0, "income": 16, "effect": "+16 тыс./мин, допуск баланса +1"},
			{"cost": 110, "time": 28, "rock": 0, "trucks": 0, "power": 1, "upkeep": 0, "income": 14, "effect": "Мойка и боксы: ещё +14 тыс./мин"},
			{"cost": 190, "time": 36, "rock": 0, "trucks": 0, "power": 1, "upkeep": 0, "income": 18, "effect": "Кафе и мотель: ещё +18 тыс./мин"},
		],
	},
	"crusher": {
		"name": "Камнедробилка", "group": "legal", "requires": [], "hidden": false,
		"desc": "Превращает улику в товар: порода уезжает как щебень.",
		"levels": [
			{"cost": 65, "time": 22, "rock": 0, "trucks": 0, "power": 1, "upkeep": 1, "income": 5, "effect": "Перерабатывает 22 т/мин, допуск отвала +25 т"},
			{"cost": 100, "time": 28, "rock": 0, "trucks": 0, "power": 1, "upkeep": 1, "income": 6, "effect": "45 т/мин, допуск +50 т"},
			{"cost": 150, "time": 34, "rock": 0, "trucks": 0, "power": 1, "upkeep": 1, "income": 7, "effect": "80 т/мин, допуск +75 т"},
		],
	},
	"tunnel": {
		"name": "Сквозной тоннель", "group": "legal", "requires": [], "hidden": false,
		"desc": "Официальная стройка века: объясняет отвалы и пропускает трассу сквозь гору.",
		"levels": [
			{"cost": 150, "time": 60, "rock": 110, "trucks": 0, "power": 1, "upkeep": 1, "income": 18, "effect": "Плата за проезд +18 тыс./мин, допуск отвала +40 т, меньше пробок"},
			{"cost": 160, "time": 34, "rock": 15, "trucks": 0, "power": 1, "upkeep": 1, "income": 14, "effect": "Освещение и сервисная зона: +14 тыс./мин, пробок ещё меньше"},
		],
	},
}


static var _sums := {} # накопленные суммы: поле -> объект -> по уровням


static func item(id: String) -> Dictionary:
	return ITEMS[id]


static func max_level(id: String) -> int:
	return (ITEMS[id]["levels"] as Array).size()


## Данные уровня (1..max).
static func level(id: String, lvl: int) -> Dictionary:
	return ITEMS[id]["levels"][lvl - 1]


## Сумма поля по всем построенным уровням объекта.
static func sum_field(id: String, lvl: int, field: String) -> float:
	if lvl <= 0:
		return 0.0
	var by_id: Dictionary = _sums.get_or_add(field, {})
	if not by_id.has(id):
		var acc: Array[float] = [0.0]
		for l: Dictionary in ITEMS[id]["levels"]:
			acc.append(acc[-1] + float(l.get(field, 0)))
		by_id[id] = acc
	return by_id[id][lvl]
