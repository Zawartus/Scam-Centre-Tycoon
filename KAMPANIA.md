# Scam Centre Tycoon — kampania

W Godocie 4.8 uruchom projekt klawiszem **F5**. Scena startowa to `Sceny/start.tscn`. Uruchomienie samej sceny `Sceny/Test.tscn` otwiera od razu biuro, co ułatwia testowanie.

## Pierwszy dzień

1. Wybierz **Kampania** lub **Freeplay**, wpisz nazwę firmy i imię szefa. Wybierz start z podpowiedziami.
2. W **Budowie** (B) kup biurko. Pierwsze kliknięcie pokazuje podgląd, drugie zatwierdza.
3. W **Zespole** (V) zatrudnij kandydata. Wróć do Budowy, kliknij biurko prawym przyciskiem i przypisz osobę. Po wyjściu z Budowy kliknij biurko, żeby sprawdzić statystyki, warunki i ulepszenia.
4. W **Scamach** (C) rozegraj rozmowę. Podejrzliwość klienta wpływa na wypłatę. Po wygranej wybierz **Zarządzaj** i wyznacz maksymalnie trzy osoby do tego samego scenariusza. Pracownicy ponawiają rozmowy automatycznie. Przerwy rozpoczynasz i kończysz ręcznie.
5. Otwórz **Firmę** (G), żeby odebrać nagrody za misje, zmienić wygląd właściciela, szkolić zespół lub zaplanować przeprowadzkę. Talenty są pod T, finanse pod F. Doba trwa 180 sekund aktywnej symulacji.

## Poczta, ryzyko i zakończenia

- M otwiera pocztę. Po każdym dniu przychodzi jedna z 32 spraw, dopóki skrzynka nie jest pełna. Każda ma dwie odpowiedzi. Wynik zmienia gotówkę, morale lub zainteresowanie policji. Nie można ponownie rozliczyć tej samej wiadomości.
- Podejrzliwość klienta dotyczy jednej rozmowy. Policja obserwuje całą firmę. Codziennie przybywają 4 punkty, a każda osoba z morale poniżej 40 dodaje 2 punkty, łącznie do 10. Zgłoszenie pracownika oznacza dodatkowe 5 punktów. Błędy w pracy i zgłoszenia klientów także podnoszą wskaźnik.
- W **Poczta i wpływy → Wpływy** dostępne są darowizny, pralnia, policja i skarbówka. Pralnia kosztuje 1500 zł. Co 30 sekund może pobrać 25 zł i zmniejszyć dodatni wskaźnik o 3 punkty.
- Przy 100 punktach czas się zatrzymuje. Zapłać kwotę z ultimatum albo wybierz więzienie. Trzy kolejne rozliczenia z ujemnym saldem uruchamiają zakończenie z gangiem. Sama niespłacona pożyczka przy dodatnim saldzie nie uruchamia tego zakończenia.
- Kampania kończy się po osiągnięciu poziomu 25 i odblokowaniu 15 rozmów. Sąd odczytuje zeznanie związane z największą sumą strat. Poniżej 47 000 punktów finałem jest „Cisza po sygnale”, od 47 000 „Pierwsze strony gazet”, a od 70 000 „Proces stulecia”. Każdy z tych wariantów kończy się więzieniem.
- Po wyroku można kontynuować zarządzanie firmą w trybie freeplay. Można go też uruchomić od początku w menu głównym. Ten tryb pomija finał fabularny. Pozostają koszty, długi i ryzyko policyjnego ultimatum.

## Akta i interfejs

Żółty wykrzyknik nad biurkiem otwiera zeznanie lub pocztę. Wszystkie akta są też dostępne pod M → Akta. Pięć historii dotyczy podejrzanych SMS-ów, linków, fałszywych zbiórek, podrobionych stron i podszywania się pod markę. Po przeczytaniu zeznania można odpowiedzieć na pytanie o bezpieczeństwo. Gra wyjaśni, na co zwrócić uwagę.

Każde 10 zł strat to jeden punkt, a jednostka chaosu daje 25 punktów. Dochodzą punkty za poziom, odblokowane rozmowy, pracę zespołu i saldo po odjęciu długu. Obniżenie zainteresowania policji nie cofa strat ani chaosu. W starszych zapisach nowe liczniki zaczynają się od zera. Kwoty przeszły na złote bez zmiany wartości liczbowych.

Na dolnym pasku od lewej są budowa, poczta, rozmowy, zespół, firma i talenty. Kliknij kwotę, żeby otworzyć finanse. Pomarańczowa zębatka otwiera menu z ustawieniami i zapisem. Gra startuje 8 lipca 2008. Przy dacie widać pogodę i temperaturę na zewnątrz. Kliknięcie daty przywraca położenie kamery.

## Sterowanie i zapis

Esc wraca do poprzedniego widoku, a w biurze otwiera pauzę. Użyj Ctrl+S i Ctrl+L do zapisu i wczytania. Przy zmianie języka wpisy historii mogą zachować język z chwili ich utworzenia.

Na padzie lewy drążek steruje kursorem, prawy przewija. A wybiera, X otwiera menu obiektu, B cofa, Y odbija mebel, a Start otwiera menu. Strzałki w lewo, w górę, w prawo i w dół otwierają odpowiednio Budowę, Scamy, Zespół i Firmę. Przyciski naramienne zmieniają powiększenie, a Back otwiera pocztę. Wybór pola nazwy przyciskiem A pokazuje klawiaturę ekranową.

Zapis biura znajduje się w `user://sct_office_v1.json`. Profil `user://tycoon_profile.cfg` przechowuje ustawienia, dziewięć osiągnięć i lokalny ranking dziesięciu rozgrywek. Każda firma ma jeden najlepszy wynik na rozgrywkę. Profil nie wymaga konta Steam.

## Kontrola po zmianach

Po imporcie projektu uruchom kolejno poniższe polecenia w katalogu gry.

```powershell
godot --headless --script res://tests/worker_flow.gd
godot --headless --script res://tests/comfort_flow.gd
godot --headless --script res://tests/police_flow.gd
godot --headless --script res://tests/campaign_flow.gd
godot --headless --script res://tests/release_flow.gd
godot --headless --script res://tests/story_flow.gd
```

Przed publikacją sprawdź fizyczny pad, okna potwierdzenia, tryby pełnoekranowe i synchronizację na docelowym monitorze. Przejdź też kampanię w normalnym tempie, żeby ocenić balans.
