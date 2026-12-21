class_name Loc
extends RefCounted
## Языки. Исходные строки русские и служат ключами; английские лежат здесь, остальные в assets/lang.
## Готовые надписи Godot переводит сам, составные проходят через Loc.t().

const LANGS := {
	"en": "English", "ru": "Русский", "uk": "Українська", "de": "Deutsch", "fr": "Français", "es": "Español",
	"pt": "Português (Brasil)", "it": "Italiano", "pl": "Polski", "tr": "Türkçe", "zh": "简体中文", "ja": "日本語", "ko": "한국어",
}
const CJK := {"zh": "SC", "ja": "JP", "ko": "KR"}

const EN := {
	"Объект-30: Под горой": "Object-30: Under the Mountain",
	# --- объекты ---
	"Ангар": "Hangar", "Склад": "Warehouse", "Казарма": "Barracks", "Столовая": "Canteen", "Медблок": "Medbay",
	"Генераторная": "Generator hall", "Командный пункт": "Command center", "Маскировка входа": "Entrance camouflage",
	"Гараж с подъёмником": "Garage with a lift", "Теплообменник": "Heat exchanger", "Снегоуборочная техника": "Snowplows",
	"Логистика и велодорожка": "Logistics and bike path", "Посадка на трассу": "Highway airstrip",
	"СТО и дорожный сервис": "Service station", "Камнедробилка": "Stone crusher", "Сквозной тоннель": "Highway tunnel",
	"Главный зал на отметке −30 м: техника, краны, ворота.": "The main hall at −30 m: vehicles, cranes, blast doors.",
	"Запас материалов под землёй: меньше рейсов — ровнее баланс транспорта.": "Supplies kept underground: fewer truck runs, a cleaner traffic balance.",
	"Смена живёт внутри горы и не ездит через посты.": "The crew lives inside the mountain and never passes the checkpoints.",
	"Своя кухня вместо ежедневных фургонов с едой.": "Your own kitchen instead of daily food vans.",
	"Травмы лечат на месте: скорая у скалы — готовая улика.": "Injuries are treated on site. An ambulance at a cliff is evidence.",
	"Энергия без скачков в городской сети. Греет вентиляцию — нужен теплообменник.": "Power without spikes in the city grid. It heats the vent, so plan a heat exchanger.",
	"Сердце базы. Когда готовность дойдёт до 100%, начнётся генеральная проверка.": "The heart of the base. At 100% readiness the final audit begins.",
	"Штольня в скале видна с воздуха, пока её не закроют.": "The mine entrance can be seen from the air until you cover it.",
	"Фура заезжает «на ремонт», а платформа уходит на −30 м.": "A truck pulls in “for repairs” and the platform drops to −30 m.",
	"Забирает тепло вентиляции и отдаёт его теплице у подножия.": "Takes heat from the vent and feeds it to a greenhouse below.",
	"Чистит трассу и заодно стирает следы у скалы.": "Clears the highway and wipes the tracks near the cliff.",
	"Живой поток людей и грузов, в котором теряются лишние рейсы.": "A busy flow of people and cargo that hides extra runs.",
	"Складные отбойники и огни: шоссе на минуту становится полосой.": "Folding barriers and lights turn the highway into a runway for a minute.",
	"Заправка и ремонт: деньги и законный повод для грузовиков.": "Fuel and repairs: money, and a legal reason for trucks to stop.",
	"Превращает улику в товар: порода уезжает как щебень.": "Turns evidence into goods: your rock leaves as gravel.",
	"Официальная стройка века: объясняет отвалы и пропускает трассу сквозь гору.": "An official megaproject: it explains the spoil heaps and takes the highway through the mountain.",
	# --- эффекты ---
	"Главный зал базы, +10% готовности": "Main hall, +10% readiness",
	"Второй борт и мостовой кран; груз с трассы ускоряет стройку сильнее": "Second jet and a bridge crane; airlifted cargo speeds up work even more",
	"Рейсов снабжения −40%": "Supply runs −40%", "Рейсов снабжения −65%": "Supply runs −65%",
	"+1 одновременная стройка, скорость +10%": "+1 parallel project, build speed +10%",
	"Ещё +1 стройка, скорость +10%": "Another +1 project, build speed +10%",
	"Рейсов снабжения −25%, скорость +10%": "Supply runs −25%, build speed +10%",
	"Скорость стройки ещё +10%": "Build speed another +10%",
	"Аварии в забое не создают подозрений": "Digging accidents raise no suspicion",
	"Аварии случаются вдвое реже и не стоят денег": "Accidents are half as frequent and cost nothing",
	"+12 МВт, тепло из вентиляции": "+12 MW, heat from the vent", "Всего +26 МВт": "+26 MW in total", "Всего +44 МВт": "+44 MW in total",
	"Предупреждение о проверках +8 с": "+8 s of warning before inspections",
	"Заметность входа −65%": "Entrance visibility −65%", "Сдвижная скала: заметность −95%": "Sliding rock face: visibility −95%",
	"Допуск баланса +3, рейсы идут через гараж": "Traffic tolerance +3, runs go through the garage",
	"Ложный пол: допуск +6, проверка гаража слабее вдвое": "False floor: tolerance +6, garage inspections half as effective",
	"Тепловой след −55%": "Heat signature −55%",
	"Тепловой след −80%, теплица +8 тыс./мин": "Heat signature −80%, greenhouse +$8k/min",
	"Тепловой след −93%, теплица ещё +5 тыс./мин": "Heat signature −93%, greenhouse another +$5k/min",
	"Следы на снегу −70%, подряд +6 тыс./мин": "Snow tracks −70%, road contract +$6k/min",
	"Следы −95%, снег не создаёт пробок": "Tracks −95%, snow no longer causes jams",
	"Велодорожка и веломаршрут: допуск баланса +2, +9 тыс./мин": "Bike path and route: traffic tolerance +2, +$9k/min",
	"Контейнерный терминал: допуск +5, +20 тыс./мин": "Container terminal: tolerance +5, +$20k/min",
	"Действие «Принять борт»: груз без рейсов через посты": "Unlocks “Call a plane”: cargo that skips the checkpoints",
	"+20 тыс./мин, допуск баланса +1": "+$20k/min, traffic tolerance +1",
	"Мойка и боксы: ещё +22 тыс./мин": "Car wash and bays: another +$22k/min",
	"Кафе и мотель: ещё +30 тыс./мин": "Café and motel: another +$30k/min",
	"Перерабатывает 22 т/мин, допуск отвала +25 т": "Processes 22 t/min, spoil tolerance +25 t",
	"45 т/мин, допуск +50 т": "45 t/min, tolerance +50 t", "80 т/мин, допуск +75 т": "80 t/min, tolerance +75 t",
	"Плата за проезд +26 тыс./мин, допуск отвала +40 т, меньше пробок": "Tolls +$26k/min, spoil tolerance +40 t, fewer jams",
	"Освещение и сервисная зона: +20 тыс./мин, пробок ещё меньше": "Lighting and a service area: +$20k/min, even fewer jams",
	# --- причины отказа ---
	"Игра окончена": "The game is over", "Уже строится": "Already under construction", "Максимальный уровень": "Maximum level",
	"Сначала: %s": "Needs: %s", "Все бригады заняты (%d)": "All crews are busy (%d)", "Не хватает денег": "Not enough money",
	# --- улики ---
	"Отвалы породы": "Spoil heaps", "Гора породы у скалы без понятного источника.": "A pile of rock by the cliff with no clear source.",
	"Дробилка, официальный тоннель, брезент перед съёмкой.": "Crusher, the official tunnel, tarps before a flyover.",
	"Баланс транспорта": "Traffic balance", "Въехало заметно больше машин, чем выехало.": "Far more vehicles went in than came out.",
	"Пустые фуры наружу, гараж, склад, логистика.": "Send empty trucks out, build the garage, warehouse and logistics.",
	"Тепло вентиляции": "Vent heat", "Тёплая струя и дым над пустой горой.": "Warm air and smoke above an empty mountain.",
	"Теплообменник, режим тишины перед пролётом.": "Heat exchanger, quiet mode before a flyover.",
	"Пробки": "Traffic jams", "Затор у скалы привлекает патрули.": "A jam by the cliff attracts patrols.",
	"Тоннель, снегоуборщики, не сажать борт при проверке.": "Tunnel, snowplows, no landings during an inspection.",
	"Вход в скале": "Cliff entrance", "Портал штольни виден с воздуха.": "The mine entrance is visible from the air.", "Маскировка входа.": "Entrance camouflage.",
	"Следы на снегу": "Tracks in the snow", "Колея ведёт прямо в скалу.": "Tyre tracks lead straight into the rock.",
	"Снегоуборочная техника, режим тишины.": "Snowplows, quiet mode.",
	"Скачки в сети": "Grid spikes", "Пустая гора потребляет как завод.": "An empty mountain uses power like a factory.", "Генераторная.": "Generator hall.",
	"Подъёмник при проверке": "Lift during an inspection", "Инспектор увидел, как фура уходит под пол.": "The inspector saw a truck sink through the floor.",
	"Режим тишины на время проверки, ложный пол.": "Quiet mode during inspections, a false floor.",
	"Скорая у скалы": "Ambulance at the cliff", "Пострадавшего рабочего вывозили на виду у всех.": "An injured worker was carried out in plain sight.", "Медблок.": "Medbay.",
	"Борт на трассе": "Plane on the highway", "Посадку на шоссе засняли.": "The highway landing was caught on camera.",
	"Принимать борт только без проверок.": "Only call a plane when nobody is watching.",
	"Спутниковая съёмка": "Satellite pass", "Снимки чистые": "The images are clean",
	"Облёт дроном": "Drone flyover", "Дрон ничего не нашёл": "The drone found nothing",
	"Проверка гаража": "Garage inspection", "Инспектор уехал ни с чем": "The inspector left empty-handed",
	# --- журнал ---
	"Проходка штольни закончена. Начните с легального дохода и маскировки входа": "The mine entrance is dug. Start with legal income and camouflage",
	"Пошёл снег: колея у скалы станет заметной": "It is snowing: tracks by the cliff will show",
	"Готово: %s, ур. %d": "Finished: %s, level %d", "Стройка: %s, ур. %d": "Building: %s, level %d",
	"Травма в забое: скорую видели у скалы": "Digging accident: an ambulance was seen at the cliff",
	"Травма в забое: медблок справился": "Digging accident: the medbay handled it", "Мелкая травма: медблок справился": "Minor injury: the medbay handled it",
	"Режим тишины: проходка и подъёмник остановлены": "Quiet mode: digging and the lift are stopped", "Режим тишины снят": "Quiet mode is off",
	"Три пустые фуры выехали мимо поста": "Three empty trucks drove out past the checkpoint",
	"Отвалы накрыты брезентом на %d с": "Spoil heaps are covered for %d s",
	"Борт принят: стройки ускорены на %d%%": "Plane received: projects sped up by %d%%",
	"Посадку на трассу засняли во время проверки": "The landing was filmed during an inspection",
	"Контракт выполнен: %s (+%d тыс. ₽)": "Contract done: %s (+$%dk)", "Контракт сорван: %s (−%d тыс. ₽)": "Contract failed: %s (−$%dk)",
	"Новый контракт: %s (%d тыс. ₽)": "New contract: %s ($%dk)", "Контракт взят: %s": "Contract taken: %s",
	"%s (+%d%%)": "%s (+%d%%)", "%s (−5%%)": "%s (−5%%)", "%s началась": "%s has begun", "Облёт дроном начался": "The drone flyover has begun",
	"Предупреждение: %s через %d с": "Warning: %s in %d s", "%s: главная улика — %s (+%d%%)": "%s: main evidence is %s (+%d%%)",
	"Готовность 100%. Началась генеральная проверка: переживите четыре инспекции подряд": "Readiness 100%. The final audit has begun: survive four inspections in a row",
	"День %d, %02d:%02d": "Day %d, %02d:%02d",
	# --- контракты ---
	"Ремонт обочин": "Shoulder repairs", "Сервис автопарка": "Fleet service", "Щебень, %d т": "Gravel, %d t",
	"Транзитная колонна": "Transit convoy", "Расчистка перевала": "Clear the pass",
	"В работе (%d из 2)": "In progress (%d of 2)", "Предложения": "Offers",
	"Новых пока нет. СТО, дробилка и тоннель открывают более дорогие.": "Nothing new yet. The service station, crusher and tunnel unlock better ones.",
	"%s, осталось %d с": "%s, %d s left", "%.0f из %.0f т": "%.0f of %.0f t", "Идёт": "Under way",
	"Срок %d с. Предложение исчезнет через %d с": "Takes %d s. The offer expires in %d s", "+%d тыс. ₽": "+$%dk", "Взять": "Accept",
	# --- панели ---
	"Бюджет, тыс. ₽": "Budget, $k", "Доход в минуту": "Income per minute", "Время": "Time", "Готовность базы %d%%": "Base readiness %d%%",
	"Подозрение %d%%": "Suspicion %d%%", "без изменений": "steady", "%s%.0f%% в минуту": "%s%.0f%% per minute", "Пауза": "Pause", "Пробел": "Space", "Меню": "Menu",
	"Стройка": "Build", "Бизнес": "Business", "Прикрытие": "Cover", "Залы": "Halls", "Подземные залы": "Underground halls", "Легальный бизнес": "Legal business",
	"Бригады %d из %d": "Crews %d of %d", "Стоит: режим тишины": "On hold: quiet mode", "Осталось %d с": "%d s left", "Построено полностью": "Fully built",
	"%d тыс. ₽, %d с": "$%dk, %d s", "Построить: ": "Build: ", "Улучшить: ": "Upgrade: ", "Построить": "Build it", "Улучшить": "Upgrade",
	"%s: %d тыс. ₽": "%s: $%dk", "%s, ур. %d": "%s, level %d", "Сейчас: ": "Now: ", "Не построено": "Not built", "Строится, %d%%": "Building, %d%%", "Максимум": "Maximum",
	"Показать": "Show", "Улики": "Evidence", "Контракты": "Contracts", "Журнал": "Log", "Поможет: ": "What helps: ",
	"Въехало %d, выехало %d. Перекос %.0f при допуске %.0f\nОтвал %.0f т при допуске %.0f т\nЭнергия %.0f из %.0f МВт": "%d in, %d out. Imbalance %.0f, tolerance %.0f\nSpoil %.0f t, tolerance %.0f t\nPower %.0f of %.0f MW",
	"Разрез базы": "Base cutaway", "Поверхность и шоссе": "Surface and highway", "Спутник и разведка": "Satellite view",
	"Режим тишины": "Quiet mode", "T. Останавливает проходку, рейсы и подъёмник, остужает вентиляцию": "T. Stops digging, truck runs and the lift, cools the vent",
	"Три машины официально выезжают и выравнивают баланс": "Three trucks officially drive out and even up the balance",
	"Брезент прячет 70% отвала на 45 секунд": "Tarps hide 70% of the spoil for 45 seconds",
	"Ускоряет текущие стройки. Нельзя сажать во время проверки": "Speeds up current projects. Never land during an inspection",
	"Пустые фуры: %d тыс.": "Empty trucks: $%dk", "Фуры через %d с": "Trucks in %d s", "Брезент: %d тыс.": "Tarps: $%dk", "Накрыто, %d с": "Covered, %d s",
	"Принять борт": "Call a plane", "Борт через %d с": "Plane in %d s",
	"%s идёт, ещё %d с": "%s in progress, %d s left", "%s через %d с": "%s in %d s", "Сейчас увидят: ": "They would see: ", "Сейчас смотреть не на что": "Nothing to see right now",
	# --- экраны ---
	"Постройте скрытую базу на отметке −30 м. Снаружи должны видеть только дорожный бизнес.": "Build a hidden base at −30 m. All anyone should see is a roadside business.",
	"Сначала деньги: СТО и дробилка дают законный доход.": "Money first: the service station and crusher bring legal income.",
	"Каждый зал оставляет улики: породу, лишние рейсы, тепло.": "Every hall leaves evidence: rock, extra truck runs, heat.",
	"Перед съёмкой или проверкой включайте режим тишины.": "Switch to quiet mode before a flyover or an inspection.",
	"Новая игра": "New game", "Продолжить": "Continue", "Загрузить": "Load", "Сохранить": "Save", "Выйти": "Quit", "Выйти из игры": "Quit game", "Назад": "Back",
	"Графика": "Graphics", "Низкая": "Low", "Средняя": "Medium", "Высокая": "High", "Язык": "Language", "Музыка": "Music", "Звуки": "Sounds", "Вкл": "On", "Выкл": "Off",
	"Мышь: левая выбирает и двигает, правая вращает, колесо приближает. Пробел — пауза, 1–3 — скорость, F1–F3 — камера, T — тишина, F5 / F9 — быстрое сохранение и загрузка.": "Mouse: left selects and pans, right rotates, wheel zooms. Space pauses, 1–3 set speed, F1–F3 switch the camera, T is quiet mode, F5 / F9 quick save and load.",
	"Сохранить игру": "Save game", "Загрузить игру": "Load game", "Автосохранение": "Autosave", "Слот 1": "Slot 1", "Слот 2": "Slot 2", "Слот 3": "Slot 3",
	": пусто": ": empty", ": %s, подозрение %d%%, %s": ": %s, suspicion %d%%, %s",
	"База готова": "The base is ready", "Генеральная проверка ничего не нашла. Для всех это по-прежнему тоннель, гараж и теплица.": "The final audit found nothing. To everyone else it is still a tunnel, a garage and a greenhouse.",
	"Базу раскрыли": "The base was exposed", "Главная причина: %s. %s": "Main cause: %s. %s", "Партия: %s, готовность %d%%, подозрение %d%%": "This run: %s, readiness %d%%, suspicion %d%%",
	"Откуда бралось подозрение": "Where the suspicion came from", "В следующий раз: ": "Next time: ", "Последние события": "Last events", "Осмотреть базу": "Look around the base",
	"Игра сохранена": "Game saved", "Не удалось записать сохранение": "Could not write the save", "Сохранение не найдено или повреждено": "The save is missing or damaged",
	"Графика снижена, чтобы игра шла плавно": "Graphics were lowered to keep the game smooth",
	# --- надписи на сцене ---
	"0 м": "0 m", "−%d м": "−%d m", "ГАРАЖ № 7": "GARAGE No. 7", "ДОРОЖНАЯ СЛУЖБА": "ROAD SERVICE", "ПЕРЕВАЛ ЛОГИСТИК": "PASS LOGISTICS",
	"СТО": "SERVICE", "МОЙКА": "WASH", "МОТЕЛЬ «ПЕРЕВАЛ»": "PASS MOTEL",
}

