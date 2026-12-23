class_name Loc
extends RefCounted
## Языки. Тексты «Глубины» лежат отдельно, в assets/lang/deep: чего там нет на языке игрока, то показывается по-английски.
## Исходные строки русские и служат ключами; переводы лежат в assets/lang/<код>.json, полный список ключей в en.json.
## Готовые надписи Godot переводит сам, составные проходят через Loc.t().

const LANGS := {
	"en": "English", "ru": "Русский", "uk": "Українська", "de": "Deutsch", "fr": "Français", "es": "Español",
	"pt": "Português (Brasil)", "it": "Italiano", "pl": "Polski", "tr": "Türkçe", "zh": "简体中文", "ja": "日本語", "ko": "한국어",
}
const CJK := {"zh": "SC", "ja": "JP", "ko": "KR"}


static var EN := {}
static var _cur := "en"
static var _tables := {}
static var _lower := {}
static var _fonts: Array[Font] = []


## Включает язык; пустая строка — язык системы, а если его нет в списке, английский.
static func setup(locale := "") -> void:
	if _tables.is_empty():
		_register()
	if not LANGS.has(locale):
		locale = closest(OS.get_locale())
	_cur = locale
	_lower.clear()
	for k: String in EN:
		_lower[k.to_lower()] = low(_tables[locale][k], locale)
	_set_fallbacks(locale)
	TranslationServer.set_locale(locale)
	DisplayServer.window_set_title(_tables[locale]["Объект-30: Под горой"])


## Код системы вида «pt_PT»: точное совпадение, потом язык, потом английский.
static func closest(system: String) -> String:
	var base := system.get_slice("_", 0).get_slice("-", 0)
	for code: String in [system, base, "ru" if base in ["be", "kk"] else "en"]:
		if LANGS.has(code):
			return code
	return "en"


static func _register() -> void:
	EN = (load("res://assets/lang/en.json") as JSON).data.duplicate()
	var deep := _deep("en")
	EN.merge(deep)
	for code: String in LANGS:
		var table := {}
		if code == "ru":
			for k in EN:
				table[k] = k
		elif code == "en":
			table = EN
		else:
			table = (load("res://assets/lang/%s.json" % code) as JSON).data.duplicate()
			table.merge(_deep(code))
			table.merge(deep)
		_tables[code] = table
		# Русский тоже регистрируем: без него Godot подставляет английский как запасной.
		var tr_x := Translation.new()
		tr_x.locale = code
		for k: String in EN:
			tr_x.add_message(k, table[k])
		for i in range(1, 12):
			tr_x.add_message("−%d м" % (i * 10), table["−%d м"] % (i * 10))
		TranslationServer.add_translation(tr_x)


static func _deep(code: String) -> Dictionary:
	var file := "res://assets/lang/deep/%s.json" % code
	return (load(file) as JSON).data if ResourceLoader.exists(file) else {}


## Иероглифы берём из урезанных Noto: первым идёт шрифт текущего языка, у одних и тех же знаков разные начертания.
static func _set_fallbacks(locale: String) -> void:
	var order := CJK.keys()
	order.sort_custom(func(a: String, _b: String) -> bool: return a == locale)
	var list: Array[Font] = []
	for code: String in order:
		list.append(load("res://assets/fonts/NotoSans%s-subset.ttf" % CJK[code]))
	_fonts = [load("res://assets/fonts/Inter-Regular.otf"), load("res://assets/fonts/Inter-SemiBold.otf")]
	for f in _fonts:
		f.fallbacks = list


static func current() -> String:
	return _cur


## Строчные внутри фразы. В немецком существительные остаются с большой буквы, в турецком свои пары I/ı и İ/i.
static func low(s: String, locale := current()) -> String:
	if locale == "de":
		return s
	if locale == "tr":
		s = s.replace("İ", "i").replace("I", "ı")
	return s.to_lower()


static func up(s: String) -> String:
	if current() == "tr":
		s = s.replace("i", "İ")
	return s.to_upper()


## Число с разделителем тысяч, принятым в языке.
static func num(v: float) -> String:
	var n := roundi(v)
	var s := str(absi(n))
	var gap: String = {"en": ",", "zh": ",", "ja": ",", "ko": ",", "de": ".", "es": ".", "pt": ".", "it": ".", "tr": "."}.get(current(), "\u00a0")
	for i in range(s.length() - 3, 0, -3):
		s = s.insert(i, gap)
	return ("−" if n < 0 else "") + s


static func percent(v: float) -> String:
	match current():
		"tr": return "%%%d" % roundi(v)
		"de", "fr": return "%d\u00a0%%" % roundi(v)
	return "%d%%" % roundi(v)


static func t(s: String) -> String:
	if s == "":
		return s
	var table: Dictionary = _tables[current()]
	if table.has(s):
		return table[s]
	if _lower.has(s):
		return _lower[s]
	# «Щебень, 50 т» -> «Щебень, %d т»
	var re := RegEx.create_from_string("\\d+")
	var nums: Array = re.search_all(s).map(func(m: RegExMatch) -> int: return m.get_string().to_int())
	var key := re.sub(s, "%d", true)
	if not nums.is_empty() and table.has(key):
		return table[key] % nums
	# «Сначала: Склад» -> «Сначала: %s»
	var cut := s.find(": ")
	if cut > 0 and table.has(s.left(cut) + ": %s"):
		return table[s.left(cut) + ": %s"] % t(s.substr(cut + 2))
	# «Саша Гром»: имя и фамилия переводятся порознь.
	var gap := s.find(" ")
	if gap > 0 and table.has(s.left(gap)) and table.has(s.substr(gap + 1)):
		return "%s %s" % [table[s.left(gap)], table[s.substr(gap + 1)]]
	return s


## Запись журнала: шаблон и значения хранятся отдельно, поэтому язык можно менять на лету.
static func entry(e: Dictionary) -> String:
	var args: Array = e.get("args", [])
	if args.is_empty():
		return t(e["text"])
	return t(e["text"]) % args.map(func(a: Variant) -> Variant: return t(a) if a is String else DeepRules.gain_text(a) if a is Dictionary else a)


## Сжимает надпись на сцене, если перевод шире отведённого места.
static func fit(l: Label3D, text: String, height: float, width: float) -> void:
	var w := l.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * height / l.font_size
	l.pixel_size = height / l.font_size * minf(1.0, width / maxf(w, 0.01))
