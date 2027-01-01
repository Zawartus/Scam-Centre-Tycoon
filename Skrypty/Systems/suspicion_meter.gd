extends Node
# autoload "Suspicion"

signal value_changed(nowa_wartosc, zmiana, zrodlo)
signal level_changed(nowy_poziom, stary_poziom)
signal maxed_out
signal modifiers_changed
signal modifier_expired(id)
signal day_processed(podsumowanie)

const MAKS = 100.0
const PROGI = [0.0, 25.0, 50.0, 75.0, 90.0]
const NAZWY_POZIOMOW = ["Czysto", "Zauważony", "Obserwowany", "Śledztwo", "Krytyczny"]

@export var wartosc_startowa = 0.0
@export var bazowy_wzrost_dzienny = 1.0
@export var wzrost_na_dzien = 0.1  # o tyle wiecej co dzien
@export var maks_wzrost_dzienny = 6.0
@export var mozna_przegrac = true  # false w freeplay

var wartosc = 0.0
var poziom = 0
var dzien = 0
var szczyt = 0.0

var modyfikatory = {}  # id: [na_dzien, zostalo_dni]  (-1 = na zawsze)
var mnozniki = {}      # id: [mnoznik, zostalo_dni]

var dzisiaj = {}       # co dzis zmienilo suspicion
var lacznie = {}       # to samo ale od poczatku gry
var historia = []

var zlapany = false
var wartosc_na_start_dnia = 0.0
var _domyslna_przegrana := true
var _rozliczanie := false


func _ready():
	_domyslna_przegrana = mozna_przegrac
	reset()


func reset():
	mozna_przegrac = _domyslna_przegrana
	var stary_poziom = poziom
	wartosc = wartosc_startowa
	poziom = get_level(wartosc)
	dzien = 0
	szczyt = wartosc
	modyfikatory.clear()
	mnozniki.clear()
	dzisiaj.clear()
	lacznie.clear()
	historia.clear()
	zlapany = false
	wartosc_na_start_dnia = wartosc
	value_changed.emit(wartosc, 0.0, "reset")
	if poziom != stary_poziom:
		level_changed.emit(poziom, stary_poziom)
	modifiers_changed.emit()


func add(ile, zrodlo = "nieznane", uzyj_mnoznika = true):
	if ile > 0 and uzyj_mnoznika:
		ile *= get_multiplier()
	return set_value(wartosc + ile, zrodlo)


func reduce(ile, zrodlo = "nieznane"):
	return add(-abs(ile), zrodlo, false)


func set_value(nowa, zrodlo = "ustawione"):
	return _apply_value(nowa, zrodlo, {})


func _record(zrodlo, zmiana):
	dzisiaj[zrodlo] = dzisiaj.get(zrodlo, 0.0) + zmiana
	lacznie[zrodlo] = lacznie.get(zrodlo, 0.0) + zmiana


func _apply_value(nowa, zrodlo, skladniki):
	var stara = wartosc
	wartosc = clamp(nowa, 0.0, MAKS)
	var zmiana = wartosc - stara
	if not skladniki.is_empty():
		for id in skladniki:
			_record(id, skladniki[id])
		if wartosc != nowa:
			_record("limit_wskaznika", wartosc - nowa)
	if zmiana == 0:
		return 0.0

	if skladniki.is_empty():
		_record(zrodlo, zmiana)
	szczyt = max(szczyt, wartosc)

	var stary_poziom = poziom
	poziom = get_level(wartosc)
	value_changed.emit(wartosc, zmiana, zrodlo)
	if poziom != stary_poziom:
		level_changed.emit(poziom, stary_poziom)

	if wartosc >= MAKS:
		if mozna_przegrac and not zlapany:
			zlapany = true
			maxed_out.emit()
	else:
		zlapany = false

	return zmiana


func get_level(w):
	var p = 0
	for i in PROGI.size():
		if w >= PROGI[i]:
			p = i
	return p


func get_level_name(p = -1):
	if p == -1:
		p = poziom
	return NAZWY_POZIOMOW[clampi(p, 0, NAZWY_POZIOMOW.size() - 1)]


func get_ratio():
	return wartosc / MAKS


# pralnia, pozew itp.
func set_daily_modifier(id, na_dzien, dni = -1):
	if not _liczba(na_dzien) or not _duration(dni):
		return
	modyfikatory[id] = [na_dzien, int(dni)]
	modifiers_changed.emit()


func remove_daily_modifier(id):
	if modyfikatory.erase(id):
		modifiers_changed.emit()


func has_daily_modifier(id):
	return modyfikatory.has(id)


# lapowki - np 0.5 = wzrosty o polowe mniejsze
func set_gain_multiplier(id, mnoznik, dni = -1):
	if not _liczba(mnoznik) or not _duration(dni):
		return
	mnozniki[id] = [max(mnoznik, 0.0), int(dni)]
	modifiers_changed.emit()


func remove_gain_multiplier(id):
	if mnozniki.erase(id):
		modifiers_changed.emit()


func has_gain_multiplier(id):
	return mnozniki.has(id)


func get_multiplier():
	var m = 1.0
	for id in mnozniki:
		m *= mnozniki[id][0]
	return m


func get_daily_growth(numer = dzien + 1):
	return min(bazowy_wzrost_dzienny + wzrost_na_dzien * numer, maks_wzrost_dzienny)


# do UI "+2.4 / dzien"
func _skladniki(numer):
	var m = get_multiplier()
	var wynik = {"wzrost_dzienny": get_daily_growth(numer) * m}
	for id in modyfikatory:
		var x = modyfikatory[id][0]
		wynik[id] = wynik.get(id, 0.0) + (x * m if x > 0 else x)
	return wynik