static var _tables := {}
static var _lower := {}
static var _fonts: Array[Font] = []


## Включает язык; пустая строка — язык системы, а если его нет в списке, английский.
static func setup(locale := "") -> void:
	if _tables.is_empty():
		_register()
	if not LANGS.has(locale):
		locale = OS.get_locale_language()
		if locale in ["be", "kk"]:
			locale = "ru"
		if not LANGS.has(locale):
			locale = "en"
	_lower.clear()
	for k: String in EN:
		_lower[k.to_lower()] = low(_tables[locale][k], locale)
	_set_fallbacks(locale)
	TranslationServer.set_locale(locale)
	DisplayServer.window_set_title(_tables[locale]["Объект-30: Под горой"])


static func _register() -> void:
	for code: String in LANGS:
		var table := {}
		if code == "ru":
			for k in EN:
				table[k] = k
		elif code == "en":
			table = EN
		else:
			table = (load("res://assets/lang/%s.json" % code) as JSON).data
		_tables[code] = table
		# Русский тоже регистрируем: без него Godot подставляет английский как запасной.
		var tr_x := Translation.new()
		tr_x.locale = code
		for k: String in EN:
			tr_x.add_message(k, table[k])
		for i in range(1, 12):
			tr_x.add_message("−%d м" % (i * 10), table["−%d м"] % (i * 10))
		TranslationServer.add_translation(tr_x)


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
	return TranslationServer.get_locale().left(2)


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
	return s


## Запись журнала: шаблон и значения хранятся отдельно, поэтому язык можно менять на лету.
static func entry(e: Dictionary) -> String:
	var args: Array = e.get("args", [])
	if args.is_empty():
		return t(e["text"])
	return t(e["text"]) % args.map(func(a: Variant) -> Variant: return t(a) if a is String else a)


## Сжимает надпись на сцене, если перевод шире отведённого места.
static func fit(l: Label3D, text: String, height: float, width: float) -> void:
	var w := l.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * height / l.font_size
	l.pixel_size = height / l.font_size * minf(1.0, width / maxf(w, 0.01))
