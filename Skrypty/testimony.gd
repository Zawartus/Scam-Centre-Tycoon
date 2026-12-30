extends RefCounted

# Kolejne rozmowy mają groteskową fabułę. Akta pokazują ich realne odpowiedniki.
const TYPES := {
	"cloud":0, "monday":1, "echo":2, "moon":3, "air":4,
	"luck":0, "ghost":2, "sun":3, "mars":4, "eternal":1,
	"snow":2, "hour":0, "invisible":4, "time":3, "planet":1
}
const FILES := [
	["Podejrzany SMS","Irena","„Syn co miesiąc odkładał mi na okulary. W wiadomości ktoś dał mi pięć minut na dopłatę. Wstydziłam się powiedzieć synowi, dlaczego wciąż noszę stare szkła.”","SMS każe natychmiast dopłacić za przesyłkę. Co sprawdzisz?","Otworzę aplikację przewoźnika niezależnie od SMS-a.","Zaufam nazwie nadawcy widocznej w telefonie.","Presja czasu i niespodziewana dopłata to sygnały ostrzegawcze. Sama nazwa nadawcy nie potwierdza jego tożsamości."],
	["Niebezpieczny link","Leon","„Przyszedł link do zdjęć z naszego zjazdu. Potem straciłem dostęp do poczty. Przez tydzień znajomi odbierali ode mnie wiadomości, których nie napisałem.”","Link od znajomego prowadzi do niespodziewanego logowania. Co robisz?","Zaloguję się, skoro wiadomość wysłał kolega.","Zadzwonię do niego pod znany mi numer i zapytam o link.","Nawet znane konto może zostać przejęte. Gdy wiadomość brzmi nietypowo, potwierdź ją innym kanałem."],
	["Fałszywa zbiórka","Mira","„Zagraliśmy koncert dla chorej koleżanki. Na plakacie podano zbiórkę, która tylko używała jej zdjęcia. Nie trafiła do niej ani złotówka z naszego występu.”","Na plakacie jest zdjęcie pacjentki i numer rachunku. Co warto zrobić?","Sprawdzę organizatora i cel bezpośrednio w fundacji.","Uznam, że wystarczy zdjęcie i dużo udostępnień.","Zdjęcie ani popularność nie potwierdzają celu zbiórki. Porównaj dane organizatora z informacją w niezależnym źródle."],
	["Podrobiona strona","Bruno","„Chciałem opłacić rejs dla córki. Strona wyglądała jak zawsze. Dopiero w porcie dowiedziałem się, że nie mamy biletów. Prom odpłynął bez nas.”","Witryna ma znajome logo, ale adres różni się jedną literą. Co robisz?","Wpiszę dane, bo widać kłódkę.","Zamknę stronę i otworzę znany adres przewoźnika.","Sprawdź pełną nazwę domeny. Kłódka informuje o szyfrowaniu połączenia, lecz nie gwarantuje uczciwości właściciela."],
	["Podszywanie się pod markę","Gustaw","„Kupiłem aparat słuchowy dla mamy. Konto miało logo producenta i tysiące obserwujących. Sprzedawca zniknął. Mama znów czyta mi z ust.”","Profil marki pokazuje produkt, którego nie ma w oficjalnym katalogu. Co robisz?","Sprawdzę ofertę przez znany kontakt do producenta.","Zapłacę, zanim promocja zniknie.","Skopiowane logo i licznik obserwujących łatwo mylą. Przed zakupem sprawdź, czy producent rzeczywiście sprzedaje ten produkt."],
]
var losses := [0,0,0,0,0]
var answers := [-1,-1,-1,-1,-1]
var chaos := 0


func record(id: String, cash: int, risk: int) -> void:
	if not TYPES.has(id):
		return
	losses[TYPES[id]] += maxi(0,cash)
	chaos += maxi(0,risk)


func total() -> int:
	var amount := 0
	for n in losses:
		amount += int(n)
	return amount


func impact() -> int:
	return floori(total()/10.0) + chaos*25


func chief_case() -> int:
	var first := -1
	for i in losses.size():
		if losses[i] > 0 and (first==-1 or losses[i]>losses[first]):
			first = i
	return first


func verdict(score: int) -> String:
	if score >= 70000:
		return "Proces stulecia"
	if score >= 47000:
		return "Pierwsze strony gazet"
	return "Cisza po sygnale"


func epilogue(score: int) -> String:
	if score >= 70000:
		return "Rozprawę transmituje telewizja. Sąd zajmuje majątek firmy. Gdy gasną kamery, zostaje ci numer na więziennej koszuli."
	if score >= 47000:
		return "Gazety drukują historie rodzin, które straciły oszczędności. Biuro zamknięto, a ty słuchasz relacji z procesu w więziennej świetlicy."
	return "Właściciel lokalu zdjął szyld z drzwi. Zespół rozszedł się do domów. Z więzienia możesz wykonać jeden telefon. Nikt nie odbiera."


func pending() -> int:
	var count := 0
	for i in losses.size():
		if losses[i] > 0 and answers[i] < 0:
			count += 1
	return count


func answer(index: int, option: int) -> bool:
	if index < 0 or index >= FILES.size() or option not in [0,1] or losses[index] <= 0 or answers[index] >= 0:
		return false
	answers[index] = option
	return true


func snapshot() -> Dictionary:
	return {"losses":losses.duplicate(),"answers":answers.duplicate(),"chaos":chaos}


func valid(data) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	for key in ["losses","answers","chaos"]:
		var values = [data.get(key)] if key=="chaos" else data.get(key)
		if not values is Array or values.size() != (1 if key=="chaos" else FILES.size()):
			return false
		for n in values:
			if not (n is float or n is int) or not is_finite(float(n)) or int(n)!=n:
				return false
			if key=="answers":
				if n < -1 or n > 1:
					return false
			elif n<0 or n>9e12:
				return false
	for i in FILES.size():
		if data.losses[i]==0 and data.answers[i]!=-1:
			return false
	return true


func restore(data: Dictionary) -> void:
	losses = data.get("losses",[0,0,0,0,0]).map(func(n): return int(n))
	answers = data.get("answers",[-1,-1,-1,-1,-1]).map(func(n): return int(n))
	chaos = int(data.get("chaos",0))
