extends RefCounted

# Pytanie, wariant trafny, ryzykowny i absurdalny. Kolejność na ekranie jest zmienna.
const STORIES := [
	["air", "Powietrze premium", "Pan Gustaw", 8, "Chcę wreszcie odetchnąć górami. Mieszkam w piwnicy.",
		["Co znajdę w pierwszej puszce?", "Świt nad Giewontem.", "Powiew od schroniska.", "Całą lawinę."],
		["Świt? A jak obudzę sąsiadów?", "Odkręcić dopiero o siódmej.", "Przez ręcznik.", "Trąbką pasterską."],
		["Czy schronisko pachnie zupą?", "Tak,  w czwartki pomidorową.", "Zależy od wiatru.", "Dziś zatkanym zlewem."],
		["Mam alergię na wspinaczkę.", "Wyślę powietrze z doliny.", "Usiądzie pan na krześle.", "Trzeba wejść na dach."],
		["Słyszę w puszce świst.", "To świstak kończy zmianę.", "To chyba echo.", "Pękła obudowa."],
		["Żona woli morze.", "Dodamy próbkę bryzy.", "Można dosypać soli.", "Niech żona wyjdzie."],
		["Zawiał halny. Jak go zatrzymać?", "Oddamy go górom w kopercie.", "Zamkniemy puszkę.", "Wyburzymy ścianę."],
		["Kiedy skończę wdychać góry?", "Gdy zobaczy pan znak końca szlaku.", "W połowie maja.", "Po zejściu lawiny."]
	],
	["luck", "Szczęście na abonament", "Pani Wanda", 9, "Przegrałam zakład z własnym kotem. Potrzebuję szczęścia.",
		["W czym przychodzi szczęście?", "W czterolistnej koniczynie.", "W starej podkowie.", "W czarnym kocie."],
		["Koniczyna ma pięć liści!", "Piąty na zapas.", "Jeden odpadnie.", "To chwast."],
		["Czy koń szuka tej podkowy?", "Dostał rolki.", "Chyba ma jeszcze trzy.", "Już biegnie."],
		["A mój kot też może skorzystać?", "Każde z dziewięciu żyć ma pakiet.", "Tylko w soboty.", "Kot jest konkurencją."],
		["Chcę wygrać konkurs pierogów.", "Na szczęście mam przepis babci.", "Proszę liczyć na los.", "Proszę ulepić jeden wielki."],
		["Ktoś rozlał mleko.", "Teraz kot ma szczęście.", "Zostało pół szklanki.", "Pakiet właśnie wygasł."],
		["Co jeśli wygram drugi abonament?", "Przekażemy go kotu.", "Będzie podwójny.", "To już pech."],
		["Czy mogę szczęście oddać wnukowi?", "Tak,  razem z ostatnim pierogiem.", "Tylko połowę.", "Wnuk ma pecha."]
	],
	["ghost", "Polisa od duchów", "Basia z zamku", 10, "W zamku straszy, a duch nie płaci za ogrzewanie.",
		["Jaka ochrona jest w pakiecie?", "Mediacje przy herbacie.", "Przegląd starych łańcuchów.", "Drugie straszydło."],
		["Jak duch wypije herbatę?", "Para jest dla niego.", "Może przez słomkę.", "Niech najpierw ożyje."],
		["Łańcuch ma dwa kilometry.", "Przyślemy ekipę kolejową.", "Zmierzymy połowę.", "To już autostrada."],
		["W nocy ktoś gra na organach.", "Dodamy wyciszenie po północy.", "Poproszę o bis.", "To nasz hymn."],
		["Duch twierdzi,  że jest baronem.", "Wpiszę tytuł do polisy.", "Niech pokaże sygnet.", "Tytuł przepada."],
		["Kto podpisze umowę?", "Wystarczy odcisk zimnej dłoni.", "Spróbujmy atramentu.", "Potrzebny akt urodzenia."],
		["Kto pokryje koszt nowego prześcieradła?", "Fundusz zjaw tekstylnych.", "Pralnia.", "Nie nosimy bieli."],
		["Właśnie się rozpłynął.", "Czyli mamy zgodę na piśmie z pary.", "Poczekamy na mgłę.", "To koniec ochrony."]
	],
	["sun", "Słońce na wynajem", "Ogrodnik Witold", 12, "Pomidory strajkują. Żądają dwunastu godzin słońca.",
		["Jakie słońce do szklarni?", "Poranne,  łagodne.", "Kalifornijskie.", "Supernową."],
		["O której zacznie zmianę?", "Z pierwszym pianiem koguta.", "Po śniadaniu.", "O północy."],
		["Czy potrzebuje paszportu?", "Ma wizę słoneczną.", "Promienie już lecą.", "Utknęło na granicy."],
		["A jeśli zaczną rosnąć palmy?", "Dostanie pan filtr tropikalny.", "Sprzedamy kokosy.", "Palmy przejmą ogród."],
		["Mam tylko jedno gniazdko.", "Słońce działa na słońce.", "Kabel jest długi.", "Potrzeba elektrowni."],
		["Ziemia już paruje!", "Przesunę chmurkę nad grządki.", "Damy okulary pomidorom.", "Proszę kupić gaśnicę."],
		["Słońce zaszło za szklarnię.", "To przerwa na zachód.", "Niech pan zaczeka do rana.", "Urlop do lata."],
		["Ogórki też chcą trochę lata.", "Rozdzielimy promienie po równo.", "Zostaje popołudnie.", "Ogórki nie głosują."]
	],
	["mars", "Działki na Marsie", "Pani Roma", 14, "Marzy mi się domek z dala od teściowej i blisko gwiazd.",
		["Co widać z działki?", "Dwa księżyce.", "Czerwony kanion.", "Parking łazików."],
		["Który księżyc jest mój?", "Mniejszy świeci tylko pani.", "Można wybrać fazę.", "Oba ma teściowa."],
		["Jak głęboki jest kanion?", "Na tyle,  że echo wraca w niedzielę.", "Trzy przystanki w dół.", "Nie znaleźliśmy dna."],
		["Czy będzie ogródek?", "Tak,  pod kopułą.", "Kamienny.", "Zamiast ziemi próżnia."],
		["A droga do sklepu?", "Tunel pod kraterem.", "Łazikiem przez pustynię.", "Najbliższy w Radomiu."],
		["Co z sąsiadami?", "Cisza przez cały rok marsjański.", "Jeden robot koszący.", "Tłum kolonistów."],
		["Na działce jest krater.", "Dostanie pani naturalny basen.", "Dosypiemy pyłu.", "To miejsce po domu."],
		["Teściowa pyta o adres.", "Niech pani wyśle widokówkę.", "Adres to Mars.", "Ma działkę obok."]
	],
	["eternal", "Wieczność z gwarancją", "Pan Olaf", 15, "Nie zdążę przeczytać wszystkich książek przed setką.",
		["Od czego zaczynamy wieczność?", "Od zakładki w książce.", "Od zatrzymania zegara.", "Od spalenia biblioteki."],
		["Zakładka znika między stronami.", "To portal do następnego tomu.", "Proszę sprawdzić okładkę.", "Zjadła ją książka."],
		["Zegar w kuchni ciągle tyka.", "Kuchnia zachowuje czas na gotowanie.", "Pewnie to minutnik.", "Wieczność się zepsuła."],
		["Ile mam jeszcze urodzin?", "Po jednych w każdym tomie.", "Wystarczy sto.", "Wszystkie były wczoraj."],
		["Mam karę za przetrzymanie książki.", "Dopiszę wieczne wypożyczenie.", "Spróbuję ją zawiesić.", "Rośnie bez końca."],
		["Co z nudą?", "Co dekadę nowy gatunek.", "Może drugie czytanie?", "Będzie wieczna."],
		["Jak oznaczyć ostatni rozdział?", "Kartką z napisem „ciąg dalszy”.", "Ołówkiem.", "Nie ma już kartek."],
		["Czy kot może mi towarzyszyć?", "Zostanie opiekunem biblioteki.", "Dostanie poduszkę.", "Koty nie czytają."]
	],
	["snow", "Śnieg na pustyni", "Szejk Stefan", 17, "Wydmy mamy. Brakuje tylko czegoś pod narty.",
		["Jaki śnieg zamówić?", "Puch alpejski.", "Ubity śnieg z lodowiska.", "Wrzący grad."],
		["Puch zdmuchnie wiatr.", "Otoczymy stok żywopłotem z palm.", "Zaczniemy o świcie.", "Proszę wyłączyć wiatr."],
		["Czy lodowisko odda lód?", "Po sezonie hokejowym.", "Zależy od bramkarza.", "Już pozwało kuriera."],
		["Wielbłądy nie umieją jeździć.", "Mamy sanki z miejscem na garby.", "Damy im kijki.", "Niech idą pieszo."],
		["Śnieg topi się przy odbiorze.", "Podamy w cieniu piramidy.", "Dorzućmy parasol.", "To dostawa wody."],
		["Nie widać trasy.", "Ustawimy chorągiewki z daktyli.", "Pojedziemy za cieniem.", "Prosto do oazy."],
		["Kto odśnieży wydmy po zawodach?", "Słońce ma poranną zmianę.", "Wielbłądy.", "Śnieg tu zostaje."],
		["Kto otworzy zawody?", "Bałwan w okularach.", "Pingwin na zastępstwo.", "Inspektor od upałów."]
	],
	["hour", "Dodatkowa godzina", "Marta Minutka", 18, "Doba jest za krótka na sen i granie w tycoony.",
		["Gdzie wstawiamy dodatkową godzinę?", "Między sen a budzik.", "Po ostatniej kolacji.", "W środku zebrania."],
		["Budzik protestuje.", "Dostanie godzinę wolnego.", "Przestawimy wskazówki.", "Niech dzwoni głośniej."],
		["Kolacja kończy się o północy.", "Otworzymy godzinę 24A.", "Można jeść wcześniej.", "Trzeba zrezygnować ze snu."],
		["Czy inni zauważą?", "Tylko zegar z kukułką.", "Sąsiad może zerknąć.", "Cały świat stanie."],
		["Spieszę się na autobus.", "Kierowca też dostanie godzinę.", "Następny za godzinę.", "Autobus jest już jutro."],
		["Chcę zagrać jeszcze jeden dzień.", "Zapiszemy czas przed snem.", "Proszę grać szybko.", "Kasujemy zapis."],
		["Kukułka naliczyła 25 godzin.", "Dostanie premię za nadgodziny.", "Niech przeliczy.", "To kukułka oszustka."],
		["Co po wykorzystaniu godziny?", "Wracamy do tej samej minuty.", "Dalej leci czas.", "Przepada wtorek."]
	],
	["invisible", "Niewidzialne meble", "Projektant Igor", 20, "Salon jest malutki. Chcę, żeby wyglądał na pusty.",
		["Od czego zaczniemy?", "Niewidzialna sofa.", "Przezroczysty regał.", "Nieistniejący sufit."],
		["Gdzie mam usiąść?", "Na miejscu zaznaczonym poduszką.", "Krok w lewo.", "Proszę skoczyć na oślep."],
		["Czy książki też znikną?", "Tylko te nieprzeczytane.", "Zostaną okładki.", "Zostanie kurz."],
		["Pies już się o coś potknął.", "Dodamy widoczny pasek na wysokości nosa.", "To chyba podnóżek.", "Mamy niewidzialnego weterynarza."],
		["Jak dobiorę kolor?", "Wybierze pan odcień cienia.", "W ciemno.", "Kolory są zabronione."],
		["Chcę zdjęcie przed zakupem.", "Położę na oparciu kapelusz.", "Mam zdjęcie pokoju.", "Aparat też zniknął."],
		["Nie mogę znaleźć pilota.", "Leży na widocznej poduszce.", "Pod sofą.", "Należy już do psa."],
		["Jak kurier pozna mój zestaw?", "Po komplecie widocznych kokard.", "Po rozmiarze kartonu.", "Kurier nie istnieje."]
	],
	["time", "Wczasy w czasie", "Doktor Kiedy", 22, "Chcę wreszcie pojechać na urlop, zanim skończy się lato 1986.",
		["Jaki środek transportu?", "Pociąg o wczorajszym odjeździe.", "Kapsuła z kasety VHS.", "Spóźniony tramwaj."],
		["Czy zdążę na pociąg?", "Konduktor czeka od jutra.", "Pobiegniemy wstecz.", "Już pan wrócił."],
		["Kto przewinie kasetę?", "Magnetowid hotelowy.", "Recepcjonista ołówkiem.", "Taśma jest zerwana."],
		["Spotkam młodszego siebie?", "Tylko na zdjęciu klasowym.", "Może na plaży.", "Będzie dzielić z panem pokój."],
		["Jak zapłacę za lody?", "Damy kupony z epoki.", "Wspomnieniami.", "Lodów jeszcze nie wynaleziono."],
		["Kto podleje kwiaty?", "Wróci pan minutę po wyjeździe.", "Następny pan.", "Wyginą w kredzie."],
		["Paszport jest z przyszłości!", "Dodamy pieczątkę z wczoraj.", "Schowa go pan do torby.", "Nie wróci pan do domu."],
		["Co przywieźć z podróży?", "Pocztówkę z jutrzejszą datą.", "Piasek w bucie.", "Dinozaura bez smyczy."]
	],
	["planet", "Planeta na własność", "Królowa Nova", 25, "Mam koronę i hymn. Potrzebuję teraz własnej planety.",
		["Jaki model pasuje do korony?", "Mała planeta z pierścieniem.", "Zielony glob z ogrodem.", "Rozgrzana kula lawy."],
		["Czy pierścień można zdjąć?", "Tak,  na noc do szkatułki.", "Obrócimy go na bok.", "Spadnie na stolicę."],
		["Kto skosi planetarny trawnik?", "Stado miniaturowych owiec.", "Królewski ogrodnik.", "Nadciąga szarańcza."],
		["Gdzie postawić tron?", "Na biegunie,  z widokiem na zorzę.", "Przy równiku.", "W środku wulkanu."],
		["Ile osób zmieści królestwo?", "Dwór i wszystkich gości.", "Zależy od grawitacji.", "Tylko jedną."],
		["Czy poddani znają hymn?", "Próba chóru trwa od świtu.", "Uczą się refrenu.", "Wolą gwizdać."],
		["Na orbicie stoi już inna planeta.", "Ustawimy je w elegancki układ.", "Poczekamy na obrót.", "Zderzą się o świcie."],
		["Kto dostarczy całą planetę?", "Ustawimy ją na orbicie pod oknem.", "Kurier z teleskopem.", "Proszę odebrać osobiście."]
	]
]
const EXTRA := {
	6: [
		["Znalazłem płatek w kieszeni. Topnieje!", "Schowamy go między dwoma kostkami lodu.", "Zrobimy zdjęcie.", "Niech pan go prasuje."],
		["W prognozie jutro 46 stopni.", "Wyścig zaplanujemy w świetle księżyca.", "Stok przesuniemy o metr.", "Narty będą jednorazowe."],
		["Czy na mecie dostanę medal?", "Tak,  w kształcie śnieżynki.", "Kostkę lodu.", "Rachunek za wodę."]
	],
	7: [
		["Czy tę godzinę słychać u sąsiadów?", "Ich zegary mają wtedy drzemkę.", "Może usłyszą klik.", "Wszyscy słyszą alarm."],
		["W dodatkowej godzinie szef napisał mail.", "Listonosz dostarczy go dopiero rano.", "Wcisnę pauzę.", "Czeka panią nadgodzina."],
		["Czy w tej godzinie można się spóźnić?", "Ma pani sześćdziesiąt minut zapasu.", "To zależy od tramwaju.", "Właśnie się pani spóźniła."]
	],
	8: [
		["Pies warczy na pusty kąt.", "Tam stoi jego nowe legowisko.", "Może to przeciąg.", "To niewidzialny wilk."],
		["Czyli ktoś już był w salonie?", "Pies wybrał próbkę z katalogu.", "Być może projektant.", "Mieszka tam cała ekipa."],
		["Czy meble można złożyć do przeprowadzki?", "Wystarczy złożyć im propozycję.", "Spakujemy sam cień.", "Są przyklejone do podłogi."],
		["W odbiciu lustra widzę fotel!", "Lustro pokazuje wersję demonstracyjną.", "Proszę zmrużyć oczy.", "To błąd w rzeczywistości."]
	],
	9: [
		["Dokąd trafimy po przekroczeniu granicy czasu?", "Na dworzec nad morzem,  w lipcu 1986.", "Do poczekalni między latami.", "Do epoki lodowcowej."],
		["Mam przy sobie telefon z przyszłości.", "Dostanie etui w kształcie walkmana.", "Może udawać kalkulator.", "Wszyscy muszą go zobaczyć."],
		["Czy na plaży działa internet?", "Poczta butelkowa ma pełen zasięg.", "Tylko podczas przypływu.", "Nie ma nawet plaży."],
		["Kelner twierdzi,  że zna moją wnuczkę.", "To przewodnik z naszej następnej wycieczki.", "Pewnie żartuje.", "Czas się zapętlił."],
		["A gdybym został na dłużej?", "Poczeka na pana otwarty bilet powrotny.", "Muszę spytać zegarka.", "Zostanie pan tu na zawsze."]
	],
	10: [
		["Chcę wschodu słońca dwa razy dziennie.", "Na jednym horyzoncie rano,  na drugim wieczorem.", "Dołożę lampę.", "Zakręcimy planetą jak bąkiem."],
		["Minister nauki pyta o grawitację.", "Dobierzemy ją do wagi korony.", "Zostawmy standardową.", "W piątki wyłączamy."],
		["Korona unosi się nad głową.", "Już koryguję ustawienia królewskie.", "Przyda się spinka.", "Korona odlatuje."],
		["Co z księżycem dla nadwornego poety?", "Zamówię nów na początek każdego wiersza.", "Może być latarnia?", "Poeci mają zakaz wstępu."],
		["Astronom zobaczył na powierzchni napis.", "To miejsce na imię królowej.", "To metka.", "To ostrzeżenie o ewakuacji."],
		["Królestwo liczy na uroczystą premierę.", "Odsłonimy glob podczas zaćmienia.", "Przetniemy zwykłą wstążkę.", "Wszyscy mają zasłonić oczy."]
	]
}
const REPLIES := [
	["To brzmi jak plan.", "No dobrze, zapisuję.", "Właśnie o to mi chodziło!", "To się może udać."],
	["Muszę to przemyśleć.", "Trochę mnie to dziwi.", "To dość nietypowe.", "Aha… ciekawe."],
	["Czy to ma być żart?", "Chyba się rozłączę.", "Teraz mam poważne wątpliwości.", "Zaczynam się martwić."]
]


