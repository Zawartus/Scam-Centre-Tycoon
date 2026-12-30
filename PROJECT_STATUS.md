# Scam Center Tycoon — stan projektu i plan testów

## Etap 18 — biuro, kadry i drzewko talentów • po scaleniu 05d5e91

### Jak przejść od budowy do pracy

1. Kliknij licznik zespołu w lewym górnym rogu albo naciśnij **V**. Jeśli brakuje etatów, wśród kandydatów jest przycisk **Postaw biurko**. Otwiera budowę z wybranym meblem. Pierwsze kliknięcie pola pokazuje podgląd, drugie zatwierdza zakup.
2. Wróć do biura i kliknij puste biurko lewym przyciskiem. Możesz wskazać zatrudnioną osobę bez przydziału lub zacząć rekrutację na to konkretne miejsce. Po podpisaniu umowy pracownik idzie do wybranego biurka. Zamknięcie kadr lub zmiana zakładki kasuje cel rekrutacji. Zwykła rekrutacja uruchomiona przez **V** zachowuje dotychczasowy ręczny wybór miejsca.
3. Na zajętym stanowisku przycisk **Teczka** wybiera właściwą osobę w kadrach. Przycisk **Biurko** w nagłówku kadr prowadzi do jej stanowiska. **Pokaż w biurze** nadal śledzi osobę, również podczas spaceru.
4. **Zadanie**, kliknięcie stawki na teczce albo **C** przy wybranej osobie otwiera listę rozmów dla niej. Odblokowany scenariusz można przypisać lub odpiąć. Zmiana w trakcie rozmowy wymaga potwierdzenia. Na czas decyzji symulacja czeka. Po powrocie z okna zadania widać tę samą teczkę albo stanowisko. Poza tym kontekstem **C** otwiera zarządzanie zespołem.
5. Przy biurku otwórz **Warunki**. Gdy brakuje światła, skrót prowadzi do lampy. Przy nadmiernej temperaturze proponuje klimatyzator, w pozostałych przypadkach roślinę. Katalog oznacza numer docelowego biurka i pokazuje, czy znajduje się w zasięgu. Przed zakupem sprawdź też komunikat o dostępie do krzesła. **Talenty** otwierają drzewko z możliwością powrotu do tych samych warunków. Ergonomia zmienia komfort od razu.

### Jak są połączone skrypty

- `Skrypty/test.gd` koordynuje przejścia między widokami. `workers_ui.gd` pamięta w `hiring_for` tylko numer biurka w bieżącej rekrutacji. Sygnał `WorkerManager.worker_hired` dopiero po przyjęciu kandydata uruchamia `assign_employee()`. Ta sama funkcja obsługuje listę przy biurku i PPM. Nadal jest jeden limit zatrudnienia i jeden system tras.
- `Skrypty/desk_overlay.gd` wyświetla obsadę, paski potrzeb, warunki i sprzęt. `Scripts/case_panel.gd` przechowuje wybraną osobę do zamknięcia panelu. Obowiązujące uprawnienia, limit zespołu i przypisania sprawdza istniejący `ScamManager.assign()`. Nie zmieniono stawek, cen, zasad talentów ani formatu zapisu v9.
- `Skrypty/office_details.gd` tworzy w Godocie pikselowe okna, tablicę i tarczę. `office.gd` ustawia je na ścianach, rysuje światło i podświetlenie pod biurkiem. Zegar czyta bieżący czas dnia. Oświetlenie jest dekoracyjne, premie wylicza nadal `office_conditions.gd`. `ui_style.gd` zawiera ikony. Pasek, kafelki talentów i wykres finansów używają tego samego kroju co teczki.
- Pasek pod gwiazdą pokazuje postęp zespołu do kolejnego punktu talentu. Pasek pod słuchawkami dotyczy osobnego poziomu biura. Saldo w katalogu otwiera finanse bez porzucania podglądu mebla.

### Weryfikacja

Godot 4.8. Dziesięć wcześniejszych zestawów zaliczyło 680 sprawdzeń. Nowy `godot --headless --path . --script res://tests/office_links.gd` zaliczył 34 sprawdzenia przejść, anulowania rekrutacji, sprzętu, talentów, komfortu, zadania i powrotu. Łącznie **714/714** w 11 zestawach. Test dodaje budżet i odblokowuje przykładową rozmowę wyłącznie w osobnym procesie.

Dodatkowo sprawdzono w silniku 17 interakcji za pomocą zdarzeń myszy i powtórzono ścieżkę z `office_links` z renderowaniem 1280 × 720. Przy 1024 × 768, 1280 × 720, 1920 × 1080 i 1920 × 810 sprawdzono granice 16 elementów interfejsu. To sprawdzenie geometrii. Czytelność w długiej rozgrywce z pełnym biurem warto jeszcze ocenić ręcznie.

## Etap 17 — scalenie EnvoMCP i BartekenvMCP • 30.12.2026

Punkty wyjścia to `EnvoMCP` (`c9089e0`) i `BartekenvMCP` (`7541590`). Przy rozwiązywaniu 16 konfliktów pierwszeństwo miał interfejs i sposób obsługi biura z EnvoMCP. Starsze wpisy poniżej opisują poprzednie wersje gry.

### Jak sprawdzić zmiany w grze

| Działanie | Wynik |
| --- | --- |
| **B** i dwa kliknięcia LPM na siatce | Podgląd i zakup mebla. **R** odbija podgląd, **Esc** go anuluje. PPM na meblu w budowie otwiera przenoszenie, odbicie, sprzedaż i obsadę. Sam ruch istniejącego mebla nie kosztuje pieniędzy. |
| **V** otwiera kadry | Na teczce widać stawkę i cechę wpływającą na pracę. Temperament pod portretem nadal steruje zachowaniem postaci. Zakładka Sprzątanie pozwala zatrudnić Irenę bez zajmowania etatu przy biurku. |
| LPM na biurku w widoku biura | Panel stanowiska pokazuje pracownika, warunki i ulepszenia. Przerwa z tego panelu rezerwuje biurko. Przerwa z teczki lub PPM odłącza osobę od stanowiska. Automatyczna przerwa zachowuje przydział i korzysta z progów 20 i 80 energii. |
| **T** otwiera talenty | LPM wydaje punkt, PPM go zwraca, jeśli nie jest wymagany przez inny talent. Ergonomia zwiększa komfort o 3 za poziom. Na starcie są 2 punkty, kolejny wpada po 120 sekundach łącznej pracy zespołu. |
| **F**, **C**, **Esc** | Finanse i tempo, rozmowy i przydział zadań, powrót z panelu. Rozmowa w głównej scenie korzysta z dźwięków biura. Zębatka nadal otwiera ustawienia dźwięku. |

### Gdzie szukać logiki

- `Sceny/Test.tscn` i `Skrypty/test.gd` łączą siatkę, katalog, `HUD/DeskPicker`, `HUD/Workers`, pasek i panel biurka. `Skrypty/toolbar.gd` obsługuje wspólne skróty. Zmiany w panelach Bartka korzystają z tego samego stanu `ScamManager.economy`. Samo otwarcie drzewa nie tworzy drugiej gry.
- `WorkerManager.free_workers` to liczba wolnych **etatów**. Zatrudnienie zajmuje etat nawet przed wskazaniem krzesła. `assigned_worker` na biurku i `workplace_id` pracownika opisują przydział. `station` wskazuje na wspólny obiekt sprzętu. Po odłączeniu referencje są czyszczone.
- Trasy, kolejki do ekspresu, powroty i animacje zespołu obsługuje `Skrypty/Workers/office_walks.gd`. `office_crew.gd` pilnuje progów przerw. `office_actor.gd` obsługuje sprzątaczkę. Pracownik w drodze zachowuje przydział. Po zajęciu krzesła `working()` sygnalizuje faktyczną pracę. Podczas marszu nie rosną przychód, doświadczenie ani brud. Zachowano dotychczasowe zachowanie w razie całkowicie zablokowanego dojścia. `_plan_return` kończy wtedy marsz od razu i umieszcza pracownika przy biurku.
- `_process(delta)` w `test.gd` wywołuje `update_worker_stats(delta)`. Jeden zegar w `economy.gd` rozlicza pracę, energię, morale, pensje i postęp talentów. Usunięto `WorkerStatsTimer`. `work_seconds` jest źródłem czasu pracy. Teczka pokazuje 1 XP co 5 sekund i 12 XP na poziom. `office_conditions.gd` oblicza komfort na podstawie wyposażenia, światła, temperatury, hałasu, miejsca i brudu.

### Zgodność zapisu

Plik nadal nazywa się `user://sct_office_v1.json`. Nowy format ma numer **9**. `Skrypty/office_save.gd` rozpoznaje wersję przed zmianą identyfikatorów. W v1 numery 3 i 4 oznaczają drukarkę i ekspres. W v2–v8 pochodzących z gałęzi Bartka oznaczały lampę i klimatyzator, więc przy odczycie stają się 5 i 6. W v9 wszystkie sześć rodzajów może występować równocześnie. Stare kroki pracy v1 przechodzą na sekundy. Starsza wersja gry nie przeczyta v9. Przed powrotem do starej gałęzi warto zachować osobną kopię wcześniejszego zapisu.

### Weryfikacja

Godot 4.8, polecenie `godot --headless --path . --script res://tests/NAZWA.gd`. Każdy zestaw działa w osobnym procesie. Testy większych biur używają dodatkowego budżetu wyłącznie w teście.

| Zestaw | Zaliczone sprawdzenia |
| --- | ---: |
| `worker_flow` | 49 |
| `office_audio` | 74 |
| `auto_breaks` | 48 |
| `worker_personality` | 92 |
| `office_walks` | 66 |
| `comfort_flow` | 30 |
| `police_flow` | 19 |
| `office_save` | 84 |
| `equipment_and_assignment` | 112 |
| `desk_access` | 106 |
| **Razem** | **680** |

Po odświeżeniu importu w docelowym repozytorium uruchomiono scenę główną i wszystkie powyższe zestawy. Dodatkowy test przekazujący zdarzenia myszy do silnika zaliczył 17/17 sprawdzeń w trybie bez okna oraz z renderowaniem. Obejmował m.in. oba przyciski myszy w drzewku, kliknięcie postaci przy biurku, przerwę z rezerwacją, wejście do rozmowy i powrót do biura oraz zatrudnienie i zwolnienie sprzątaczki.

Wczytano również dwie rzeczywiste kopie v1 (2 osoby, odpowiednio 3 i 12 mebli) i zapisano wynik w katalogu testowym. Wersję v8 sprawdzono na danych testowych. Przejrzano zrzuty z Godota przy 1280 × 720, w tym obie teczki, sprzątanie, stanowisko, budowę i drzewko. Do ręcznego sprawdzenia w dłuższej grze pozostają czytelność paneli przy nietypowych proporcjach okna oraz balans kosztów, przychodów i talentów.

## Etap 16 — efekty dźwiękowe i odgłosy biura • 30.12.2026

### Co słychać w grze

W **zębatce → Sterowanie i dźwięk** są dwa suwaki. **Efekty** (domyślnie 80%) obejmują krótkie dźwięki z obu scen. **Tło biura** (70%) reguluje gwar i klawiatury. Wartość 0% wycisza daną grupę. Po puszczeniu pierwszego suwaka można usłyszeć próbkę. Ustawienia zapisują się po zamknięciu okna w `user://sct_audio.cfg`, niezależnie od zapisu rozgrywki v1.

| Zdarzenie | Dźwięk |
| --- | --- |
| Budowa, pasek, wybór kategorii i mebla, PPM | Krótkie efekty otwarcia, zamknięcia i wyboru |
| Odbicie, postawienie, przeniesienie i usunięcie | Klawisz, stuknięcie lub zamknięcie. Próba zatwierdzenia na zajętym polu daje sygnał odmowy. Sam ruch podglądu jest cichy. |
| Otwarcie kadr, zmiana zakładki lub teczki, zwolnienie | Szeleszczący papier |
| Zatrudnienie, przydział i przerwa ręczna | Pieczątka po zatrudnieniu, klawisz po udanym przydziale i krótki odgłos odłączenia |
| Zapis, odczyt i błąd | Powrót karetki, papier i sygnał odmowy. Odtworzenie biura nie powtarza odgłosów budowy ani zatrudnienia. |
| Rozmowa w `Sceny/scam_test.tscn` | Wybieranie numeru, kliknięcie odpowiedzi i monety przy dodatniej wypłacie. Zgłoszenie daje wibrację. |

Puste biuro jest ciche. Zatrudnienie pierwszej osoby uruchamia gwar. Pisanie zaczyna się, gdy ktoś zajmie krzesło. Podczas marszu, przerwy ręcznej i automatycznej ta osoba nie zwiększa głośności klawiatur. W kadrach tło cichnie do 32% bieżącego poziomu. Po wyjściu wraca płynnie. Osobną scenę rozmowy można uruchomić przez **F6** na `Sceny/scam_test.tscn`. Główna scena `Sceny/Test.tscn` nadal jej nie otwiera.

### Gdzie zmieniać dźwięki

