extends RefCounted

# Każdy etap zawiera kwestię klienta i trzy warianty [odpowiedź, zmiana, reakcja].
static func build() -> Dictionary:
	var cases := {}
	_add(cases, "cloud", "Chmura na wynajem", "Pani Irena", 1, 350, 10, 6,
		"Na balkonie Ireny ciągle świeci słońce. Jej paproć marzy o prywatnej chmurze.", [
		["Balkon ma metr szerokości. Co mi tam państwo przyślą?",
			["Cały front atmosferyczny.", 45, "Toż mi zdmuchnie pranie!"],
			["Mały obłok na smyczy.", 5, "O, do barierki go przywiążę."],
			["Chmurę w rozmiarze rodzinnym.", 20, "Tylko gdzie ją postawię?"]],
		["A co mam zrobić, jeśli obłok zacznie grzmieć?",
			["Podrapać go za piorunem.", -5, "Jak mojego kota. Umiem."],
			["Założyć słuchawki.", 25, "A sąsiedzi?"],
			["Zgłosić się do wydziału tornad.", 55, "Tornada?! To ja dziękuję."]],
		["Zaraz, na zdjęciu ta chmura ma wąsy. Dlaczego?",
			["To zdjęcie prezesa.", 50, "Czyli sprzedajecie mi prezesa?"],
			["Bo to model z zeszłego roku.", 20, "Oby tylko nie liniał."],
			["To korzonki. Zaprzyjaźni się z paprocią.", 0, "Wreszcie będzie miała towarzystwo!"]]
	])
	_add(cases, "monday", "Zaginiony poniedziałek", "Pan Leon", 3, 550, 15, 15,
		"Leon chce wykreślić poniedziałek z kalendarza. Niestety w poniedziałki ma urodziny.", [
		["Jeżeli zniknie poniedziałek, co się stanie z moim tortem?",
			["Przepadnie na rzecz wtorku.", 35, "Wtorek i tak ma już za dużo."],
			["Tort też znika. Razem z gośćmi.", 55, "A moja ciotka?!"],
			["Dostanie osobną niedzielę.", 10, "Dwie niedziele. Słucham dalej."]],
		["A budzik? Ten złośliwiec i tak zadzwoni o szóstej.",
			["Niech pan negocjuje z kogutem.", 25, "On nie odbiera."],
			["Damy mu dzień wolny.", -10, "Należy mu się po tylu latach."],
			["Przestawimy go na piątą.", 50, "To jakaś kara?"]],
		["Mam w kalendarzu pustą kratkę. Czym ją wypełnię?",
			["Okruszkami po torcie.", 0, "I to jest dobry plan."],
			["Drugim poniedziałkiem.", 60, "O nie. Przejrzałem was!"],
			["Instrukcją do budzika.", 25, "Znowu ten budzik…"]]
	])
	_add(cases, "echo", "Echo premium", "Pani Mira", 5, 800, 20, 32,
		"Śpiewaczka z gór szuka echa, które wreszcie pozwoli jej dokończyć arię.", [
		["Próba głosu! Laaaa… Co teraz zrobi wasze echo?",
			["Poczeka na ukłon.", 10, "Nareszcie ktoś z manierami."],
			["Zaśpiewa głośniej.", 55, "Solistką jestem ja!"],
			["Poprosi o bis w połowie arii.", 30, "Trochę za wcześnie."]],
		["A jak poradzi sobie z wysokim C?",
			["Zjedzie windą na parter.", 35, "Słabo to słyszę."],
			["Zamieni je na literę B.", 55, "To fałsz w czystej postaci."],
			["Wejdzie po pięciolinii.", -5, "Po tych schodach sama chodzę."]],
		["Kto weźmie oklaski na koniec?",
			["Góry. Mają lepszą akustykę.", 45, "A ja mam lepszego prawnika."],
			["Pani. Echo tylko je powtórzy.", -5, "Dwa razy więcej braw!"],
			["Podzielimy je z suflerem.", 30, "Nawet go tu nie ma."]]
	])
	_add(cases, "moon", "Księżyc po godzinach", "Kapitan Bruno", 7, 1200, 25, 60,
		"Kapitan nocnego promu chce wynająć Księżyc jako latarnię. Dziś wypada nów.", [
		["Widzę tylko ciemność. Gdzie mój Księżyc?",
			["Odleciał na urlop.", 45, "Przecież dziś pierwszy dzień!"],
			["W garderobie. Przymierza sierp.", 10, "Niech tylko nie marudzi."],
			["Na dnie portu.", 60, "Wzywam nurków."]],
		["Nie zabierze mi pan przy okazji przypływu?",
			["Tylko po godzinach.", 35, "Ale ja pracuję nocą."],
			["W pakiecie jest wyłącznie odpływ.", 60, "To jak mam wypłynąć?"],
			["Fale zostają. Mają własny rozkład.", 5, "Jak mój prom. Doskonale."]],
		["Na burcie siedzi wilkołak. Co mam mu powiedzieć?",
			["Że pełnia będzie na bis.", -15, "Świetnie, właśnie zaczął klaskać."],
			["Że został nową latarnią.", 55, "Już gryzie barierkę!"],
			["Niech wróci rano.", 30, "Rano jest księgowym."]]
	])
	preload("res://Scripts/long_calls.gd").build(cases)
	return cases


static func _add(cases: Dictionary, id: String, title: String, client: String, level: int,
		payout: int, seconds: int, bonus: int, brief: String, scenes: Array) -> void:
	var def := ScamDefinition.new()
	def.id = StringName(id)
	def.display_name = title
	def.client = client
	def.required_level = level
	def.base_payout = payout
	def.duration_seconds = seconds
	def.completion_bonus = bonus
	def.brief = brief
	for scene in scenes:
		var step := ScamStep.new()
		step.prompt = scene[0]
		for row in scene.slice(1):
			var choice := ScamChoice.new()
			choice.text = row[0]
			choice.suspicion_delta = row[1]
			choice.client_reaction = row[2]
			step.choices.append(choice)
		def.steps.append(step)
	cases[id] = def