static func _step(row: Array, seed_index: int) -> ScamStep:
	var step := ScamStep.new()
	step.prompt = row[0]
	for k in 3:
		var variant := (k + seed_index) % 3
		var choice := ScamChoice.new()
		choice.text = row[1 + variant]
		choice.suspicion_delta = [-5,15,42][variant]
		choice.client_reaction = REPLIES[variant][seed_index % 4]
		step.choices.append(choice)
	return step


static func build(cases: Dictionary) -> void:
	for i in STORIES.size():
		var story: Array = STORIES[i]
		var scenario := ScamDefinition.new()
		scenario.id = story[0]
		scenario.display_name = story[1]
		scenario.client = story[2]
		scenario.required_level = story[3]
		scenario.brief = story[4]
		scenario.duration_seconds = 28 + i * 3
		scenario.completion_bonus = 85 + i * 25
		scenario.base_payout = 1500 + i * i * 180
		scenario.pressure = 45 + i * 4
		scenario.persuasion = 48 + i * 4
		var first := _step(story[5], i)
		for choice in first.choices:
			if choice.text == story[5][2]:
				choice.follow_up = _step(story[7],i + 2)
			elif choice.text == story[5][3]:
				choice.follow_up = _step(["Czy mogę porozmawiać z szefem?", "Już przy telefonie. Wróćmy do szczegółów.", "Jest w drodze.", "Szef uciekł przez okno."], i + 1)
		scenario.steps.append(first)
		scenario.steps.append(_step(story[6],i + 1))
		for j in range(8,story.size()):
			if j == story.size() - 1:
				for row in EXTRA.get(i, []):
					scenario.steps.append(_step(row, scenario.steps.size() * 5 + i))
			scenario.steps.append(_step(story[j],i * j + j * j + i))
		cases[story[0]] = scenario
