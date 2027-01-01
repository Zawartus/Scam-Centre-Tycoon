extends RefCounted

const DATA := {
	"welcome": {
		"from": "Dział IT", "subject": "Skrzynka jest gotowa",
		"body": "Cześć! Tu będziemy wysyłać informacje o rozmowach i badaniach.\n\nPisma z administracji znajdziesz w zakładce Listy. Doręczamy je rano. E-maile mogą przyjść w każdej chwili.\n\nSkrzynkę otworzysz klawiszem M. Podczas czytania czas w biurze stoi.",
	},
	"building": {
		"letter": true, "from": "Zarządca budynku", "subject": "Odbiór korespondencji",
		"body": "Szanowni Państwo,\n\nod dziś poranną pocztę dla Państwa biura odbiera recepcja na parterze. Pisma urzędowe przekazujemy tego samego dnia.\n\nProsimy o sprawdzanie terminów odpowiedzi. Nieodebranie pisma nie wstrzymuje biegu sprawy.\n\nZ poważaniem,\nZarządca budynku",
	},
	"noise": {
		"from": "Administracja", "subject": "Skarga na hałas", "days": 2,
		"body": "Dzień dobry,\n\nsąsiedzi z piętra niżej słyszą rozmowy z biura po godzinie 18. Czy możemy wspólnie ustalić godziny ciszy?\n\nBez odpowiedzi przekażemy skargę zarządcy.",
		"choices": [
			{"text": "Zaproponuj rozmowę z sąsiadami", "hint": "Niskie ryzyko", "next": "agreement"},
			{"text": "Zakwestionuj skargę", "hint": "Wysokie ryzyko", "next": "warning"},
		],
		"timeout": {"next": "warning"},
	},
	"agreement": {
		"from": "Administracja", "subject": "Sprawa zamknięta",
		"body": "Sąsiedzi przyjęli propozycję rozmowy i wycofali skargę. Dziękujemy za szybką odpowiedź. Nie przewidujemy dalszych działań.",
	},
	"warning": {
		"letter": true, "from": "Zarządca budynku", "subject": "Wezwanie do wyjaśnień", "days": 2,
		"body": "Szanowni Państwo,\n\nskarga na hałas nie została rozwiązana. Prosimy o wskazanie sposobu jej rozpatrzenia. Brak odpowiedzi spowoduje przekazanie sprawy do urzędu.",
		"choices": [
			{"text": "Poproś o mediację", "hint": "Niskie ryzyko", "next": "agreement"},
			{"text": "Poproś o ocenę urzędu", "hint": "Wysokie ryzyko", "next": "inspection"},
		],
		"timeout": {"next": "inspection"},
	},
	"inspection": {
		"letter": true, "from": "Urząd miasta", "subject": "Rozpatrzenie skargi", "kind": 1,
		"body": "Skargę na hałas w lokalu przekazano do komisariatu.",
	},
	"story0": {
		"from": "Recepcja",
		"subject": "Klucz numer 13",
		"body": "W zeszycie klucz do biura pobrał „Pan w swetrze”. Mamy trzech takich panów i jeden sweter w szatni. Kto potwierdzi odbiór?",
		"days": 2,
		"choices": [
			{
				"text": "Sprawdź podpisy z recepcją",
				"hint": "Niskie ryzyko",
				"next": "reply0",
				"delay": 1
			},
			{
				"text": "Zostaw wpis bez zmian",
				"hint": "Wysokie ryzyko",
				"next": "case0"
			}
		],
		"timeout": {
			"next": "case0"
		}
	},
	"reply0": {
		"from": "Recepcja",
		"subject": "Klucz wrócił",
		"body": "Znaleźliśmy podpis na odwrocie kartki. Sweter też już odebrany."
	},
	"case0": {
		"from": "Komisariat",
		"subject": "Dostęp do lokalu",
		"body": "W rejestrze wejść brakuje potwierdzenia odbioru klucza.",
		"letter": true,
		"kind": 0
	},
	"story1": {
		"from": "Sąsiadka z parteru",
		"subject": "Kolejka pod drzwiami",
		"body": "Od rana na klatce stoją ludzie z numerkami. Czy kandydaci do pracy mogliby czekać w środku? Mój pies właśnie dostał numer 14.",
		"days": 2,
		"choices": [
			{
				"text": "Zaproś gości do środka",
				"hint": "Niskie ryzyko",
				"next": "reply1",
				"delay": 1
			},
			{
				"text": "Zostaw kolejkę na klatce",
				"hint": "Wysokie ryzyko",
				"next": "case1"
			}
		],
		"timeout": {
			"next": "case1"
		}
	},
	"reply1": {
		"from": "Sąsiadka z parteru",
		"subject": "Klatka znów wolna",
		"body": "Dziękuję za szybką reakcję. Pies rezygnuje z rekrutacji."
	},
	"case1": {
		"from": "Komisariat",
		"subject": "Skarga lokatorów",
		"body": "Mieszkańcy zgłaszają utrudnienia w dostępie do klatki schodowej.",
		"letter": true,
		"kind": 1
	},
	"story2": {
		"from": "Biuro obsługi",
		"subject": "Trzeci telefon",
		"body": "Pani Irena prosiła o zakończenie kontaktu. Dziś znów zadzwonił do niej ktoś z biura. Chce pisemnej odpowiedzi.",
		"days": 2,
		"choices": [
			{
				"text": "Przeproś i potwierdź rezygnację",
				"hint": "Niskie ryzyko",
				"next": "reply2",
				"delay": 1
			},
			{
				"text": "Odeślij do centrali",
				"hint": "Wysokie ryzyko",
				"next": "case2"
			}
		],
		"timeout": {
			"next": "case2"
		}
	},
	"reply2": {
		"from": "Biuro obsługi",
		"subject": "Reklamacja wycofana",
		"body": "Pani Irena przyjęła przeprosiny i wycofała zgłoszenie."
	},
	"case2": {
		"from": "Komisariat",
		"subject": "Skarga abonenta",
		"body": "Do komisariatu wpłynęło zgłoszenie o powtarzających się połączeniach.",
		"letter": true,
		"kind": 2
	},
	"story3": {
		"from": "Księgowość",
		"subject": "Dwa adresy biura",
		"body": "Na umowie widnieje lokal 6, na fakturze 9. Ktoś obrócił tabliczkę podczas malowania. Potrzebuję potwierdzenia adresu.",
		"days": 2,
		"choices": [
			{
				"text": "Zleć korektę dokumentów",
				"hint": "Niskie ryzyko",
				"next": "reply3",
				"delay": 1
			},
			{
				"text": "Odłóż korektę",
				"hint": "Wysokie ryzyko",
				"next": "case3"
			}
		],
		"timeout": {
			"next": "case3"
		}
	},
	"reply3": {
		"from": "Księgowość",
		"subject": "Adres poprawiony",
		"body": "Administrator potwierdził numer lokalu. Faktura po korekcie jest już w archiwum."
	},
	"case3": {
		"from": "Komisariat",
		"subject": "Rozbieżność w aktach",
		"body": "W dokumentacji lokalu wskazano dwa różne adresy prowadzenia działalności.",
		"letter": true,
		"kind": 3
	},
	"story4": {
		"from": "Zespół wieczorny",
		"subject": "Czyje to nadgodziny?",
		"body": "Na grafiku podpisano mnie pod zmianą, na której mnie nie było. Kierownik twierdzi, że ktoś się zamienił. Możemy to sprawdzić?",
		"days": 2,
		"choices": [
			{
				"text": "Porównaj grafik z listą obecności",
				"hint": "Niskie ryzyko",
				"next": "reply4",
				"delay": 1
			},
			{
				"text": "Uznaj grafik za ostateczny",
				"hint": "Wysokie ryzyko",
				"next": "case4"
			}
		],
		"timeout": {
			"next": "case4"
		}
	},
	"reply4": {
		"from": "Zespół wieczorny",
		"subject": "Grafik uzgodniony",
		"body": "Znaleźliśmy wniosek o zamianę. Obie osoby potwierdziły godziny."
	},
	"case4": {
		"from": "Komisariat",
		"subject": "Zeznania zespołu",
		"body": "Pracownik zgłosił niezgodność zapisów czasu pracy.",
		"letter": true,
		"kind": 4
	},
	"story5": {
		"from": "Portiernia",
		"subject": "Paczka bez adresata",
		"body": "Na portierni leży karton z napisem „pilne, do szefa”. Nikt nie zna nadawcy. W środku podobno są dokumenty waszego biura.",
		"days": 2,
		"choices": [
			{
				"text": "Przekaż przesyłkę do wyjaśnienia",
				"hint": "Niskie ryzyko",
				"next": "reply5",
				"delay": 1
			},
			{
				"text": "Odmów przyjęcia bez wyjaśnień",
				"hint": "Wysokie ryzyko",
				"next": "case5"
			}
		],
		"timeout": {
			"next": "case5"
		}
	},
	"reply5": {
		"from": "Portiernia",
		"subject": "Pomyłka kuriera",
		"body": "Przesyłka trafiła pod właściwy adres. Szef z sąsiedniego budynku dziękuje."
	},
	"case5": {
		"from": "Komisariat",
		"subject": "Anonimowe pismo",
		"body": "Wpłynęło anonimowe zawiadomienie dotyczące obiegu dokumentów.",
		"letter": true,
		"kind": 5
	},
	"story6": {
		"from": "Ochrona",
		"subject": "Światła o trzeciej",
		"body": "Czujnik zarejestrował ruch w zamkniętym biurze. Na zdjęciu widać tylko fragment czegoś puszystego. Możemy sprawdzić lokal?",
		"days": 2,
		"choices": [
			{
				"text": "Umów oględziny z ochroną",
				"hint": "Niskie ryzyko",
				"next": "reply6",
				"delay": 1
			},
			{
				"text": "Odrzuć prośbę",
				"hint": "Wysokie ryzyko",
				"next": "case6"
			}
		],
		"timeout": {
			"next": "case6"
		}
	},
	"reply6": {
		"from": "Ochrona",
		"subject": "Nocny gość",
		"body": "Sprawca miał cztery łapy i identyfikator z imieniem Filemon. Właściciel odebrał kota."
	},
	"case6": {
		"from": "Komisariat",
		"subject": "Nocny alarm",
		"body": "Ochrona przekazała zgłoszenie o ruchu w lokalu poza godzinami pracy.",
		"letter": true,
		"kind": 6
	},
	"info0": {
		"from": "IT",
		"subject": "Test mikrofonu",
		"body": "Przypominamy, że przycisk wyciszenia działa w obie strony. Dziękujemy za wczorajszy koncert."
	},
	"info1": {
		"from": "Sekretariat",
		"subject": "Terminy pism",
		"body": "W kartotece sprawdzisz dzień rozpatrzenia sprawy. Po zamknięciu sprawy jej wpis zostaje w aktach."
	},
	"info2": {
		"from": "Szkolenia",
		"subject": "Nowy zakres obowiązków",
		"body": "Od dziś trafiają do Ciebie także zgłoszenia dotyczące dokumentacji biura. Sprawdzaj obie zakładki poczty."
	},
	"notice0": {
		"letter": true,
		"from": "Komisariat",
		"subject": "Pierwsze pouczenie",
		"body": "W protokole odnotowano uchybienie. Prosimy zapoznać się z wynikiem kontroli.\n\nWydział kontroli"
	},
	"notice1": {
		"letter": true,
		"from": "Komisariat",
		"subject": "Powtórne uchybienie",
		"body": "W aktach znajduje się już wcześniejszy protokół z zastrzeżeniami.\n\nWydział kontroli"
	},
	"notice2": {
		"letter": true,
		"from": "Komisariat",
		"subject": "Weryfikacja akt",
		"body": "Kolejna kontrola zakończyła się zastrzeżeniami. Porównamy zapisy z poprzednimi protokołami.\n\nWydział kontroli"
	},
	"notice3": {
		"letter": true,
		"from": "Komisariat",
		"subject": "Wezwanie do poprawy",
		"body": "Prosimy o przegląd procedur biura w związku z powtarzającymi się uchybieniami.\n\nWydział kontroli"
	},
	"notice4": {
		"letter": true,
		"from": "Komisariat",
		"subject": "Ostrzeżenie końcowe",
		"body": "Utrzymujemy wcześniejsze zastrzeżenia. Dalsze uchybienia nadal będą odnotowywane w kartotece.\n\nWydział kontroli"
	},
}