- `Skrypty/sfx.gd` przechowuje tabelę `CLIPS`. W każdym wpisie jest plik i korekta w dB. Aby ściszyć np. pieczątkę, zmniejsz drugą liczbę w `stamp` z −5 do −8. Węzeł `Sfx` ma cztery odtwarzacze `Voice1`–`Voice4`. Kolejny taki sam efekt zastępuje poprzednie odtworzenie. Suwaki w `Skrypty/toolbar.gd` nie zmieniają głośności muzyki ani systemu.
- `Skrypty/office_audio.gd` rozszerza ten skrypt o dwa wspólne odtwarzacze `Room` i `Typing`. Liczy osoby, dla których `is_working()` jest prawdziwe i które zakończyły marsz. Reaguje na sygnały kadr, zmianę widoku oraz `office_walks.seating_changed`. Pętle korzystają z kopii strumieni. Start nagrania klawiatur omija 13 sekund wstępnego szumu. Po ustaleniu głośności skrypt wyłącza przetwarzanie klatek.
- `worker_manager.gd` emituje `worker_hired` i `worker_fired` po udanych operacjach. Zwykłe `employees_changed` służy też do wczytywania, więc nie uruchamia pieczątki. `Skrypty/test.gd` obsługuje akcje budowy i przydziału. Katalog i lista pracowników zgłaszają zmianę kategorii lub profilu. `Scripts/scam_encounter_ui.gd` reaguje na dotychczasowe zdarzenia rozmowy. `ScamManager`, obliczenia wypłaty, statystyki i reguły zatrudnienia pozostały bez zmian.

### Źródła i testy

