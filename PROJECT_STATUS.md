# Scam Center Tycoon — stan projektu i plan testów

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
