# Scam Center Tycoon — stan projektu i plan testów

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