Z [folderu SFX zespołu](https://drive.google.com/drive/folders/1gYhMHmdQJNtwvxa7TM17N6j3fTpLIyOF?usp=sharing) wykorzystano **14 nagrań**. W `SFX/` jest 13 nowych plików z ustawieniami importu oraz istniejący `freesound_community-office-ambience-24734.mp3`. Zestaw obejmuje COLORALPHA `MI_SFX` 04, 18, 24, 39 i 49 w WAV, papier, pieczątkę i dwa efekty maszyny do pisania z `free-office-sounds-audio`, tło, klawiaturę, wybieranie numeru, wibrację i zbieranie monet. Zachowano oryginalne nazwy. Pominięto duplikaty formatów, alternatywne warianty i pętle muzyczne. W Office → free-office-sounds-audio jest README z warunkami pakietu. Pozostałe źródła wymagają osobnego sprawdzenia warunków przed publikacją gry.

Godot 4.8 Steam, **584/584 sprawdzeń** w ośmiu zestawach, wszystkie kody wyjścia 0. Nowy test `godot --headless --path . --script res://tests/office_audio.gd` przeszedł 74/74. Włącza odtwarzanie jawnie w trybie bez ekranu, używa własnych ścieżek i mierzy sygnał z miksera przez `AudioEffectRecord`. Sprawdza też ciszę przy podglądzie, przydział, przerwy, zapis i odczyt, oba suwaki i wywołania interfejsu dla różnych wyników rozmowy. Pozostałe siedem zestawów przeszło 510/510 jak w etapie 15.

Godot MCP potwierdził obecność suwaków po kliknięciu zębatki. Przy pierwszym przeładowaniu edytor zgłosił brak pola `playback_enabled`. Ponowne wczytanie najpierw `sfx.gd`, potem `office_audio.gd` zakończyło się bez błędów kompilacji. Po ponownym uruchomieniu obu scen nie pojawiły się nowe błędy ani ostrzeżenia. W folderze roboczym sesji są `SCT16_ustawienia.png` oraz `SCT16_dzwieki.wav`. Nagranie z miksera trwa około 17,5 s. W pokazie skrócono marsz, a na końcu odtworzono kolejno dwa alternatywne wyniki rozmowy.

## Etap 15 — wygląd pracowników, temperamenty i rozmowy • 30.12.2026

### Co widać w grze

Każde z 16 zdjęć z arkusza oraz osobny portret Henryka mają odpowiadającą im postać na planie biura. Kolory ubrań, włosy, okulary i zarost pozostają spójne przy biurku, podczas wstawania, marszu, odpoczynku i powrotu. Dwie osoby z tym samym portretem używają tego samego wyglądu.

W **V → Kandydaci** oraz **V → Pracownicy** pod opisem osoby znajduje się jej temperament. Po najechaniu na oznaczenie widać podpowiedź. Gaduła chętnie staje obok innych i rozpoczyna rozmowę. Oaza spokoju woli odpoczywać przy roślinach i odpowiada na zagadnięcie. Wulkan energii żwawiej pisze i częściej się przeciąga. Cechy dotyczą zachowania i animacji. Nie zmieniono naliczania energii, XP, pensji ani ekonomii.

Żeby zobaczyć rozmowę w kolejce, postaw ekspres z wolnym miejscem obok i wyślij kilka osób na przerwę. Jeżeli dwie osoby stoją na sąsiednich polach, jedna może zagadnąć drugą. Dymek z liniami oznacza wypowiedź, uśmiech odpowiedź. Osoba mówiąca gestykuluje, a słuchająca kiwa głową. Rozmowa trwa około 3,6 sekundy. Obsługa przy ekspresie i powrót do biurka mają pierwszeństwo. Podczas picia kawy nie można równocześnie rozmawiać.

### Kod i zapis

- `Skrypty/Workers/worker_look.gd` przechowuje palety, fryzury i detale twarzy. `Look.profile()` korzysta z istniejącego numeru `portrait_slot` oraz `has_first_profile()` dla Henryka. To ręcznie dopasowane profile. Podmiana portretu na inny w przyszłości wymaga dopasowania jego profilu w tej tabeli.
- `walk_art.gd`, `portrait.gd` i `seated_worker.gd` korzystają z jednego wyglądu, a pamięć klatek jest rozdzielona według profilu. W `Assety/Workers/worker_art.tres` można opcjonalnie wskazać paski **Talk** i **Listen**, każdy o wymiarach 768 × 64 px (16 klatek 48 × 64 px). Wszystkie ręcznie przypisane paski i pozy przy biurku mają pierwszeństwo dla całego zespołu. Puste pola pozwalają grze generować różne sylwetki. Dotychczasowe portrety i ich arkusz pozostały bez zmian.
- `worker_data.gd` definiuje trzy temperamenty i ich opisy. `worker_manager.gd` przydziela je cyklicznie według ID, niezależnie od zdjęcia. `Sceny/worker_card.gd` pokazuje cechę na karcie. `Skrypty/office_save.gd` odczytuje i zapisuje opcjonalne pole `temperament` (0–2) w formacie v1. Dla wcześniejszych zapisów obowiązuje ta sama reguła według ID. Trwające rozmowy są chwilową animacją i nie trafiają do zapisu.
- `office_walks.gd` co ćwierć sekundy sprawdza sąsiadujące pola i kojarzy stojące osoby w pary. Zmiana celu, wejście do obsługi, zwolnienie pracownika i odczyt gry usuwają parę. `walking_worker.gd` synchronizuje kierunek spojrzenia, gesty, odpowiedź, dymki i odpoczynek przed następną rozmową. Te zachowania nie zatrzymują postępu kolejki.

### Weryfikacja

Godot 4.8 Steam, **510/510 sprawdzeń**, kody wyjścia 0. Nowy test to `godot --headless --path . --script res://tests/worker_personality.gd` (92/92). Obejmuje 17 wyglądów w marszu i przy biurku, animacje rozmowy, pierwszeństwo własnego paska, pauzę w kadrach, zmianę rozmówcy, obsługę przy ekspresie, przerwanie rozmowy przy powrocie i zwolnieniu, zapis v1 oraz walidację cechy. Pozostałe wyniki to `auto_breaks.gd` 47/47, `desk_access.gd` 106/106, `office_walks.gd` 65/65, `office_save.gd` 60/60, `equipment_and_assignment.gd` 110/110 i `worker_flow.gd` 30/30. Po ponownym uruchomieniu głównej sceny przez Godot MCP nie odnotowano błędów ani ostrzeżeń.

W folderze roboczym sesji są `SCT15_postacie.png`, `SCT15_karta.png`, `SCT15_dialog.gif`, `SCT15_rozmowy.gif` oraz `SCT15_animacje.zip`. Plansza porównawcza i nagrania powstały w Godocie. W pokazie użyto biura testowego, zbliżenia kamery i skróconego oczekiwania na regenerację. Archiwum zawiera 204 odczytane kontrolnie pliki PNG (łącznie 2482 klatki w 17 folderach) i instrukcję dla grafika. Gra działa bez importu tej paczki.

## Etap 14 — automatyczne przerwy, kolejki do ekspresów i mijanie się • 30.12.2026

### Jak grać

- W **V → Pracownicy** wybierz osobę. Nad teczką znajduje się jej własny przełącznik **Automatyczne przerwy** (domyślnie włączony). Ostrzeżenie o zmęczeniu wciąż pojawia się poniżej 30 energii. Przy 20 lub mniej pracownik robi przerwę. Gdy odzyska co najmniej 80 energii, wraca do swojego biurka, również po jego przesunięciu. Progi są pierwszą wersją do przetestowania w grze.
- Podczas automatycznej przerwy biurko pozostaje zarezerwowane. Wyłączenie opcji skraca taką przerwę i kieruje pracownika do pracy. **Odłącz od biurka** na karcie lub w menu PPM zamienia ją na ręczną. Zwykła akcja **Daj przerwę** wciąż odłącza od stanowiska. Po przerwie ręcznej gracz sam wybiera biurko. Żadna przerwa nie zwalnia etatu.
- Każdy dostępny ekspres obsługuje jedną osobę naraz. Filiżanka oznacza picie kawy, ruchome kropki oznaczają czekanie. Miejsce w kolejce widać w teczce i na liście. Po wypiciu kawy pracownik ustępuje następnej osobie i odpoczywa w innym miejscu. Przy braku ekspresu może odpocząć przy roślinie lub na innym wolnym polu. Przy odciętym wyjściu odpoczywa na krześle i może wstać po odblokowaniu drogi.

### Jak działa kod

- W `Skrypty/Workers/worker_data.gd` funkcja `has_workplace()` odpowiada za przydział, a `is_working()` wyklucza automatyczną przerwę. `auto_breaks_enabled` to ustawienie osoby, `on_auto_break` to bieżący stan. Stałe `BREAK_ENERGY` i `RESUME_ENERGY` określają progi. Skrypty wymagające aktywnej pracy mogą korzystać z `is_working()`. Logika ekonomii i ScamManager pozostają bez zmian.
- `Skrypty/test.gd → update_worker_stats()` nadal wykonuje jeden krok co 5 sekund. Praca kosztuje 2 energii, przerwa przywraca 3 i nie daje XP. Przy odpoczynku od 20 do 80 upływa 100 sekund. Sama kawa jest animacją i nie daje dodatkowego bonusu. Powrót do pracy jest liczony od skierowania do biurka, jak w dotychczasowym przydziale. Podczas przesuwania mebli zmiana trybu czeka na kolejny krok po zakończeniu operacji. Ruch zatrzymuje się w otwartych kadrach i w widoku wyboru biurka, a zegar statystyk nadal działa.
- `Skrypty/Workers/office_walks.gd` zachowuje kolejność zgłoszeń w `_break_order`. `_plan_breaks()` wyznacza osobne cele oraz miejsca oczekujących na podstawie dostępnych przejść, odległości i liczby osób przy ekspresie. `coffee_place` ma wartość 0 poza kolejką, 1 dla osoby obsługiwanej lub zmierzającej do ekspresu, 2 i więcej dla oczekujących. Czas przy ekspresie zaczyna się po dojściu. Po dwóch cyklach animacji picia (około 9,1 s) można ustąpić następnej osobie. Bez kolejki postać wypija kawę w czterech cyklach. Dymki, kierunek spojrzenia i boczny krok są w `Skrypty/Workers/walking_worker.gd`.
- Ruch pod prąd zwiększa koszt trasy. Gdy w wąskim przejściu dwie osoby muszą zamienić się polami, mają pierwszeństwo i robią krok w bok. Przydział pozostaje związany z numerem stanowiska. `basic_desk.gd` czyści stan przerwy automatycznej przy odpięciu. `seated_worker.gd` wstrzymuje pisanie podczas odpoczynku na miejscu.
- `Skrypty/office_save.gd` zapisuje obie flagi jako opcjonalne pola w formacie v1. W starym zapisie automatyka jest włączona i nie ma rozpoczętej automatycznej przerwy. Zapis zachowuje energię i rezerwację. Po wczytaniu trasy i kolejki są wyznaczane od nowa, więc kolejność i moment animacji mogą się różnić. Odzyskiwanie energii nie zależy od miejsca w kolejce.

### Weryfikacja

Godot 4.8 Steam, **416/416 sprawdzeń** z kodami wyjścia 0. Nowy test to `godot --headless --path . --script res://tests/auto_breaks.gd` (47/47). Pozostałe wyniki to `desk_access.gd` 106/106, `office_walks.gd` 63/63, `office_save.gd` 60/60, `equipment_and_assignment.gd` 110/110 oraz `worker_flow.gd` 30/30.

Test obejmuje progi, XP, kliknięcie przełącznika, zapis i odczyt, starsze dane, błędne flagi, ochronę przydziału, przestawienie i usunięcie ekspresu, zwolnienie pierwszej osoby, zablokowane wyjście oraz ręczną zmianę trybu. W scenariuszu 12 osób i dwóch ekspresów sprawdzono obsługę wszystkich osób, położenie stóp i powrót bez zatoru. Uruchomienie głównej sceny przez Godot MCP przebiegło bez ostrzeżeń i błędów. W folderze roboczym sesji są `SCT14_przerwy.gif` i `SCT14_karta.png`. Pokaz Forward+ 1280 × 720 używa trzech testowych wartości energii 22, przyspieszonego ruchu oraz skróconego oczekiwania na regenerację. Nie zmieniano zapisu gracza.

## Etap 13 — pracownicy wychodzący poza biuro po uruchomieniu gry • 30.12.2026

**Objaw i odtworzenie.** Po uruchomieniu głównej sceny (F5) pracownik przechodził przez ścianę i znikał poza podłogą. W układzie ze zgłoszenia biurko zajmuje pole 27, a drukarki pola 33, 28 (odbita) i 43. Numeracja zaczyna się od zera. W starej wersji nowa osoba startowała na nieistniejącym polu 296. Przesunięcie kamery uwidaczniało problem, ale nie było jego przyczyną.

**Przyczyna.** W `Grid/grid.gd` każde przypisanie eksportowanej właściwości przebudowywało całą siatkę. `queue_free()` usuwa węzeł dopiero na końcu klatki. Przy bezpośrednim starcie w kontenerze było 297 dzieci, w tym 233 oczekujące na usunięcie. W `Skrypty/test.gd` metoda `_ready()` wywoływała `walks.setup(self)`, które zapamiętywało zarówno nadmiarowe pola, jak i błędne położenie powiększonego kontenera. Po otwarciu budowy kontener odzyskiwał poprawne wymiary, ale trasy nadal korzystały ze starych współrzędnych. Wcześniejsze testy używały `change_scene_to_file()`, więc przy wejściu sceny do drzewa kolejka była już pusta.

**Poprawka.** Siatka przygotowuje pola raz w swoim `_ready()`, po odczytaniu właściwości i przed `_ready()` głównej sceny. Przy edycji parametrów gotowego kontenera zachowuje istniejące pola, a nadmiarowe odłącza przez `remove_child()` przed `queue_free()`. Od początku ruch i budowanie używają tych samych 64 pól. Dodatkowo w `Skrypty/Workers/chair_path.gd` zmniejszono odchylenie łuku przy monitorze i przesunięcie punktu obrotu. W 28 wariantach przy ścianie punkt między stopami wychodził wcześniej do 1,83 jednostki poza siatkę.

**Jak sprawdzić w grze.** Uruchom grę od nowa, aby ponownie utworzyć mapę ruchu. Jeśli chcesz zachować otwarte biuro, zapisz je przed zatrzymaniem gry (Ctrl+S) i wczytaj po starcie (Ctrl+L). Zapis v1 przechowuje przydziały. Osoba zapisana w drodze do stanowiska po wczytaniu już siedzi przy swoim biurku. Wyślij ją na przerwę i przydziel ponownie albo sprawdź przejście od razu po zatrudnieniu. Dotychczasowa obsługa całkowicie odciętego biurka pozostaje bez zmian.

### Weryfikacja w Godocie 4.8 Steam

- `tests/desk_access.gd` tworzy scenę i dodaje ją do drzewa w jednej klatce. Pięć nowych sprawdzeń odtworzyło usterkę przed zmianą siatki. Obejmują liczbę pól, zgodność z rzeczywistymi środkami komórek, przebieg marszu z przesunięciem i zbliżeniem kamery oraz zajęcie krzesła. Dwa kolejne sprawdzają punkty krzywych dla obu ustawień biurka, wszystkich pól i sąsiadujących wejść.
- **369/369 sprawdzeń**, kody wyjścia 0. Wyniki to `worker_flow.gd` 30/30, `office_save.gd` 60/60, `equipment_and_assignment.gd` 110/110, `office_walks.gd` 63/63 i `desk_access.gd` 106/106. Test dojść można powtórzyć przez `godot --headless --path . --script res://tests/desk_access.gd`.
- Dodatkowe próby w osobnych procesach objęły 448 kombinacji dojścia (47 936 próbek pozycji stóp, wszystkie na podłodze) oraz zapis podczas marszu i odczyt przed otwarciem budowy, przerwę i powrót przez menu PPM. Użyto tymczasowego zapisu. Na nagraniu Forward+ 1280 × 720, 25 kl./s, po przydziale z pola 39 pracownik idzie przez 38, 37, 36 i 35, po 3,2 s siedzi przy biurku 27. Nagranie `SCT13_dojscie.gif` jest w katalogu roboczym sesji, poza repozytorium.

## Etap 12 — podejście do krzesła i siadanie • 30.12.2026

**Co zmieniło się w grze.** Pracownik porównuje dostępne strony biurka, idzie do krzesła, zwalnia, obraca się i dopiero wtedy siada. Od strony monitora obchodzi przednią albo tylną krawędź blatu. Na planie wyboru biurka linia kończy się przy krześle. Podczas zmiany układu mebli pracownik kontynuuje rozpoczęty krok, jeżeli prowadzi on nadal we właściwym kierunku. Współpracownik podchodzący do tego samego pola zwalnia na czas wstawania lub siadania poprzednika.

### Jak to zobaczyć

1. Ustaw biurko i ekspres, zostaw wolne pole przy boku stanowiska. Zatrudnij pracownika lub daj przerwę osobie już zatrudnionej.
2. Otwórz **V → Pracownicy → Wybierz biurko** i wskaż stanowisko. Po przydziale kliknij **Pokaż w biurze**. Kółkiem myszy możesz przybliżyć ostatnie kroki.
3. Porównaj podejście z przodu, od tyłu i po odbiciu biurka. Do sprawdzenia nawrotu wybierz to samo stanowisko w trakcie wstawania.

### Jak działa kod

- `Skrypty/Workers/chair_path.gd` przechowuje chwilową geometrię ostatniego odcinka. Wyznacza pozycję siedzącą i miejsce obrotu z lokalnego układu biurka, uwzględniając jego odbicie. Krzywa `Curve2D` prowadzi od miejsca obrotu do środka wolnego pola. Przy dojściu od monitora omija narożnik. Te punkty opisują obecny model biurka. Inny kształt mebla może wymagać osobnych punktów.
- W `Skrypty/Workers/office_walks.gd` metoda `_approach()` porównuje koszt przejścia po siatce z uwzględnieniem tłoku oraz długość ostatniego odcinka w jednostkach siatki. Przy zbliżonych kosztach preferuje stronę krzesła. W przykładzie z biurkiem na polu 27 pracownik na polu 26 wchodzi bezpośrednio od swojej strony. Przed poprawką szedł przez pola 34 i 35.
- `Skrypty/Workers/walking_worker.gd` dobiera czas marszu wokół biurka do długości krzywej i prędkości osoby. Obrót trwa 0,12 s, a ruch na krześle 0,38 s. Czas 0,62 s z etapu 10 nie jest już stałym czasem tej sekwencji. Zawrócenie odtwarza tylko odpowiedni fragment. Osobna warstwa górnej części klatki pozwala umieścić ręce nad blatem i zachować kolejność względem mebli na pierwszym planie.
- `Sceny/Workers/desk_picker.gd` rysuje linię z punktów `approach_guide()`. Uwzględnia bieżącą pozycję, częściowo pokonany odcinek i powrót w trakcie wstawania. Liczba pól w panelu nadal odnosi się do przejść po siatce. Przy całkowitym braku trasy obowiązuje opisany w etapie 11 przydział bez marszu. Przydział, statystyki, ręczne przerwy i zapis v1 działają jak wcześniej.
- `Skrypty/Workers/walk_art.gd` dodaje obrót oraz dostosowuje pozę siadania. W `Assety/Workers/worker_art.tres` nowe opcjonalne pole **Turn** przyjmuje przezroczysty pasek 192 × 64 px. Cztery klatki 48 × 64 px przedstawiają przód, skos w prawo przodem, prawy profil i skos w prawo tyłem. Punkt stóp to (24, 56). W **Rise** utrzymaj dłonie nad blatem w górnych 36 wierszach. Pozostałe wymiary pasków z etapu 10 są aktualne.

### Weryfikacja

Godot 4.8 Steam. **362/362 sprawdzeń**, kody wyjścia 0. Użyj pięciu poleceń z etapów 10 i 11. Wyniki to `worker_flow.gd` 30/30, `office_save.gd` 60/60, `equipment_and_assignment.gd` 110/110, `office_walks.gd` 63/63 i `desk_access.gd` 99/99. Nowe próby obejmują cztery strony przy obu odbiciach, zgodność marszu z linią, zmianę układu w trakcie kroku i zawrócenie podczas wstawania. W osobnym procesie Forward+ sprawdzono na zbliżeniach kolejność warstw i nagrano powrót od ekspresu do pisania przy komputerze. Ponowny render z sześcioma tymczasowo podłączonymi paskami PNG zakończył się zajęciem stanowiska. Grafiki zastępcze w grze nadal są generowane w kodzie.

## Etap 11 — dojścia do biurek i podgląd trasy • 29.12.2026

**Zrealizowano następny krok z etapu 10.** Gra ostrzega o zamknięciu ostatniego boku biurka. Przy przydziale sprawdza dodatkowo, czy konkretna osoba może dotrzeć do stanowiska. Zasady zatrudniania, działanie statystyk, ręczne przerwy, ekonomia i format zapisu v1 pozostały bez zmian. Scena startowa to `Sceny/Test.tscn`.

### Co widzi gracz

- **B → budowanie.** Przy ustawianiu lub przenoszeniu mebla złote pole i komunikat wskazują, że po zatwierdzeniu zabraknie dojścia do biurka. Znacznik z wykrzyknikiem pokazuje numer stanowiska. Przed zatwierdzeniem nowe biurko ma sam wykrzyknik. Ostrzeżenie może dotyczyć kilku biurek. LPM nadal zatwierdza ustawienie, a Esc je anuluje. Czerwone pole oznacza niedozwolone położenie. Informacja o komforcie lub zasięgu pozostaje w katalogu.
- **Naprawa układu.** Znaczniki odciętych biurek pozostają widoczne w budowaniu i po ponownym wejściu do niego. Menu PPM podaje brak dojścia. Zielony komunikat przy przesuwaniu przeszkody informuje o przywróceniu przejścia. Po anulowaniu wraca stan sprzed przesunięcia.
- **V → Pracownicy → Wybierz biurko.** Najedź na wiersz, numer na mapie lub biurko. Miętowa linia biegnie od stóp pracownika do wybranego stanowiska. Liczba pól oznacza liczbę przejść między środkami pól, bez ostatniego ruchu przy krześle. „Tuż obok” oznacza, że pracownik jest już na polu dojścia. Po kliknięciu można wybrać **Pokaż w biurze** i zobaczyć marsz.
- **Brak drogi.** Przegroda może rozdzielić biuro na części mimo wolnego pola przy krześle. Lista uwzględnia pozycję pracownika i pokazuje takie biurka na złoto. Tak samo oznacza sytuację, gdy dla pracownika brakuje miejsca na podłodze. Kliknięcie nadal rezerwuje biurko i od razu pokazuje osobę na krześle. Ostrzeżenie nie zmniejsza limitu etatów.

### Jak działa kod

1. `Skrypty/Workers/office_walks.gd` wykorzystuje `_open_sides()` do sprawdzania dostępnych sąsiadów zgodnie z ruchem w czterech kierunkach. Warstwa ostrzeżeń porównuje wyniki `closed_desks()` dla zatwierdzonego układu i kopii uwzględniającej podgląd. Przy przenoszeniu usuwa z kopii poprzednie pola i dodaje proponowane. Podgląd nie przelicza trasy aktora ani nie zmienia `cell.full`.
2. `Skrypty/desk_access_overlay.gd` rysuje ostrzeżenia na warstwie HUD. `Skrypty/toolbar.gd` odświeża je przy zmianie wyboru i układu, odsuwa powiadomienia o zapisie i podaje czynność LPM. `Grid/grid_cell.gd` zawiera dodatkowy stan `Hint.CAUTION`. `Skrypty/test.gd` odświeża widok po anulowaniu i usunięciu, przekazuje ruch myszy nad planem i opisuje odcięte biurko w menu PPM.
3. `desk_routes()` oblicza jeden zestaw dróg do wszystkich wolnych biurek. Podgląd i właściwy marsz współdzielą `_explore()`, `_approach()` i `_path()`. Na czas wyboru zatrzymuje się ruch postaci na podłodze. Zegar statystyk działa nadal. `Sceny/Workers/desk_picker.gd` rysuje linię i przesuwa punkty w kierunku stanowiska. Zamknięcie panelu czyści linie, trasy i powiązania z biurkami.
4. Przy wstawaniu `_choose_exit()` zachowuje preferowaną stronę krzesła, jeśli wszystkie wyjścia są połączone. Gdy wychodzą na oddzielne obszary, pracownik preferuje obszar z ekspresem, następnie z rośliną, a przy remisie większy. Dzięki temu łatwiej uniknąć utknięcia we wnęce.

### Weryfikacja

Godot 4.8 Steam. **309/309 sprawdzeń** w pięciu osobnych procesach, kody wyjścia 0. Cztery polecenia z etapu 10 nadal obowiązują. Dodatkowe polecenie uruchamia test dostępności.

```text
godot --headless --path . --script res://tests/desk_access.gd
```

- `worker_flow.gd` 30/30, `office_save.gd` 60/60, `equipment_and_assignment.gd` 110/110, `office_walks.gd` 62/62 i `desk_access.gd` 47/47.
- Sprawdzono zamknięcie dwóch biurek jednym meblem, narożnik, zmianę i anulowanie podglądu, przejście po poprzednim polu mebla, brak zmian obsady, oddzielone obszary, zgodność marszu z podglądem, awaryjne przypisanie i wyjście ze ślepej wnęki.
- W osobnym renderze Forward+ 1280 × 720 sprawdzono zmianę ostrzeżenia podczas przenoszenia, wybór na liście i na planie, oznaczenie nieosiągalnego biurka oraz dotarcie pracownika do wskazanego stanowiska. Godot MCP odświeżył pliki i wygenerował identyfikatory nowych skryptów. `git diff --check` zakończył się bez błędów.

**Propozycja na kolejny etap.** Dodać opcjonalny podgląd dróg do ekspresu i rośliny podczas budowania. Obecne ostrzeżenie w trybie B sprawdza wolne boki biurka. Pełną trasę od danej osoby gra sprawdza przy wyborze stanowiska.

## Etap 10 — chodzenie, przerwy i powrót do pracy • 29.12.2026

**Po połączeniu z main** w projekcie jest już `ScamManager`. Główna scena to dalej `Sceny/Test.tscn`. Rozdzielczość bazowa wynosi 1280 × 720. Ten etap zmienia ruch i prezentację pracowników. Zasady ekonomii, przydziałów, energii, szczęścia i doświadczenia pozostały takie jak po połączeniu.

### Jak zobaczyć animacje

1. Postaw biurka i zostaw przy krzesłach wolne pola. Dodaj ekspres lub roślinę. Zatrudnij pracowników pod **V**. Nowe osoby pojawiają się przy przedniej krawędzi biura i szukają miejsca na przerwę.
2. W zakładce **Pracownicy** wybierz osobę, kliknij **Wybierz biurko** i wskaż wolne stanowisko. Po powrocie do teczki kliknij **Pokaż w biurze**. Kamera wraca do widoku całego pokoju, a imię i strzałka przez 5 sekund wskazują pracownika. Można też zamknąć teczkę przez V lub Esc.
3. Kliknij **Daj przerwę** w teczce albo w menu PPM zajętego biurka w trybie budowania. Pracownik wstaje, idzie do dostępnego ekspresu i unosi parujący kubek. Inne możliwości to przeciąganie się przy roślinie lub na wolnym polu. **Powrót jest ręczny**. Wybierz biurko w teczce albo przypisz osobę z menu PPM wolnego biurka. Możesz zmienić decyzję w drodze.
4. Pełnoekranowa teczka oraz przesuwanie istniejącego mebla wstrzymują ruch postaci na podłodze. Zegar statystyk działa tak jak wcześniej. Podgląd i anulowanie przesunięcia zachowują starą trasę.

### Jak działa kod

- `Skrypty/test.gd` tworzy lokalny dla sceny węzeł `walks`. `assign_employee()` od razu ustawia `assigned_worker` na biurku i `workplace_id` w danych pracownika. W trakcie powrotu biurko jest zajęte i symulacja liczy pracę. `unassign_employee()` zapamiętuje osobę przed zwolnieniem biurka i rozpoczyna przerwę. Zatrudnienie nadal zużywa jeden etat przez cały czas. `free_workers` to pozostały limit zatrudnienia.
- `Skrypty/Workers/office_walks.gd` wyprowadza pozycje pól z `anchor_position()` i wybiera drogę po czterech sąsiadach. Meble zajmują wszystkie swoje pola. Trasy innych osób podnoszą koszt przejścia, a cele przerwy są rezerwowane oddzielnie. Przy dojściu do wspólnego pola bliższa osoba ma pierwszeństwo. To uproszczone unikanie tłoku. Mijanie się w bardzo ciasnym przejściu nadal może powodować chwilowe nakładanie grafik.
- Po postawieniu, przeniesieniu i usunięciu mebla `_layout_changed()` odświeża trasy i komfort. Odbicie zmienia stronę dojścia do krzesła. Zwolnienie usuwa postać. Gdy ze stanowiska nie ma wyjścia, przerwa działa, a postać czeka poza widokiem do otwarcia przejścia. Przy przydziale całkowicie odciętego biurka pracownik pojawia się na miejscu bez marszu. Meble można stawiać na trasach ludzi.
- `Skrypty/Workers/walking_worker.gd` prowadzi sylwetkę przez wstawanie, marsz, odpoczynek i siadanie. Postać jest dzieckiem `Furnitures`, dzięki czemu kolejność rysowania zależy od położenia stóp. Nie trafia do `placed_furniture`. Przebyty dystans wyznacza klatkę chodu. Przy zwrocie w połowie siadania lub wstawania animacja biegnie wstecz.
- `Sceny/Catalog/Furnitures/basic_desk.gd` przez `set_travelling()` ukrywa siedzącą postać wraz z dymkiem na czas dojścia. Po zajęciu miejsca wznawia pisanie. `Skrypty/Workers/seated_worker.gd` pomija sygnały potrzeb podczas ukrycia. `Sceny/Workers/workers_ui.gd` wysyła `locate_requested` z danymi aktualnej osoby.
- `Skrypty/office_save.gd` pozostaje przy formacie v1. Wczytanie po walidacji czyści poprzednie animacje i podpis. Osoby z przydziałem siedzą od razu, dla pozostałych gra ponownie wyznacza trasę na przerwę. Nie zapisujemy ułamka kroku, ścieżki ani referencji do węzłów.

### Podmiana grafiki

Otwórz `Assety/Workers/worker_art.tres` w Inspektorze, rozwiń **Ruch w biurze** i przypisz wybrane paski PNG. Zapisz zasób i uruchom grę ponownie. Każdy pasek ma jeden rząd równych klatek na przezroczystym tle, bez odstępów. Klatka ma **48 × 64 px**, punkt stóp **(24, 56)** od lewego górnego rogu. Kierunek bazowy to prawo. Gra odbija postać i rysuje cień osobno. Puste pola lub niezgodne rozmiary włączają tymczasową grafikę z `Skrypty/Workers/walk_art.gd`. Każda klatka powstaje raz i jest współdzielona.

| Pole w Inspektorze | Klatki | Pasek PNG | Odtwarzanie |
| --- | ---: | --- | --- |
| Walk Front | 16 | 768 × 64 | Chód w prawo w dół ekranu |
| Walk Back | 16 | 768 × 64 | Chód w prawo w górę ekranu |
| Rise | 10 | 480 × 64 | Od krzesła do stania przez 0,62 s, odwrotnie przy siadaniu |
| Stretch | 32 | 1536 × 64 | Oddech i przeciąganie, 7 klatek/s |
| Coffee | 32 | 1536 × 64 | Kubek i para, 7 klatek/s |

Portrety, pisanie przy biurku i dymki dalej korzystają z pól opisanych w etapie 9.

### Weryfikacja

Godot 4.8 Steam, 262/262 sprawdzeń. Uruchom z katalogu projektu w osobnych procesach.

```text
godot --headless --path . --script res://tests/worker_flow.gd
godot --headless --path . --script res://tests/office_save.gd
godot --headless --path . --script res://tests/equipment_and_assignment.gd
godot --headless --path . --script res://tests/office_walks.gd
```

- Dotychczasowe zestawy przeszły 30/30, 60/60 i 110/110. Dwa testy interfejsu odczytują rozdzielczość z projektu i pozwalają zakończyć marsz przed sprawdzeniem siedzącej postaci.
- `tests/office_walks.gd` sprawdza 62 przypadki, w tym obsługę teczki, zmianę trasy, blokadę biurka, odwrócenie animacji, statystyki, zwolnienie, zapis i odczyt, rozmiary klatek i wspólną przerwę sześciu osób.
- Dodatkowo w osobnych procesach sprawdzono 10 rund przydziałów i przerw 16 osób. Każda runda kończyła się na 16 różnych polach. W renderze Forward+ sprawdzono marsz, obrót, siadanie, parę z kubka, podpis i grupę. Wszystkie 106 wygenerowanych klatek po ponownym wczytaniu pięciu pasków zgadzało się piksel po pikselu. Te dodatkowe próby korzystały z tymczasowych skryptów poza repozytorium i nie używały zapisu gracza.

**Następny mały krok.** W podglądzie budowy można ostrzec gracza, gdy ustawienie mebla zamknie ostatnie przejście przy biurku. Dziś taki układ jest dozwolony.

## Etap 9 — portrety zastępcze, animowane teczki i dymki • 29.12.2026

**Aktualny stan gry.** Pod klawiszem **V** każda osoba ma zdjęcie na liście, w teczce i w oknie przydzielania biurka. Przy otwieraniu akt i zmianie osoby okładka z imieniem odsłania kartę. W biurze dymki nad postaciami pokazują potrzeby i reakcje. Pod zębatką znajduje się legenda. Oryginalny portret Henryka i zasady symulacji pozostały bez zmian. Ten wpis zastępuje opis samodzielnego wykrzyknika oraz generowania wszystkich pozostałych twarzy z prostokątów w etapie 8.

### Jak podmienić grafikę bez edytowania kodu

1. Zaimportuj docelowe PNG do projektu. W panelu FileSystem wybierz **`res://Assety/Workers/worker_art.tres`**. W Inspektorze przeciągnij nowe grafiki do odpowiednich pól. Zapisz zasób i uruchom grę ponownie. Puste pole przywraca wersję tymczasową.
2. **Portraits** zawiera 16 pól od 0 do 15. Pojedynczy portret najlepiej przygotować jako 225 × 241 px. Zdjęcie w danym polu zastępuje odpowiednią twarz u wszystkich osób z tym numerem, również w zapisanych biurach. Kolejność biegnie od lewej do prawej, wierszami od góry. Pole **Sheet** pozwala zastąpić cały tymczasowy arkusz 4 × 4. Zachowaj równe pola i marginesy przy krawędziach. Obecny arkusz `Assety/Workers/Portrety.png` powstał w narzędziu imagegen. Ma 1254 × 1254 px, więc `worker_art.gd` oblicza środek każdego wycinka oddzielnie. `Gosc.png` Henryka pozostaje osobnym plikiem.
3. **Poses** to cztery klatki po 40 × 40 px na przezroczystym tle. Kolejno pozycja podstawowa, ruch bliższej ręki, ruch dalszej ręki i pochylenie głowy. Zachowaj ten sam punkt osadzenia na krześle. W grze postać jest odbijana z biurkiem.
4. **Energy Icon**, **Mood Icon**, **Comfort Icon** i **Heart Icon** przyjmują obrazki 16 × 16 px z przezroczystością. Zastępują sam symbol. Obwódka, ogonek i ruch dymka pozostają w kodzie. Pole **Cover** przyjmuje całą przednią okładkę 712 × 487 px. Własna okładka zastępuje też tymczasową etykietę i pieczątkę. Karta i animacja zgięcia pozostają.
5. Przy dodawaniu plików do repozytorium uwzględnij PNG z plikami `.import`, zasób `.tres`, skrypty i ich pliki `.uid`. Pomiń lokalną pamięć podręczną `.godot`.

### Jak działa kod

- `Skrypty/Workers/worker_manager.gd` w `fill_missing_portraits()` dobiera zdjęcie z jednej z dwóch grup po osiem twarzy, na podstawie listy imion z generatora. Najpierw uwzględnia liczbę dotychczasowych użyć, potem orientacyjny wiek. Po wyczerpaniu grupy zdjęcia mogą się powtarzać. Mechanizm nie pobiera liczb z generatora statystyk. `portrait.gd` sprawdza kolejno indywidualne `worker.portrait`, Henryka, pole zasobu i arkusz. Awaryjnie używa starego awatara.
- `Skrypty/office_save.gd` przechowuje opcjonalny `portrait_slot` w zapisie v1. Wartość −1 oznacza brak pola, 0–15 wskazuje portret. Plik bez tego klucza nadal się wczytuje. Przydział brakujących numerów odbywa się dopiero po walidacji całego zapisu. Nie zapisujemy ścieżek do tekstur. Do trwałych podmian służy zasób w projekcie.
- `Sceny/Workers/folder_cover.gd` tworzy 18 faz otwarcia w 0,42 s. `Sceny/worker_card.gd` uruchamia animację przy pokazaniu karty i kończy po jej ukryciu. Okładka ignoruje zdarzenia myszy, dzięki czemu nie opóźnia działania przycisków. Odświeżanie wartości na paskach nie uruchamia otwierania od nowa.
- `Skrypty/Workers/seated_worker.gd` utrzymuje węzeł `NeedBubble`. Sygnał `worker_stats_changed` odświeża go po zmianach statystyk. `need_bubble.gd` decyduje o priorytecie. Bateria z wykrzyknikiem oznacza energię poniżej 30. Następna jest smutna buźka przy szczęściu poniżej 40. Roślina sygnalizuje komfort poniżej 50. W zakresie 50–69 pojawia się tylko krótka sugestia co sześć kroków pracy z przesunięciem według ID. Serce pojawia się przy wzroście komfortu z poniżej 70 do co najmniej 70. Komunikaty chwilowe trwają 2,4 s. Przerwa czyści dymek, a przesuwanie biurka go ukrywa. Dymki nie zmieniają potrzeb ani nie wysyłają pracownika samodzielnie na przerwę.
- `Skrypty/test.gd` po zmianie obsady lub układu mebli wywołuje `_arrange_bubbles()`. Przy dwóch zajętych polach ze wspólnym bokiem `basic_desk.gd` włącza dymki w skali 75% nad środkiem stanowiska. Ogonek wskazuje stronę krzesła. Po odejściu sąsiada ikona wraca nad głowę w pierwotnej skali.

### Weryfikacja

Godot 4.8 Steam, polecenia z etapu 7. **200/200 sprawdzeń** z kodami wyjścia 0. `worker_flow.gd` 30/30, `office_save.gd` 60/60, `equipment_and_assignment.gd` 110/110. Testy obejmują starszy zapis bez zdjęć, walidację numerów, 16 rozłącznych pól arkusza, podmianę grafik, zmianę teczek, progi i czas dymków, odbicie oraz przerwę. Godot MCP odczytał stan sceny `Sceny/Test.tscn`, drzewo, logi i obraz uruchomionej gry. W osobnym procesie sprawdzono 12 sąsiadujących biurek z krzesłami ustawionymi w przeciwnych kierunkach. Po poprawce wszystkie 12 dymków było widocznych osobno. GIF-y w katalogu roboczym sesji to `SCT9_teczki.gif` i `SCT9_dymki.gif`. W pokazie dymków ustawiono przykładowe wartości statystyk wyłącznie w pamięci procesu testowego.

Znany błąd brakującego autoloadu `ScamManager` (`uid://cgi0gowib6ikm`) nadal występuje. Ten moduł i ekonomia pozostają po stronie kolegi.

## Etap 8 — wygląd biura i teczek pracowniczych • 29.12.2026

**Stan na koniec etapu 8.** Kierunek wizualny pochodzi z czterech referencji użytkownika. Przy uruchomieniu nowej gry widać puste, lawendowe biuro z dwiema jasnymi ścianami. Sześć obsadzonych biurek na podglądzie to układ testowy. Gracz nadal sam rozstawia meble i przypisuje osoby. Ten wpis zastępuje starsze opisy pasków na całą szerokość ekranu, kolorowych postaci przy biurkach i ikony baterii.

### Jak obejrzeć zmiany

1. **B** lub młotek otwiera katalog. Kliknij kartę mebla, potem pole, aby obejrzeć podgląd. Kolejne kliknięcie zatwierdza ustawienie. **R** odbija grafikę. **Esc** anuluje operację i wraca do biura. PPM na postawionym meblu bez aktywnego podglądu otwiera menu. W zwykłym widoku PPM przesuwa kamerę, a kółko zmienia zbliżenie.
2. **V** lub ikona postaci otwiera teczki. W nowej grze pierwszym kandydatem jest Henryk, 91 lat. Postaw biurko, otwórz kartę i kliknij „Podpisz i zatrudnij”. W zakładce „Pracownicy” użyj „Wybierz biurko”. Dostępne są też przydzielanie przez PPM, przerwy i zwalnianie. Niebieski pasek pokazuje pracę pod presją, zielony siłę perswazji, czerwony szczęście. Przy energii poniżej 30 nad siedzącym pracownikiem pojawia się żółty wykrzyknik.
3. Na dole są kolejno budowa, powrót do biura, zespół, zapis, wczytanie i wyśrodkowanie kamery. Pomarańczowa zębatka wyświetla sterowanie. Działają **Ctrl+S** i **Ctrl+L**. Licznik w lewym rogu pokazuje liczbę zatrudnionych względem pojemności biura i wolne etaty. Osoba na przerwie zajmuje etat. Nie dodano zegara, pogody ani fikcyjnego salda.

### Gdzie szukać w kodzie

- `Skrypty/office.gd` pobiera narożniki z transformacji istniejącej siatki i dopasowuje do nich `Assety/Map_layers/floorbase.png` oraz dwa odbicia `wall.png`. Drobne ślady na podłodze są powtarzalne. `office_backdrop.gd` rysuje czarne tło, a `camera_2d.gd` zostawia miejsce na dolny pasek i prawy panel. Sceny czterech mebli mają skalę 2,65. Zajęte pola pozostały takie same. Biurko ma cień we własnym PNG, dla pozostałych sprzętów cień rysuje `contact_shadow.gd`.
- `Skrypty/Workers/portrait.gd` rysuje cztery pozy jasnej sylwetki bez rysów twarzy. `seated_worker.gd` współdzieli klatki między biurkami i przesuwa początek sekwencji według ID. Ruch rąk i pochylenie głowy są niezależne od kroku statystyk. Ostrzeżenie i spowolnienie animacji korzystają z `WorkerData.is_tired()`.
- `Skrypty/ui_style.gd` zawiera kolory i pikselowe ikony. `Skrypty/pixel_font.gd` tworzy raz bitmapowy `FontFile` z polskimi literami. Projektowy Pixelta nie ma pełnego zestawu polskich znaków. Własny krój najlepiej wygląda przy rozmiarach 20 i 30. Nowe znaki dodaje się do `ROWS` albo `MARKS`. `Skrypty/toolbar.gd` łączy przyciski z kontrolerem gry, zapisem i kamerą. Filtr najbliższego sąsiada obejmuje również menu PPM.
- `Sceny/Workers/workers_UI.tscn` i `workers_ui.gd` ustawiają listę osób i widok akt. `Sceny/WorkerCard.tscn` i `Sceny/worker_card.gd` korzystają z oryginalnych `FIles.png`, `Teczka.png` i tekstur z `Assety/Bars`. Zmieniło się rozmieszczenie kontrolek i wygląd przycisku zatrudnienia. Dane trzech pasków nadal pochodzą z `praca_pod_presja`, `sila_perswazji` oraz `hapiness` (pisownia z kodu).
- Po odczytaniu jednej klatki dostarczonego `Gosc.ase` porównano 225 × 241 pikseli RGBA z `Assety/Workers/Gosc.png`. Wszystkie 54 225 pikseli są identyczne. Gra używa istniejącego PNG. Edycja pliku ASE wymaga ponownego eksportu PNG. `WorkerManager._ready()` stosuje dane osobowe `WorkerData.FIRST_PROFILE` tylko przy tworzeniu pierwszej oferty. Umiejętności, specjalizacja i miasto nadal podlegają losowaniu. Własne `worker.portrait` ma pierwszeństwo, potem sprawdzana jest para ID 1 i imię Henryka, następnie generowany jest awatar. Dzięki temu w starym zapisie inna osoba z ID 1 zachowuje swoją tożsamość. Format zapisu v1 pozostał bez zmian.

### Weryfikacja i dalsza praca

- Lokalny Godot 4.8 Steam, bez dostępnego Godot MCP. Te same trzy polecenia co w etapie 7 dały **150/150 sprawdzeń** z kodami wyjścia 0. `worker_flow.gd` 30/30, `office_save.gd` 50/50, `equipment_and_assignment.gd` 70/70. Rozszerzony test weryfikuje obsługę paska, okna potwierdzeń, portret przed i po zatrudnieniu i wczytaniu, polskie litery w atlasie, pełne nazwy mebli i wartości na paskach. Testy korzystają z odrębnych zapisów.
- Osobny test układu objął 640 × 480, 1152 × 648, 1280 × 720, 1440 × 900, 1920 × 1080 i 2560 × 1080. Sprawdzono granice teczki, panelu, paska i 19 znaczników biurek oraz kliknięcie ostatniej pozycji po przewinięciu. Obejrzano rendery Forward+ w 1152 × 648. W katalogu roboczym sesji są podglądy `SCT8_*.png` i `SCT8_animacja.gif`.
- Silnik nadal zgłasza brak autoloadu `ScamManager` (`uid://cgi0gowib6ikm`). `project.godot` i ekonomia pozostały po stronie drugiego członka zespołu. Pozostałe portrety są generowane. Po otrzymaniu kolejnych rysunków warto wprowadzić katalog portretów ze stałym identyfikatorem w zapisie i migracją starszych zapisów.

## Etap 7 — wyposażenie, przydział z karty i animacje • 29.12.2026

**Stan na koniec etapu 7.** Do gry trafiły dwa pliki PNG użytkownika, wolne biurka można wybierać z karty, a siedzące postacie piszą na klawiaturze i sygnalizują zmęczenie. Zasady zatrudniania, zapisu i ręcznego przypisywania przez PPM z etapu 6 nadal obowiązują. Ten wpis zastępuje wcześniejszą informację o statycznych postaciach i powrocie z przerwy wyłącznie przez PPM.

### Obsługa

1. **B → Sprzęt** pokazuje drukarkę i ekspres. W „Wszystko” mieszczą się cztery pozycje. Kliknij kartę albo przycisk wyboru, następnie pole i ponownie pole, aby zatwierdzić. Działają **R**, przenoszenie, anulowanie, usuwanie i zwykła kontrola zajętości. Zmiana filtra ukrywająca wybrany mebel czyści jego wybór i podgląd.
2. **V → Pracownicy → Wybierz biurko** otwiera plan z numerami wolnych stanowisk oraz listą z wartością komfortu. Kliknięcie wolnego biurka, jego numeru lub wiersza przydziela osobę i przywraca jej kartę. **Esc**, PPM na planszy lub „Wróć do karty” przerywa wybór. Przy pracującej osobie ten sam przycisk służy do rozpoczęcia przerwy. Zmiana stanowiska odbywa się przez przerwę i ponowny wybór.
3. **Wolne etaty** to liczba osób, które można dodatkowo zatrudnić. **Wolne biurka** to fizycznie nieobsadzone stanowiska. Przykład z czterema zatrudnionymi osobami, trzema przy komputerach i pięcioma biurkami daje jeden wolny etat i dwa wolne biurka.
4. Przy energii poniżej 30 nad siedzącą postacią widać pustą baterię. Na liście pojawia się „Mało energii”, na karcie komunikat o niskiej energii. Wartość 30 jest już poza strefą ostrzeżenia. Podczas odpoczynku pracownik odzyskuje energię. Powrót do biurka pozostaje ręczny.

### Zależności i parametry

- `Assety/Furnitures/printer.png` (30 × 31) i `coffee_maker.png` (44 × 46) skopiowano bez zmian. Obie sceny i zasoby `.tres` są w `Sceny/Catalog/Furnitures`. `Skrypty/Catalog/catalog_manager.gd` rejestruje sprzęt w kategorii `Electronics`. Zachowano typy 1 dla biurka i 2 dla rośliny. Nowe identyfikatory to **3 dla drukarki** oraz **4 dla ekspresu**. Zapis wersji 1 korzysta z tych identyfikatorów. Żadne urządzenie nie tworzy etatu.
- Oba urządzenia zajmują 1 × 1 pole. Drukarka jest wyposażeniem bez bonusu. Ekspres roboczo daje +10 komfortu w promieniu 350 jednostek, z tym samym podglądem zasięgu co roślina. Bonusy się sumują do 100. Ekspres nie regeneruje energii bezpośrednio. Ceny pochodzą z dotychczasowej wartości domyślnej FurnitureData. Rozliczenia i `ScamManager` nadal prowadzi kolega.
- Wspólny `Skrypty/Catalog/furniture.gd` przechowuje prostokąt, zajęte pola, dane mebla, wysokość osadzenia grafiki i promień cienia. Biurko i roślina dziedziczą po nim, urządzenia korzystają z niego bezpośrednio. Dodając kolejny typ, dobierz parametry `floor_offset` i `shadow_radius` w scenie. `contact_shadow.gd` korzysta z promienia, a `test.gd` wyznacza punkt sortowania. `Sceny/Catalog/furniture_card.*` wykorzystuje poziomy układ, `catalog_ui.*` dopasowuje panel po obliczeniu rozmiarów kategorii.
- `Sceny/worker_card.gd` wysyła `assignment_requested` przez `Sceny/Workers/workers_ui.gd` do `Skrypty/test.gd`. Metoda `_begin_assignment()` otwiera węzeł `HUD/DeskPicker` z własnym skryptem `Sceny/Workers/desk_picker.gd`. W tym trybie katalog i akcje budowania są wyłączone. `_furniture_at()` rozpoznaje trafienia w tej samej kolejności co PPM. `assign_employee(worker, desk)` sprawdza aktualny skład zespołu, obecność mebla oraz oba końce przydziału. Powrót do innego widoku, zmiana zatrudnienia lub prawidłowe wczytanie gry czyści wskaźniki i referencje widoku.
- `Skrypty/Workers/portrait.gd` rysuje cztery pozy pracownika. `seated_worker.gd` układa gotowe tekstury w sekwencje ruchu rąk i mrugania. Sygnał statystyk odświeża ostrzeżenie przez `WorkerData.is_tired()`. Zmęczenie spowalnia wyłącznie odtwarzanie animacji. Podczas przesuwania biurka obraz pozostaje nieruchomy, a po odpięciu osoby animacja zostaje zatrzymana. Doświadczenie i potrzeby nadal zmienia wyłącznie `WorkerStatsTimer`. Nie dodano chodzenia ani samodzielnych przerw.

### Weryfikacja

Uruchom w katalogu projektu po zaimportowaniu zasobów. Dla Godota ze Steam pełna ścieżka znajduje się w etapie 5.

```powershell
godot --headless --script res://tests/worker_flow.gd
godot --headless --script res://tests/office_save.gd
godot --headless --script res://tests/equipment_and_assignment.gd
```

- **126/126 sprawdzeń w Godocie 4.8, każde uruchomienie z kodem 0.** Kolejno 30, 50 i 46 sprawdzeń. Ostatni test korzysta z osobnego pliku tymczasowego. Zawiera kliknięcia katalogu i kart, zmianę filtra, kolizje, przypisywanie trzema sposobami, PPM, Esc, energię, odtwarzanie animacji oraz ponowne wczytanie podczas wyboru biurka.
- Osobno sprawdzono 19 znaczników w sześciu rozmiarach okna od 640 × 480 do 2560 × 1080. Po przewinięciu działa wybór ostatniego biurka. Obejrzano rendery Forward+ i klatki pracy w grze. Sumy SHA-256 grafik są zgodne z oryginałami.
- Godot MCP był niedostępny w etapie 7. Import, testy i renderowanie wykonano lokalnym Godotem 4.8 Steam. Nadal pojawia się znany komunikat o brakującym autoloadzie `ScamManager` z UID `uid://cgi0gowib6ikm`. Plik `project.godot` pozostał bez zmian.
- Przed kolejną rozbudową warto sprawdzić w rozgrywce balans zasięgu ekspresu oraz czy stanowiska są czytelne w gęsto umeblowanym pokoju. Ewentualny bonus drukarki i zasady używania ekspresu wymagają uzgodnienia z zespołem.

## Etap 6 — biuro, podgląd budowy, karty, doświadczenie i zapis • 28.12.2026

**Stan na koniec etapu.** Główną sceną jest `Sceny/Test.tscn`, ze skryptem `Skrypty/test.gd`. Projekt działa w Godot 4.8. Obowiązuje opis poniżej. Wcześniejsze wpisy pokazują historię decyzji. Zapis, awanse, widok biura i postacie przy stanowiskach są już w grze. Ekonomia oraz brakujący autoload `ScamManager` pozostają po stronie drugiego członka zespołu. Oryginalne pliki graficzne pozostają bez zmian.

### Jak zagrać

1. **B** otwiera budowanie. Wybierz biurko z katalogu, kliknij pole LPM, potem zatwierdź kolejnym kliknięciem LPM. Zielone pole jest dostępne, czerwone oznacza brak miejsca. **R** odbija grafikę wraz z postacią. **Esc** zamyka widok i anuluje ruch. Odbicie zachowuje wymiary mebla na siatce.
2. **V** otwiera dział kadr. Po lewej wybierasz osobę, po prawej oglądasz jej teczkę. Zatrudnienie rezerwuje jedno miejsce i uzupełnia ofertę nowym kandydatem. Licznik `WorkerManager.free_workers` nadal oznacza liczbę wolnych miejsc na kolejne przyjęcia, również gdy zatrudniony czeka na przydział albo odpoczywa.
3. **B → PPM na biurku → wybór osoby** przypisuje ją do stanowiska. PPM na siedzącej postaci otwiera to samo menu. Przerwa na karcie lub odpięcie przez PPM ukrywa postać i zachowuje zatrudnienie. Powrót do pracy wymaga ponownego przypisania. Zwolnienie oddaje miejsce.
4. Przy ustawianiu rośliny kolor pól pokazuje zasięg, a katalog podaje liczbę znajdujących się w nim biurek. Przy ustawianiu biurka widzisz prognozowany komfort. W widoku biura przytrzymaj PPM, aby przesunąć kamerę. Kółko zmienia zoom. Przycisk „Wyśrodkuj” przywraca kadr.
5. **Ctrl+S** lub „Zapisz” tworzy ręczny zapis. Nadpisanie wymaga potwierdzenia. **Ctrl+L** lub „Wczytaj” pyta o zastąpienie bieżącego biura. Po uruchomieniu gry wybierz wczytywanie ręcznie. Nie ma automatycznego zapisu.

### Mapa zależności i zasady

- `Sceny/Test.tscn` zawiera `Office`, `Grid_Node_2D/Grid`, `Furnitures`, kamerę, `WorkerStatsTimer` oraz `HUD` z `Toolbar`, `Workers`, `Catalog_UI` i **`FurnitureMenu`**. Popup przeniesiono z korzenia do HUD. Ma stałą skalę niezależną od zoomu świata. Przy pytaniu edytora o ponowne wczytanie sceny uwzględnij nową ścieżkę. Dawne warstwy podłogi i ścian są ukryte.
- `Skrypty/office.gd` rysuje podłogę, ściany, okna i dodatki według transformacji siatki 8 × 8. `office_backdrop.gd` tworzy tło, `contact_shadow.gd` cienie pod obiektami, `camera_2d.gd` rezerwuje obszar na prawy katalog, `toolbar.gd` i `ui_style.gd` obsługują sterowanie i wspólne style. Meble sortują się wg Y punktu oparcia na podłodze.
- `Sceny/Catalog/catalog_ui.gd` i `furniture_card.gd` obsługują filtrowanie, zaznaczenie i opis działania mebli. `Grid/grid_cell.gd` ma oddzielne wskazania CLEAR, VALID, BLOCKED, RANGE i AFFECTED. Pole `full` nadal odpowiada za zajętość. Przykładanie rośliny do biurka nie nalicza bonusu.
- W `test.gd` metoda `_preview_comfort()` bierze pozycję podglądu. Symulacja korzysta z `_committed_position()` do czasu potwierdzenia. Oba obliczenia wykorzystują tę samą odległość i `comfort_radius` z FurnitureData. Po zatwierdzeniu `_refresh_comfort()` przelicza wartości od razu. Bazowy komfort biurka wynosi 50. Roślina dodaje 10 w promieniu 350 jednostek, z limitem 100.
- PPM wykorzystuje pozycję zdarzenia. Najpierw sprawdza widoczne piksele posortowanych mebli i pracowników, a następnie zajmowane pole. `_release_menu()` usuwa tymczasowy wybór i słownik osób po obsłużeniu akcji. `Sceny/Catalog/Furnitures/basic_desk.gd` zarządza powiązaniem `assigned_worker ↔ workplace_id` oraz potomkiem `SeatedWorker`. Odbicie wykonuj przez `test.gd → set_facing()`, żeby obie grafiki miały ten sam kierunek.
- `Sceny/Workers/workers_UI.tscn` i `workers_ui.gd` obsługują przeciąganie okna, przewijany spis osób i wybór aktywnej karty. `Sceny/WorkerCard.tscn` i `Sceny/worker_card.gd` używają fragmentów źródłowej teczki. Portret, specjalizacja i XP są po lewej. Statystyki, stan pracy i akcje znajdują się po prawej. `employees_changed` przebudowuje listy, `worker_stats_changed` odświeża wartości na istniejących kartach.
- `Skrypty/Workers/portrait.gd` dobiera kolory i cechy z ID i imienia. Portret i profil przy biurku korzystają z tej samej palety. Własne `WorkerData.portrait` ma pierwszeństwo na karcie. Siedząca postać jest statyczna. Nie dodano napisów nad głowami, chodzenia ani animacji.
- `WorkerStatsTimer` co 5 s wywołuje `update_worker_stats()`. Przypisana osoba dostaje jeden punkt doświadczenia na krok. `WorkerData.work_steps` przechowuje sumę, `level()` wylicza poziom od 1. Co 12 punktów następuje awans. Robocze zasady specjalizacji zależą od początkowej przewagi umiejętności wynoszącej przynajmniej 10. Opanowanie daje +2 do pracy pod presją, komunikatywność +2 do siły perswazji, wszechstronność +1 do obu. Limit wynosi 100. Przerwa zachowuje XP i wstrzymuje jego przyrost. Progi i tempo są do oceny w grze.

### Plik zapisu i odporność na błędy

`Skrypty/office_save.gd` obsługuje jeden plik `user://sct_office_v1.json`. Schemat wersji 1 zawiera wymiary siatki, typy mebli z katalogu, indeksy pól, odbicie, numery biurek, osoby, oferty, statystyki, specjalizacje, XP, przydziały i kolejne ID. Zapis podczas przenoszenia używa poprzedniej zatwierdzonej pozycji i odbicia. Nowy mebel w podglądzie jest pomijany.

Dane trafiają najpierw do `.tmp`. Po odczycie i walidacji poprzedni plik trafia do `.bak`, a nowy otrzymuje nazwę docelową. Kopia jest czytana automatycznie, gdy brakuje pliku głównego. Uszkodzony plik główny powoduje komunikat i pozostawia bieżące biuro bez zmian. `_prepare()` sprawdza wersję, rozmiar, typy, zajętość, pojemność i identyfikatory przed wymianą stanu. Meble są tworzone wyłącznie z lokalnego katalogu. Po wczytaniu gra łączy nowe obiekty przez ID, przelicza komfort i wolne miejsca, czyści wybór w katalogu i ponownie uruchamia timer.

Zapis nie obejmuje położenia kamery, ułamka cyklu timera, dodatkowych zewnętrznych tekstur portretów ani danych przyszłego modułu ekonomii. Wygenerowane portrety są odtwarzane z danych pracownika. Po dodaniu finalnych portretów należy wprowadzić stabilne identyfikatory grafik.

### Weryfikacja

Po imporcie projektu w Godocie 4.8 uruchom z katalogu zawierającego `project.godot` oba polecenia. Wersję Steam można wywołać pełną ścieżką z opisu etapu 5.

```powershell
godot --headless --script res://tests/worker_flow.gd
godot --headless --script res://tests/office_save.gd
```

- **worker_flow — 30/30, kod 0.** Zatrudnianie, limity, przypisania, przerwa, statystyki, odświeżanie kart, trzy specjalizacje i maksymalne wartości po awansie.
- **office_save — 50/50, kod 0.** Tymczasowy plik testowy, puste biuro, zasięg, PPM na postaci, skala menu, odbicia, przenoszenie, wielokrotny zapis, odczyt na nowej scenie przed otwarciem siatki, 12 uszkodzonych wariantów i odtworzenie z kopii. Test nie używa pliku gracza.
- Oddzielne próby zdarzeń wejścia w silniku objęły przyciski i skróty zapisu, potwierdzanie i anulowanie, rzeczywisty krok timera, PPM, wybór akcji klawiszem Enter, przerwę i zmianę widoku. W sześciu rozmiarach okna od 640 × 480 do 2560 × 1080 sprawdzono położenie panelu i środków 64 pól. Obejrzano rendery interfejsu w Godocie, w tym widok z 15 osobami na liście oraz końcowe podglądy w Forward+ w 1152 × 648.
- **Pozostaje otwarty błąd startowy** nieznanego UID `uid://cgi0gowib6ikm` w autoloadzie `ScamManager`. Zestawy testowe przechodzą mimo tego komunikatu. Nie modyfikowano `project.godot`. Do sprawdzenia przez gracza pozostaje wygoda sterowania oraz czytelność na docelowym monitorze. Kolejny mały etap może połączyć kartę osoby na przerwie z wyborem wolnego biurka na planszy.

## Etap 5 — rekrutacja, numery biurek i przerwy • 27.12.2026

**Aktualny stan.** Zakończono pierwszą wersję rekrutacji i zarządzania przerwami. Ten wpis zastępuje wcześniejsze uwagi o stałych kandydatach, nieużywanym workplace_id i ręcznej liście przypisań. Etap 4 z timerem pozostaje aktywny.

### Rekrutacja

- `Skrypty/Workers/worker_manager.gd` losuje trzy osoby zamiast stałej trójki. Po udanym przyjęciu pracownika nowa osoba zajmuje ten sam indeks na liście, dziedzicząc stanowisko i stawkę oferty. Dwie pozostałe oferty zachowują swoje zasoby WorkerData. Brak miejsca nie zmienia puli. Zwalniana osoba nie wraca na listę. Pozostały dwie oferty Caller (120, 100) i jedna Kierownik (80). Zachowano publiczne add_candidate() do ręcznego dodawania.
- Własny RandomNumberGenerator, 16 imion × 16 nazwisk, osiem miast. Aktywni kandydaci i pracownicy są uwzględniani przy sprawdzaniu powtórek imion z nazwiskiem. Powrót tego samego nazwiska po zwolnieniu jest możliwy. Tożsamość rozróżnia employee_id. Wiek 20–56, praca pod presją i siła perswazji 40–85, początkowe szczęście 40–65. Krótki opis zależy od różnicy umiejętności. Zakresy robocze, bez zmian zasad ekonomii. Umiejętności nie rosną jeszcze z doświadczeniem.
- `Sceny/WorkerCard.tscn` i `Sceny/worker_card.gd` wyświetlają wartości liczbowe, stan pracy, numer stanowiska i ostrzeżenie poniżej 30 energii. Jeżeli zasób nie ma portretu, używana jest dotychczasowa grafika Gosc.png. W `Sceny/Workers/workers_UI.tscn` i `workers_ui.gd` nagłówek podaje liczbę osób, stanowisk i wolnych miejsc. Pusta zakładka zespołu pokazuje wskazówkę.

### Przydział i przerwa

- `Skrypty/test.gd` numeruje zatwierdzone biurka od 1 w bieżącej scenie. Move i Esc nie zmieniają numeru. Numer pojawia się w menu PPM i na karcie. Numer biurka identyfikuje konkretny egzemplarz, furniture_id identyfikuje rodzaj mebla. Zapis między uruchomieniami nie został dodany.
- `Sceny/Catalog/Furnitures/basic_desk.gd` aktualizuje assigned_worker oraz `WorkerData.workplace_id` przy przypisaniu i odpięciu. −1 oznacza brak biurka. `Skrypty/Workers/worker_data.gd` ma has_workplace(), a nieużywane pole free_workers pojedynczej osoby usunięto. Test.assigned_workers jest obliczane z zatrudnionych. Pojemność i wolne miejsca nadal obsługuje WorkerManager.
- Przycisk „Daj przerwę” emituje break_requested z konkretną osobą przez Workers do Test. Używa tego samego odpięcia co PPM. Miejsce pozostaje zarezerwowane. Energia rośnie o 3 co 5 sekund do 100. Komfort wynosi 0, więc szczęście spada o 1, a przy energii po kroku poniżej 30 o dodatkowe 1. Powrót jest ręczny przez B → PPM na biurku → wybór osoby. Przerwa nie zwalnia pracownika.

### Testy i kontynuacja

W katalogu gry uruchomić Godota 4.8 na zaimportowanym projekcie. Test działa w osobnym procesie, nie wymaga uruchomionej gry w edytorze.

```powershell
godot --headless --script res://tests/worker_flow.gd
```

Dla lokalnej wersji Steam, jeśli godot nie jest dostępny w PATH, użyć:

```powershell
& 'C:/Program Files (x86)/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe' --headless --script res://tests/worker_flow.gd
```

- `tests/worker_flow.gd` — 21/21 OK, kod 0. Test wykonuje zdarzenia na siatce i sprawdza rekrutację, limity, przypisania, wpływ roślin, karty, przerwę i zwolnienie. Krok czasu wywołuje przez timeout, aby wynik nie zależał od szybkości komputera.
- Oddzielne testy tymczasowe przeszły dla 320 zatrudnień i 320 zwolnień w pięciu seriach, a także dla ośmiu scenariuszy (stanowiska, siatka, UI, rozmiary okna, statusy, prawdziwy timer, Move ze statystykami i przycisk przerwy przy dwóch osobach). Testy headless potwierdzają dane i geometrię. Nie oceniano renderowanego wyglądu.
- Znany błąd startowy brakującego ScamManager pozostaje w zakresie kolegi. Nie modyfikowano project.godot ani assetów. Brak commita i push.
- Następne propozycje do uzgodnienia: rozwój umiejętności przez doświadczenie lub zapis i odczyt stanu. Przy zapisie zachować konkretne profile ofert, numery biurek, liczniki kolejnych ID oraz przypisania przez ID, bez zapisywania referencji do węzłów.

## Etap 4 — dynamiczne statystyki pracowników • zakończony 27.12.2026

- `Sceny/Test.tscn` zawiera jeden WorkerStatsTimer (5 s, cykliczny autostart). `Skrypty/test.gd` łączy timeout z update_worker_stats() i szuka biurka po assigned_worker. Skrypt liczy zatwierdzone położenia. Nowy podgląd nie daje bonusu, a Move do chwili zatwierdzenia korzysta z previous_position. Po ustawieniu, przeniesieniu, usunięciu, przypisaniu i odpięciu komfort aktualizuje się od razu bez dodatkowego kroku czasu.
- `Skrypty/Catalog/catalog_data.gd` definiuje comfort_bonus i comfort_radius. `Sceny/Catalog/Furnitures/plant_1.tres` daje +10 w promieniu 350 jednostek świata. Liczy się odległość między punktami global_position, włącznie z granicą promienia, bez ścian i podziału na pokoje. Komfort wynosi 0 bez przydziału lub 50 + bonus własnego stanowiska + bonusy pozostałych mebli w ich zasięgu. Bonusy roślin sumują się.
- `Skrypty/Workers/worker_data.gd` przechowuje komfort (domyślnie 0), energy i hapiness. W advance_stats() energia zmienia się o −2 przy biurku lub +3 po odpięciu. Szczęście rośnie o 1 przy komforcie ≥ 70, spada o 1 przy komforcie < 50. Energia po zmianie < 30 oznacza dodatkowe −1. Obowiązuje zakres 0–100. Bez stanowiska pracownik odpoczywa i traci szczęście. Energia 0 nie odpina automatycznie. Są to parametry prototypu.
- `Skrypty/Workers/worker_manager.gd` udostępnia worker_stats_changed. Jeden sygnał po całej niepustej grupie na krok czasu, dodatkowo po zmianie komfortu przez edycję biura. `Sceny/WorkerCard.tscn` i `Sceny/worker_card.gd` pokazują pracownikom liczbowo szczęście, energię i komfort. Karty pozostają tymi samymi instancjami, wartości float są zaokrąglane tylko przy wyświetlaniu. Kandydaci nie podlegają symulacji.
- Testy Godot 4.8 headless z naturalnym timeoutem, dwoma pracownikami i dwiema roślinami potwierdziły jeden sygnał po wielokrotnym otwieraniu widoków, brak przebudowy kart i brak aktualizacji po zwolnieniu. Przy biurku z komfortem 70 energia 100 → 98, szczęście 50 → 51. Bez przydziału energia 65,5 → 68,5, szczęście 50 → 49. Osobno sprawdzono Move biurka i rośliny, Esc, usuwanie, promień, progi i ograniczenia, testy stanowisk, siatki, UI i rozmiarów okna. Wymaga ręcznej oceny wygląd w renderowanej grze.
- Następna decyzja to zakres etapu 5 (losowanie i uzupełnianie kandydatów). Na razie pozostała stała trójka. Nie zmieniano ekonomii, assetów ani ScamManager. Testy wykonano tymczasowymi skryptami poza repozytorium.

## Etap 3 — okna i akcje pracowników • zakończony 27.12.2026

- `Sceny/Test.tscn` ma teraz warstwę CanvasLayer o nazwie HUD. Ścieżki paneli to `Test/HUD/Workers` i `Test/HUD/Catalog_UI`. FurnitureMenu jest ukryte przy starcie. `Skrypty/test.gd` przełącza B/V między widokami. Wyjście z budowania przez V przywraca przenoszony mebel lub usuwa nowy podgląd. Esc zamyka widoki.
- `Sceny/Workers/workers_UI.tscn` i `workers_ui.gd` centrują okno przy starcie i zmianie rozmiaru. Przeciąganie nagłówka ograniczone jest do obszaru gry. Okno pamięta położenie po zamknięciu do zmiany rozmiaru. Przy odświeżaniu usuwane są stare karty z list przed kolejnym dodaniem.
- `Sceny/Catalog/catalog_ui.gd` ustawia katalog przy prawym dolnym rogu i przepuszcza kliknięcia poza panelem. `Skrypty/camera_2d.gd` blokuje przesuwanie kamery w panelu pracowników i nad katalogiem.
- `Sceny/WorkerCard.tscn` i `Sceny/worker_card.gd` rozdzielają HireButton i FireButton. Brak miejsca wyłącza zatrudnianie i pokazuje komunikat. Zatrudniony ma przycisk „Zwolnij pracownika”. Zwolnienie nadal następuje jednym kliknięciem i nie przywraca osoby do kandydatów.
- Testy Godot 4.8 headless przeszły dla startu bez popupu i błędu _center_window, pierwszego B, V, Esc, anulowania Move przez V, przeciągania i granic, przewijania, zoomu, zakładek i pełnej ścieżki zatrudnienie → PPM → zwolnienie. Sprawdzono geometrię okien dla 1152 × 648, 1280 × 720, 800 × 600, 1920 × 1080, 720 × 1000 i 1600 × 600. Powtórzono testy siatki i stanowisk. Ocena wyglądu w renderowanym oknie pozostaje ręczna.
- Decyzja właściciela projektu — ScamManager pozostawić koledze. Nie modyfikować jego konfiguracji w ramach prac nad UI. Następny etap to dynamiczne statystyki, komfort wyposażenia i odświeżanie wartości na kartach bez przebudowy list.

## Etap 2 — budowanie i siatka • zakończony 27.12.2026

- Sceny Sceny/Catalog/Furnitures/basic_desk.tscn i plant_1.tscn mają rect 80 × 80, czyli jedno pole. Skrypty/test.gd obsługuje LPM w gui_input siatki. Pierwszy klik uruchamia podgląd, kolejny sprawdza aktualny cel i zatwierdza. Zielony oznacza poprawną pozycję, czerwony blokadę. Wyjazd lub odstęp ukrywa podgląd i czyści cel. Wybór w katalogu anuluje poprzedni podgląd lub przywraca przenoszony mebel. Klawisze reagują na pojedyncze zdarzenia. R nadal odbija tylko grafikę.
- Grid/grid.gd dodaje stworzoną komórkę bez duplikowania. Po starcie sceny Test w osobnym procesie Godot 4.8 headless liczba osieroconych węzłów spadła z 296 do 0 przy 64 polach.
- Przeszły testy kolorów w danych stylu, kolizji, pustego rect, przerw, kliknięcia poza siatką, katalogu, Move, R, Esc poza siatką, Remove, B i X w jednej klatce oraz regresji stanowisk z dwiema osobami. Tymczasowy obszar 80 × 160 odrzucono na polu 56 i zaakceptowano na 8. Wygląd na ekranie wymaga ręcznej oceny.
- Dalej etap 3, czyli zamknięcie pustego menu na starcie, naprawa _center_window i dostępności panelu pracowników. Nadal występuje brak ScamManager w tej gałęzi. Statystyki dynamiczne pozostają do etapu 4.

## Etap 1 — stanowiska i pracownicy • zakończony 27.12.2026

Ten wpis zastępuje ustalenia audytu dotyczące limitu miejsc, usuwania biurek i automatycznego odpinania. Następny etap to zajętość siatki i weryfikacja celu przy kliknięciu.

- `Skrypty/test.gd` przelicza `workplace_capacity` z listy postawionych mebli przy starcie, po budowie i po usunięciu. Move oraz Esc nie zmieniają pojemności. Menu wyszarza Remove dla zajętego lub potrzebnego biurka. Funkcja usuwania powtarza kontrolę. Obsługa przypisań pomija dekoracje.
- `Skrypty/Workers/worker_manager.gd` wylicza `free_workers` na bieżąco jako maksimum z zera i różnicy między pojemnością a liczbą zatrudnionych. Nie dodawać ani nie odejmować miejsc ręcznie. Sygnał `employees_changed` widzi aktualną liczbę wolnych miejsc. Przypisanie nadal przechowują `basic_desk.gd.assigned_worker` i lista `Test.assigned_workers`. Pole `WorkerData.workplace_id` nie jest używane.
- Testy w osobnych procesach Godot 4.8 headless przeszły dla braku miejsc, odmowy drugiego zatrudnienia przy jednym biurku, dwóch stanowisk i dwóch osób, ponownej rekrutacji, kontroli wartości w sygnale, blokady Remove i usunięcia zbędnego biurka. Potwierdzono przypisanie, odpięcie, blokadę przypisania zwolnionej osoby, obsługę rośliny w obu kolejnościach budowania, Move i Esc. Testy używały zdarzeń wejścia i sygnałów. Osobno sprawdzono zatrudnienie, PPM i zwolnienie przez symulowane wejście.
- Nadal występują zerowe obszary mebli, brak ScamManager, błąd _center_window i wycieki komórek siatki. Statystyki dynamiczne pozostają do wykonania. Nie modyfikowano scen, ekonomii ani grafiki.

## 27.12.2026 • Audyt przed zmianami

**Następny krok po uzgodnieniu planu** — ustabilizować limit miejsc, usuwanie biurek i automatyczne odpinanie. Osobno naprawić zajętość pól. Dopiero wtedy dodać dynamiczne statystyki. Ten etap zakończył się audytem. Nie zmieniano kodu, scen, konfiguracji ani zasobów.

### Zakres i źródła

- Godot 4.8 stable Steam, wersja 6b1d9928d, Godot AI MCP 4.6.6. Repozytorium `bron_sie_w_necie`, gałąź `EnvoMCP`, HEAD `88ab216` (v0.45 Before). Audyt dotyczy lokalnej wersji z istniejącymi zmianami w `Sceny/Test.tscn`, `project.godot` i nieśledzonym `addons/`. Nie nadpisywać tych zmian.
- Przeczytano `SCAM_CENTER_TYCOON_CONTEXT.md` z Downloads. W repozytorium gry nie znaleziono `AGENTS.md`. Plik o tej nazwie w pobranym Godot AI dotyczy wtyczki. Jeśli pojawi się plik zespołu, przeczytać go przed edycją.
- Pracujemy po polsku, małymi krokami z wyjaśnieniem działania kodu. Zakres obejmuje budowanie, pracowników i ich statystyki. Ekonomia i finalna grafika są po stronie innych osób. Bez dodawania etykiet imion nad biurkami, ruchu NPC i animacji na tym etapie.

### Jak sprawdzono

MCP posłużył do identyfikacji projektu, odczytu drzewa gry, autoloadów i błędów oraz do testu B → V → Esc. Na końcu gra nadal działała, oba panele zamknięte. Scenariusze zmieniające stan rozegrano w oddzielnych procesach Godota w trybie headless. Tymczasowe skrypty testowe działały poza repozytorium. Użyto zdarzeń myszy i klawiatury oraz w części przypadków bezpośrednio sygnałów `pressed` i `id_pressed`. Pełna ścieżka zatrudnienia, przypisania przez PPM i klawiaturę oraz zwolnienia została też sprawdzona przez zdarzenia wejścia. Testy układu dotyczą obszaru gry 1152 × 648. Wyglądu na wszystkich rozdzielczościach nie oceniano.

Godot wczytał 19 skryptów, 13 scen i 2 zasoby .tres gry poza wtyczką bez błędów parsowania. Podczas działania występują błędy wymienione niżej. Sprawdzono lokalny stan bez pobierania zmian i bez ponownego importu całego repozytorium.

### Mapa aktywnego kodu

Ścieżki liczone od `res://`.

| Część | Pliki i odpowiedzialność |
|---|---|
| Scena główna | `Sceny/Test.tscn` i `Skrypty/test.gd` sterują trybami, podglądem, listami mebli, menu i przypisaniami. `Ground_layer` i `Wall_layer` mają Y-sort. Meble trafiają do `Test` przez `add_child`. Węzeł `Furnitures` pozostaje pusty. |
| Siatka | `Grid/Grid.tscn`, `Grid/grid.gd`, `Grid/grid_cell.gd`. Węzeł `Test/Grid_Node_2D/Grid` ma 8 × 8 pól 80 × 80 z odstępem 3. To osobny układ względem TileMapLayer. |
| Kamera | `Sceny/camera.tscn` → `Camera/Camera2D` → `Skrypty/camera_2d.gd`. Plik `camera_2d.gd` w katalogu głównym nie steruje tą kamerą. |
| Katalog | `Skrypty/Catalog/catalog_data.gd` definiuje FurnitureData. Autoload `CatalogManager` to `Skrypty/Catalog/catalog_manager.gd`. Widok i karty w `Sceny/Catalog/catalog_ui.gd` i `Sceny/Catalog/furniture_card.gd`. |
| Meble | `Sceny/Catalog/Furnitures/basic_desk` oraz `plant_1`, każdy ma .tres, .tscn i .gd. `object.gd` z katalogu głównego obsługuje starszy `Sceny/Catalog/object.tscn`. Zmiana samego `object.gd` ominęłaby oba aktywne meble. |
| Zespół | `Skrypty/Workers/worker_data.gd` definiuje WorkerData, autoload `WorkerManager` to `Skrypty/Workers/worker_manager.gd`. `Sceny/Workers/workers_UI.tscn` i `workers_ui.gd` trzymają listy. `Sceny/WorkerCard.tscn` i `Sceny/worker_card.gd` obsługują kartę. |

W `project.godot` są też `_mcp_game_helper` z `addons/godot_ai/runtime/game_helper.gd` i `ScamManager`. Ten ostatni nie uruchamia się. Akcje wejścia to `B_Key`, `V_Key`, `ESC_Key`, `R_Key`, `LeftMouse`, `RightMouse`, `MouseWheelUp`, `MouseWheelDown` oraz zdefiniowane `E_Key` bez obsługi w badanej mechanice. Flagi `can_open_build_view` i `can_open_emplyee_view` są prawdziwe przy zamkniętych widokach.

### Co działało w testach

- B pokazuje siatkę i katalog. V pokazuje karty. Oba panele można otworzyć równocześnie. Esc zamyka oba. Zoom działa poza panelami, jest blokowany w każdym z nich i wraca po Esc. Przesuwanie kamery PPM nadal działa z otwartym panelem.
- Filtry All / Desks / Chairs / Electronics / Decorations zwróciły odpowiednio 2 / 1 / 0 / 0 / 1 kart. Wybór karty nie postawił mebla. Klik bez wyboru nie spowodował błędu. R odbija sprite, Esc usuwa nowy podgląd. Obrót obszaru zajmowanych pól był wcześniej odłożony.
- Jedno menu PPM pokazuje Move, Rotate, Remove i przy biurku opcje kadrowe. Roślina nie oferuje przypisania. Move zachowuje pracownika. Esc po przesunięciu i R odtworzył pozycję, odbicie i pełną widoczność. Odtworzenia rzeczywiście zajętych pól nie da się potwierdzić przy zerowym rozmiarze mebli.
- Trzy różne karty kandydatów pokazują Adama, Kasię i Marka z wartościami pracy pod presją 80, 65 i 50. Zatrudnianie i zwalnianie przenosi lub usuwa karty. Zwolniona osoba nie wraca na listę kandydatów. Menu drugiego biurka pomija przypisaną osobę. Assign i Unassign nie zmieniają licznika. Bez rośliny zwolnienie odpina pracownika od istniejącego biurka.

### Błędy wymagające naprawy przed symulacją

**1. Limit miejsc rozjeżdża się już po pierwszym biurku.** Docelowa reguła z kontekstu to `wolne miejsca = suma worker_slots zatwierdzonych mebli − liczba zatrudnionych`. Przypisanie mówi, przy którym biurku ktoś pracuje. Miejsce rezerwuje już zatrudnienie.

| Kolejne kroki jednego testu | Odczyt free_workers | Oczekiwany wynik |
|---|---:|---|
| Start | 1 | 0 |
| Jedno Basic Desk | 3 | 1 |
| Zatrudnij Adama | 2 | 0 |
| Zatrudnij Kasię | 1 | Odmowa i 0 |
| Zwolnij obie zatrudnione osoby | 1 | 1, ponowna rekrutacja możliwa |
| Spróbuj zatrudnić Marka | 1, odmowa | 0 po zatrudnieniu |

W `Skrypty/test.gd:99–103,219–222` dodawanie jest podwójne. Po Move zostaje dodawanie z ostatniego nowego podglądu. Przesunięcie rośliny po budowie biurka zwiększyło licznik o 1. `worker_manager.gd:16,47–67` zaczyna od 1, wymaga ponad 1, emituje sygnał przed odjęciem miejsca i nie zwraca go po zwolnieniu. W teście sygnał przy zatrudnieniu Adama pokazał 3, po wyjściu z funkcji było 2. Pole `WorkerData.free_workers` jest dodatkową nieużywaną kopią.

**2. Remove usuwa zajęte biurko.** `Skrypty/test.gd:330–346` sprawdza tylko globalny licznik. Po usunięciu jedynego przypisanego biurka zostało 0 mebli, 1 pracownik i 1 wpis w `assigned_workers`. Po zwolnieniu wpis nadal istniał. Przy dwóch biurkach pracownik znika z menu dostępnych osób po usunięciu tego zajętego. Blokada powinna chronić również ostatnie wolne fizycznie biurko, jeśli wszyscy zatrudnieni potrzebują miejsc.

**3. Dekoracja przerywa automatyczne odpinanie.** Postaw Plant, potem Basic Desk, zatrudnij, przypisz i zwolnij. `_on_employees_changed()` w `Skrypty/test.gd:389–403` wywołuje `has_worker()` także na roślinie. `plant_1.gd` nie ma tej metody. Błąd występuje przy zatrudnieniu i zwolnieniu. Pętla nie dochodzi do późniejszego biurka. Po zwolnieniu `is_hired == false`, ale biurko i lista przypisań nadal wskazują tę osobę. Menu filtruje dekoracje, sama funkcja `assign_employee()` nie sprawdza rodzaju obiektu. Pole `workplace_id` pozostaje −1 także po przypisaniu.

**4. Obiekty nie zajmują pól.** W aktywnych scenach biurka i rośliny `rect.size` ma 0 × 0. Tylko stary `object.tscn` ma wpisane 80 × 80. `Skrypty/test.gd:182–208` wylicza zero wymaganych pól i znajduje zero przecięć. Test liczby pól przechodzi i `isValid` jest prawdziwe. Dwa biurka w tej samej pozycji dały zero zajętych pól. To problem logiki zajętości. Y-sort dotyczy kolejności rysowania. `Sprite2D.get_rect()` opisuje teksturę, a pole `rect` opisuje miejsce na siatce.

**5. Stary cel i powtórzone wejście.** Po wskazaniu komórki 17 wyjazd poza siatkę i klik w (15, 35) postawiły biurko na 17. `_on_grid_gui_input()` aktualizuje tylko nowy, istniejący cel, a `_unhandled_input()` ufa poprzedniemu `isValid`. B i X dostarczone w tej samej klatce otworzyły i zamknęły katalog. Przyczyną jest sprawdzanie stanu całej klatki przez `Input.is_action_just_pressed` w obsłudze każdego zdarzenia. Wybór Plant podczas podglądu Basic Desk pozostawia podgląd biurka. Brakuje też sprawdzenia `selected.furniture_scene` przed `instantiate()` dla przyszłych niekompletnych danych.

### Start, UI i jakość kodu

- Godot zgłasza nierozpoznany UID `uid://cgi0gowib6ikm` w `project.godot:21`. W bieżącej gałęzi brakuje pliku ScamManager. Lokalna referencja `origin/main` (3509079) zawiera `Scripts/scam_manager.gd` i odpowiadający .uid. Uzgodnić integrację z właścicielem modułu. Nie usuwano wpisu ani nie kopiowano plików.
- `Sceny/Workers/workers_ui.gd:24` wywołuje nieistniejące `_center_window()`. W teście 1152 × 648 nagłówek miał środek na y = −100, zakładki zaczynały się na y ≈ −88. Po przesunięciu kamery można było przeciągnąć panel za nagłówek i użyć zakładek. Panele są w świecie gry. Przyciski zwolnienia i zatrudnienia mają tę samą teksturę. Tylko Adam ma portret. `refresh_lists()` usuwa poprzednie karty z opóźnieniem, więc podczas odświeżenia log chwilowo pokazał 5 zamiast 2 kandydatów. Po klatce lista była właściwa.
- `Sceny/Test.tscn:92–94` otwiera pusty FurnitureMenu przy starcie. W świeżym procesie headless pierwsze B nie otworzyło katalogu do czasu Esc. W już działającej sesji MCP B działało.
- `Grid/grid.gd:33–45` dodaje kopię komórki do drzewa. Pierwotna instancja pozostaje bez rodzica. Po starcie stwierdzono 296 osieroconych PanelContainer przy 64 widocznych w drzewie komórkach. Przy zamykaniu Godot zgłaszał wycieki. Settery wielokrotnie tworzą siatkę. W `test.gd:192,194` są też ostrzeżenia o przesłanianiu nazw `objectCells` i `isValid`.
- Po osobnym uruchomieniu starszych scen `Sceny/Workers/test_worker.gd:12` czyta nieistniejące `nazwa_pracownika`, a `Skrypty/node2d_grid.gd:9` w `Sceny/Grid_rotated.tscn` odwołuje się do brakującego sygnału `cell_clicked`. Obie sceny są poza głównym przebiegiem gry.

### Statystyki i dalszy plan

Dane istnieją. `energy` i `komfort` są typu float, `hapiness` jest typu int. Po 5,3 s przy biurku wartości pozostały 100, 100, 50. Karta odczytuje szczęście, pracę pod presją i siłę perswazji podczas inicjalizacji. Brakuje `WorkerStatsTimer`, `get_worker_workplace()`, `calculate_comfort()`, `update_worker_stats()`, sygnału `worker_stats_changed` oraz pól `comfort_bonus` i `comfort_radius`. Opis rośliny zapowiada wpływ na samopoczucie, którego kod jeszcze nie oblicza.

1. **Stanowiska i pracownicy.** Jedno miejsce w kodzie odpowiada za zmianę pojemności. Na start 0, zatrudnianie od 1, zmiana stanu przed sygnałem. Sprawdzać stanowisko przed wywołaniem metod pracownika, zablokować usuwanie zajętego biurka i spadek pojemności poniżej zatrudnienia. Testy z rośliną w obu kolejnościach, dwoma biurkami i co najmniej dwiema osobami. Po zwolnieniu ponowny nabór ma działać. Move, Esc, Assign i Unassign nie zmieniają liczby miejsc.
2. **Siatka i wejście.** Ustawić poprawne rozmiary obu obiektów (propozycja na start 1 × 1), odrzucać pusty obszar. Weryfikować cel pod kursorem ponownie przy kliknięciu, czyścić stan także przy wyjściu i w przerwie między polami. Użyć zdarzeń wejścia. Testy kolizji, krawędzi, kliknięcia UI, zmiany wyboru, Move, Esc i Remove. Usunąć zbędne duplikowanie komórek i policzyć osierocone węzły ponownie.
3. **Start i obsługa okien.** Zamknąć popup na starcie, zapewnić dostępność kart i zakładek w obszarze okna, rozróżnić akcje zatrudnienia i zwolnienia. Powtórzyć test B/V/Esc i zoomu. Błąd autoloadu rozwiązać osobno z zespołem.
4. **Symulacja.** Zachować istniejące pola danych. Jeden timer w Test co 5 s i jeden sygnał po całej grupie. Karty aktualizują wartości bez tworzenia list od nowa. Propozycja z kontekstu do potwierdzenia — energia −2 przy biurku i +3 poza nim, komfort bazowy 50 plus wyposażenie w zasięgu, bez stanowiska 0. Szczęście +1 od komfortu 70, −1 poniżej 50, dodatkowe −1 poniżej 30 energii. Wartości ograniczyć do 0–100 z zachowaniem typów. Testy z dekoracją poza i w zasięgu, po usunięciu, podczas przenoszenia i anulowania. Liczyć ostatnie zatwierdzone położenie. Sprawdzić granice i brak wielokrotnej aktualizacji po otwieraniu UI.

Po każdym kolejnym etapie dopisać datę, decyzje, zmienione pliki, wyniki testów, ograniczenia i następny krok. Dalsze tematy to generowanie kandydatów, Y-sort mebli, niesymetryczne obszary, zapis i odczyt. Wymagają odrębnego uzgodnienia.