func _suma(skladniki):
	var suma := 0.0
	for x in skladniki.values():
		suma += x
	return suma


func get_projected_daily_change():
	return clampf(wartosc + _suma(_skladniki(dzien + 1)), 0.0, MAKS) - wartosc


# wola to system dni na koniec dnia
func process_day_end(d):
	# ten dzien juz byl przetworzony
	if _rozliczanie or d <= dzien:
		return {}

	_rozliczanie = true
	dzien = d
	var skladniki = _skladniki(d)
	_apply_value(wartosc + _suma(skladniki), "bilans_dnia", skladniki)

	_tick(modyfikatory)
	_tick(mnozniki)

	var podsumowanie = {
		"dzien": dzien,
		"wartosc_start": wartosc_na_start_dnia,
		"wartosc_koniec": wartosc,
		"poziom": poziom,
		"zmiany": dzisiaj.duplicate(),
	}
	historia.append(podsumowanie)
	dzisiaj.clear()
	wartosc_na_start_dnia = wartosc

	day_processed.emit(podsumowanie)
	_rozliczanie = false
	return podsumowanie


func _tick(slownik):
	for id in slownik.keys():
		if slownik[id][1] == -1:
			continue
		slownik[id][1] -= 1
		if slownik[id][1] <= 0:
			slownik.erase(id)
			modifier_expired.emit(id)
			modifiers_changed.emit()


# do statystyk - co najbardziej podbilo suspicion
func get_top_sources(ile = 5):
	var lista = []
	for zrodlo in lacznie:
		if lacznie[zrodlo] > 0:
			lista.append([zrodlo, lacznie[zrodlo]])
	lista.sort_custom(func(a, b): return a[1] > b[1])
	return lista.slice(0, ile)


func save():
	return {
		"wartosc": wartosc,
		"dzien": dzien,
		"szczyt": szczyt,
		"modyfikatory": modyfikatory.duplicate(true),
		"mnozniki": mnozniki.duplicate(true),
		"lacznie": lacznie.duplicate(),
		"historia": historia.duplicate(true),
		"dzisiaj": dzisiaj.duplicate(),
		"wartosc_na_start_dnia": wartosc_na_start_dnia,
		"mozna_przegrac": mozna_przegrac,
	}


func _liczba(x):
	return typeof(x) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(x))


func _poprawne_zmiany(zmiany):
	if not zmiany is Dictionary:
		return false
	for id in zmiany:
		if not _liczba(zmiany[id]):
			return false
	return true


func _duration(value):
	return _liczba(value) and (value == -1 or (value >= 1 and int(value) == value))


func valid_data(dane):
	if typeof(dane) != TYPE_DICTIONARY or not dane.has("wartosc"):
		return false
	for k in ["wartosc", "wartosc_na_start_dnia", "szczyt"]:
		var x = dane.get(k, 0)
		if not _liczba(x) or x < 0 or x > MAKS:
			return false
	if dane.get("szczyt", dane.wartosc) < dane.wartosc:
		return false
	var d = dane.get("dzien", 0)
	if not _liczba(d) or d < 0 or int(d) != d or not dane.get("mozna_przegrac", true) is bool:
		return false
	for k in ["lacznie", "dzisiaj"]:
		if not _poprawne_zmiany(dane.get(k, {})):
			return false
	for k in ["modyfikatory", "mnozniki"]:
		var efekty = dane.get(k, {})
		if not efekty is Dictionary:
			return false
		for para in efekty.values():
			if not para is Array or para.size() != 2 or not _liczba(para[0]) or not _liczba(para[1]):
				return false
			if k == "mnozniki" and para[0] < 0:
				return false
			if not _duration(para[1]):
				return false
	var wpisy = dane.get("historia", [])
	if not wpisy is Array:
		return false
	var ostatni := 0
	for wpis in wpisy:
		if not wpis is Dictionary or not _poprawne_zmiany(wpis.get("zmiany")):
			return false
		var numer = wpis.get("dzien")
		if not _liczba(numer) or numer <= ostatni or numer > d or int(numer) != numer:
			return false
		ostatni = int(numer)
		for k in ["wartosc_start", "wartosc_koniec", "poziom"]:
			var x = wpis.get(k)
			if not _liczba(x) or x < 0 or x > MAKS:
				return false
		if not wpis.has_all(["poziom", "wartosc_start", "wartosc_koniec"]) or wpis.poziom != get_level(wpis.wartosc_koniec):
			return false
	return true


func load_data(dane):
	if not valid_data(dane):
		return

	dane = dane.duplicate(true)
	var stary_poziom = poziom
	wartosc = dane.get("wartosc", 0.0)
	dzien = int(dane.get("dzien", 0))
	szczyt = dane.get("szczyt", wartosc)
	mozna_przegrac = dane.get("mozna_przegrac", true)
	lacznie = dane.get("lacznie", {})
	historia = dane.get("historia", [])
	modyfikatory = dane.get("modyfikatory", {})
	mnozniki = dane.get("mnozniki", {})
	# json robi z intow floaty
	for id in modyfikatory:
		modyfikatory[id][1] = int(modyfikatory[id][1])
	for id in mnozniki:
		mnozniki[id][1] = int(mnozniki[id][1])

	poziom = get_level(wartosc)
	zlapany = mozna_przegrac and wartosc >= MAKS
	wartosc_na_start_dnia = dane.get("wartosc_na_start_dnia", wartosc)
	dzisiaj = dane.get("dzisiaj", {})
	value_changed.emit(wartosc, 0.0, "wczytanie")
	if poziom != stary_poziom:
		level_changed.emit(poziom, stary_poziom)
	modifiers_changed.emit()
	if zlapany:
		maxed_out.emit()
