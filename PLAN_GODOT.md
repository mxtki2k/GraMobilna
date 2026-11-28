# Plan przeniesienia „Janusza Biznesu” na Godota (Android)

Stan: prototyp w HTML/JS (`prototypes/janusz/`, ok. 465 KB: 30 modułów czystej logiki ≈ 210 KB, `zlecenia.js` UI/przepływ 146 KB, `scenes.js` 75 KB, `jobs.js` dane 62 KB, `pixel.js` 23 KB), ponad 20 plików testów i symulacji w Node.
Godot: w repozytorium jest już projekt „Storm Catcher” (Arrow Escape, `project.godot`, `scripts/core`). Janusz ma być osobnym projektem, żeby nie mieszać eksportów.

## 1. Decyzje do podjęcia przez człowieka (przed startem)
| # | Decyzja | Rekomendacja |
|---|---|---|
| 1 | Droga: (A) port logiki i UI na GDScript, (B) opakowanie HTML w aplikację (WebView/TWA) | A jako cel, B opcjonalnie jako szybki test na telefonie przez 1 sesję (PWA/TWA) |
| 2 | Wersja JS po cięciu | Zostaje jako laboratorium balansu (symulacje) i wersja webowa do demo |
| 3 | UI 1:1 czy przeprojektowane pod dotyk | Zachować przepływ i teksty, przeprojektować układ pod ekran 720×1280 |
| 4 | Platformy | Android najpierw (AAB, Google Play wewnętrzny test), iOS później |
| 5 | Monetyzacja (cel „na zarobek”) | Do ustalenia: nagradzane reklamy (np. ×2 premia), płatne „Kapitał startowy”, bez pay-to-win. Wymaga osobnej decyzji i polityki prywatności |
| 6 | Ocena wiekowa | Satyra z alkoholem i jazdą po pijanemu: sprawdzić wymogi Google Play (kwestionariusz IARC) przed publikacją |
| 7 | Katalog projektu | `janusz_godot/` z własnym `project.godot`, Arrow Escape bez zmian |

## 2. Zasada przewodnia: parytet zamiast „przepisania na oko”
Logika gry jest deterministyczna, gdy dostanie ten sam generator losowy. Dlatego każdy moduł portujemy **z automatycznym dowodem zgodności**:
1. **Wspólny PRNG.** `Rng.lcg(seed)` w GDScript z tymi samymi stałymi co JS (`s = (s·1664525 + 1013904223) mod 2^32`). Liczby mieszczą się w 64-bitowych int, więc wynik jest identyczny.
2. **Złote dane** (`tests/golden/<moduł>.json`) generuje skrypt Node (`tools/golden.js`): wejścia (w tym stany gry i ziarna), wyjścia i wersja modułu. Godot ładuje plik i porównuje (tolerancja 1e-9, kolejność kluczy nieistotna).
3. **Testy parytetu obrazu**: ta sama scena pixel art, te same tokeny stanu → PNG z JS i z Godota, porównanie piksel po pikselu.
4. **Testy scenariuszy**: skryptowana rozgrywka (komendy + ziarno) kończy się skrótem stanu, który musi być identyczny w JS i Godot.
Bramki: moduł jest „portem” dopiero, gdy jego plik parytetu przechodzi w Godocie headless.

### Pułapki JS → GDScript (lista kontrolna)
- `Math.round(-2.5)` to −2, a `round(-2.5)` w Godocie to −3: własny `Mathx.round_js`. To samo dla `%` z liczbami ujemnymi i `toFixed`/`toLocaleString` (format kwot `zl()` z twardą spacją).
- `undefined` i `null`, „prawdziwość” wartości (`||`, `&&` jako domyślne), dziury w tablicach, `sort` (stabilny), porządek kluczy obiektu.
- Daty: `Date.UTC` w `czas.js`: własny algorytm kalendarza (bez `Time`), żeby uniknąć stref czasowych.
- Dzielenie całkowite i zmiennoprzecinkowe: wszędzie `float` jawnie. Liczby JS to double, `float` w Godocie też (64-bit), więc błędy zaokrągleń są takie same.
- Niemutowalność: moduły zwracają kopie, w GDScript `duplicate(true)`. Stan gry to zwykłe `Dictionary` zgodne z JSON, żeby port był 1:1 i zapisy były proste.

## 3. Architektura docelowa
```
janusz_godot/
  project.godot, export_presets.cfg
  core/        czysta logika (class_name, static): Fuszerka, Czas, Ksiega, Stawka, Terminy, Umowa, Kalendarz, Sezon, Ekipa, Swiat, Siedziba, Bus, ...
  data/        JSON generowane z JS (jobs, klienci, roboty, kursy, narzędzia) - jedno źródło prawdy: roboty/*.rob + jobs.js
  engine/      Silnik: maszyna stanów rozgrywki + API komend (bez UI)
  art/         PNG: ikony, portrety (już wyeksportowane w assets/pixel), atlasy
  render/      PixelCanvas (rc, px, dith, line, disc, spr), Sceny (port scenes.js), shader nocy
  ui/          sceny .tscn i skrypty ekranów + komponenty (Karta, Przycisk, Pasek, Modal, Lista)
  autoload/    Gra (stan), Rng, Zapis, Ustawienia
  tests/       parity/*.gd, golden/*.json, scenariusze, run.sh
```
- Dane: `tools/export_dane.js` zrzuca JOBS, niespodzianki, klientów, kursy, narzędzia, kontrakty, przetargi, ubrania do `data/*.json`. Generator `.rob` zostaje w Node (build-time), Godot nie wymaga Node'a w czasie działania.
- Silnik bez UI: dziś `zlecenia.js` miesza przepływ z DOM. Przed portem robimy **R0 w JS**: rozdzielenie na `silnik.js` (przejścia stanów, komendy typu `wybierz_opcje`, `zatrzymaj_znacznik`, `przyjmij_kontrakt`, zdarzenia i modale jako dane) i cienki widok. Dzięki temu scenariusze działają headless w JS i w Godocie.
- Sceny pixel art: zamiast setek wyeksportowanych kombinacji portujemy sam kod rysujący (imperatywny, liniowy) do GDScript rysującego w `Image` → `ImageTexture` (4 klatki/s). Noc: shader (pasma światła) albo ten sam algorytm CPU, porównany z JS testem obrazu.
- Czcionki: Jersey 10 i VT323 (licencja OFL, wbudować). Ekran 720×1280 portret, cele dotykowe ≥ 48 dp, tryb `canvas_items`.
- Zapis: JSON w `user://`, wersja schematu i migracje (`Zapis.migruj`). Meta-postęp (prestiż) osobny plik.

## 4. Kamienie milowe (kolejność, nakład w sesjach, bramka akceptacji)
| Etap | Zakres | Sesje | Bramka |
|---|---|---|---|
| **G0** | Szkielet projektu, `Rng`, `Mathx`, data, runner parytetu, CI (`tests/run.sh` łączy Node i Godot), `tools/golden.js` | 1 | Jeden moduł (`czas`) przechodzi parytet |
| **R0** (JS) | Rozdzielenie `zlecenia.js` na `silnik.js` + widok, scenariusze headless w Node | 2 | Wszystkie dotychczasowe ścieżki E2E z `scratchpad` działają bez DOM |
| **G1** | Rdzeń ekonomii: fuszerka, czas, kalendarz, sezon, księga, stawka, terminy, umowa, klienci, zmęczenie, wypalenie, specjalizacje, szkolenia, ubezpieczenie, bus, rok | 2 | Parytet wszystkich + `tests/parity` zielone |
| **G2** | Świat: ekipa, swiat (kierowcy), siedziba, finanse, osiedle, fabuła, ubrania | 2 | Parytet |
| **G3** | Zaawansowane: alledrogo, kontrakty, przetargi, zlecenia_ekipy, roboty (dane i niespodzianki), generator danych | 2 | Parytet + scenariusz „kontrakt do końca” |
| **G4** | Silnik rozgrywki w GDScript (port `silnik.js`) | 2 | Scenariusze: te same skróty stanu co JS dla 10 przebiegów |
| **G5** | Grafika: PixelCanvas, port `scenes.js` (10 robót + siedziba + generyczna), ikony/portrety jako atlas, animacje narzędzi, noc | 3 | Parytet obrazu dla zestawu stanów (≥ 200 PNG) |
| **G6** | UI: ok. 25 ekranów (menu, zlecenie, wynik, ekipa, siedziba, finanse, osiedle, fabuła, Alledrogo, szafa, plan dnia, kontrakty, przetargi, prestiż...), komponenty, motyw, modale | 4 | Pełna ścieżka „pierwsze 3 dni gry” bez błędów, test dotykowy na telefonie |
| **G7** | Zapis/odczyt, migracje, ustawienia, meta-postęp, onboarding/samouczek | 1 | Zapis w trakcie zlecenia i po restarcie |
| **G8** | Android: szablon eksportu, podpis, AAB, wydajność, bateria, ikony, ekran startowy | 1–2 | Instalacja na telefonie, 30 minut gry bez zacięć |
| **G9** | Dźwięk (SFX lista), wibracje, polish, monetyzacja po decyzji, wersja testowa w Google Play | 2 | Wewnętrzny test |
Razem ok. 22–24 sesji. Bez R0 ryzyko porównania silnika wzrasta, więc to obowiązkowy krok.

## 5. Lokalny agent (Ollama) i oszczędność tokenów
Port modułów to praca mechaniczna z automatyczną weryfikacją, więc idealna do delegowania:
- `tools/port_modul.js` (do napisania w G0): bierze moduł JS + przewodnik stylu GDScript + plik parytetu, prosi lokalny model o `core/<moduł>.gd`, uruchamia `godot --headless --script tests/parity/<moduł>.gd`, odsyła pierwsze rozbieżności (ścieżka i wartości) i powtarza do 5 razy. Ten sam wzorzec co `tools/ollama_robota.js`.
- Lokalny model: porty modułów logiki i scen (rysowanie), tłumaczenie tekstów UI z szablonów. Chmurowy: architektura, R0, shadery, projekt UI, przegląd, strojenie, debug parytetu, który się nie zbiega.
- Zasady oszczędzania: jedno zadanie = jeden moduł + jego test parytetu; wyniki testów do pliku, w czacie tylko różnice; nie czytać całych plików (zakresy linii); dane generowane skryptami, nie ręcznie.
- Szacunek: ok. 60% tokenów (porty i sceny) idzie do modelu lokalnego, jeśli przechodzi walidator w ≤ 3 próbach. Moduły, w których model utknie (np. `alledrogo`, `kontrakty`), dokończy chmurowy.

## 6. Ryzyka i środki zaradcze
| Ryzyko | Środek |
|---|---|
| Rozjazd JS ↔ GDScript (zaokrąglenia, kolejności) | Złote dane, jeden PRNG, lista pułapek, `Mathx` |
| `zlecenia.js` jako monolit z DOM | Etap R0 przed portem |
| Koszt portu scen (75 KB) | Mechaniczny port + test obrazu; generyczne sceny robót z generatora |
| Wydajność odświeżania `Image` w mobilnym Godocie | 128×80 px, 4 fps, tylko aktywna scena; w razie potrzeby shader zamiast CPU dla nocy |
| Dwa źródła prawdy (JS i Godot) | Do cięcia JS jest źródłem balansu, Godot dostaje dane i logikę z parytetu; po cięciu dane w `data/` + `.rob` |
| Polityka Google Play (alkohol, reklamy) | Ocena IARC, polityka prywatności, brak danych osobowych w grze |
| Rozrost zakresu | Nowe funkcje dopiero po G8; Arrow Escape odłożony |

## 7. Definicja „MVP w Godocie”
Pełna pętla zleceń z niespodziankami, nocą i terminami, ekipa i siedziba, kontrakty, przetargi, Alledrogo, szafa, plan dnia, rok i prestiż, zapis, polski interfejs, działa na Androidzie w orientacji pionowej, wszystkie testy parytetu zielone, 30 minut gry bez błędów.

## 8. Pierwsze kroki (G0, jedna sesja)
1. Utworzyć `janusz_godot/` z `project.godot` (720×1280, portret), katalogami z sekcji 3 i `tests/run.sh`.
2. Napisać `Rng`, `Mathx.round_js`, `Data` (ładowanie JSON), runner parytetu z raportem pierwszej różnicy.
3. Napisać `tools/golden.js` i `tools/export_dane.js`; wygenerować złote dane dla `czas`, `ksiega`, `stawka`.
4. Przeportować `czas` jako pierwszy moduł; jeśli parytet jest zielony, G0 zamknięty.

## Status R0
ZROBIONE (silnik bez DOM). `silnik.js` ma całą pętlę rozgrywki: zlecenie od `newJob` do `settleJob`, czekanie i telefony, ekipę, kontrakty, przetargi, rok i prestiż, szafę, wypłatę, reklamacje. Bramka spełniona: `tests/silnik.test.js` przechodzi ścieżki w czystym Node (bez DOM), `tests/scenariusze.test.js` te same przez interfejs w jsdom. Poza silnikiem zostały ekrany i komendy Alledrogo, siedziby, finansów, osiedla, fabuły: do przeniesienia razem z portem G4 (wzorzec: `ask` + dane zamiast HTML).

## Status G0
ZROBIONE. `janusz_godot/` (osobny projekt Godot 4.4, 720×1280): `core/mathx.gd` (round_js, fdiv, pmod, pad2, zl z twardą spacją i „-0”), `core/rng.gd` (LCG jak w JS), `core/czas.gd` (port czas.js z własnym kalendarzem). `tools/golden.js` generuje `janusz_godot/tests/golden/*.json` z JS (czas 2663 przypadki, mathx 62, rng 8). Runner `janusz_godot/tests/parity.gd` porównuje wyniki (tolerancja 1e-9). `tests/run.sh` łączy Node, Arrow Escape i parytet; `.github/workflows/testy.yml` robi to samo w CI (workflow nie był jeszcze uruchamiany).
Bramka spełniona: moduł `czas` przechodzi parytet 2663/2663. Znaleziona pułapka: `floor(x + 0.5)` daje inny wynik niż `Math.round` dla 0,49999999999999994. Dodać do listy pułapek, nowe porty trzeba testować zawsze z takimi liczbami.
Jak dodać moduł: napisać `core/<m>.gd` (funkcje static, snake_case), dopisać generator przypadków w `MODULES` w `tools/golden.js`, uruchomić `./tests/run.sh`.

## Status G1
ZROBIONE. Rdzeń ekonomii przeniesiony do GDScript z parytetem JS: `fuszerka`, `czas`, `kalendarz`, `sezon`, `ksiega` (`core/ksiega.gd`), `stawka`, `terminy`, `umowa`, `klienci`, `zmeczenie`, `wypalenie`, `spec` (specjalizacje), `szkolenia`, `ubezp` (ubezpieczenie), `bus`, `rok` w `janusz_godot/core/`. Razem 16119 przypadków w `tests/parity.gd`, 0 różnic. Bramka spełniona.
- Dane z JS: `tools/export_dane.js` zrzuca `data/popyt.json`, `kursy.json`, `obszary.json`, `roboty.json`, `klienci.json` (jedno źródło prawdy: prototyp i generator `.rob`). Moduły Godota czytają je z `res://data/`.
- Złote dane (`tests/golden/`, ok. 4,5 MB) nie są w git: `tests/run.sh` je generuje. Argumenty `{"$rng": ziarno}` i `{"$data": "roboty", "id": "kran"}` w złotych danych oznaczają generator LCG i wpis z `data/`.
- Pułapki znalezione przy porcie: `sort` w JS jest stabilny (ranking i najlepszy/najgorszy miesiąc robione ręcznie), `||` traktuje 0 jak brak (`_or`), klucze `lines` w JSON są tekstami (`"5"`, nie liczbą), `Math.round` (`Mathx.round_js`), `exp()` w V8 i w libm mogą się różnić na ostatnim bicie (w praktyce zgodne w całych testach).
- Do G2: ekipa, świat (kierowcy), siedziba, finanse, osiedle, fabuła, ubrania.

## Status G2
ZROBIONE. Świat i firma w GDScript z parytetem JS: `ekipa`, `swiat` (kierowcy, alkohol, policja, wypadki), `siedziba`, `finanse`, `osiedle`, `fabula`, `ubrania` w `janusz_godot/core/`. Razem z G0 i G1 parytet obejmuje 25 modułów i 47803 przypadki, 0 różnic (`./tests/run.sh`, kod wyjścia 0). Bramka spełniona.
- Nowe dane z JS (`tools/export_dane.js`): `kandydaci.json`, `siedziba.json`, `osiedle.json`, `fabula.json`, `ubrania.json`. Sceny fabularne to dane (tekst, wybory, skutki), a warunki `when` i `requires` z JS są w `fabula.gd` (JSON nie przenosi funkcji).
- Pomocnik `Mathx.num_str` odtwarza sklejanie liczb w tekście jak w JS (np. 500, nie 500.0). Argumenty `{"$data": "kandydaci", "id": "kacper"}` w złotych danych to wpis z `data/`.
- Pułapki z G2: prawdziwość wartości (`!!c.owedContact`) liczona ręcznie dla tekstu, null i bool, `Object.assign` zastąpione `duplicate(true)` i `merge`, kolejność wywołań generatora (np. `resolveTheft`, `lumpeks`) zachowana co do jednego losowania, sortowania stabilne wstawiane ręcznie (`defaultPay`, kolejność rat w `settle`).
- Złote dane mają już 17 MB (poza gitem); jeśli CI zwolni, ograniczyć liczbę ziaren w `swiat` i `siedziba`.
- Zostaje do G3: alledrogo, kontrakty, przetargi, zlecenia_ekipy, roboty (dane i niespodzianki), generator danych.

## Status G3
ZROBIONE. Zaawansowane moduły w GDScript z parytetem JS: `alledrogo`, `kontrakty`, `przetargi`, `zlecenia_ekipy` i `roboty` (logika z `jobs.js`: niespodzianki, telefony z ulicy) w `janusz_godot/core/`. Razem z G0-G2: 30 modułów i 67373 przypadki, 0 różnic (`./tests/run.sh`, kod wyjścia 0). Bramka spełniona.
- Scenariusz „kontrakt do końca” (`core/scen.gd`, golden `scen`): 144 przebiegi (12 kontraktów, w tym 6 przetargowych, po 12 ziaren). Przyjęcie, wszystkie etapy oceniane `Fuszerka.evaluate`, odbiór końcowy z audytem, księgowanie w `Ksiega`; porównywane są dzienniki etapów, wynik odbioru, stan kasy, podsumowanie miesiąca i stan kontraktów. 51 przebiegów oblewa audyt, a w 136 odbiór wykrywa ukryte wady, więc ścieżki trudne są pokryte.
- „Generator danych”: Godot nie potrzebuje Node w czasie działania. `tools/export_dane.js` zrzuca do `data/` także `alledrogo.json`, `przetargi.json`, `kontrakty.json` (z kontraktami p_* z przetargów), `niespodzianki.json` (po scaleniu następstw z generatora `.rob`) i `poziomy.json` (58 poziomów). Dodanie roboty `.rob` i uruchomienie eksportu wystarcza, żeby parytet objął nowe zlecenie.
- Pułapki z G3: kolejność losowań w `genListings` (21 punktów, część warunkowa) zgodna z kolejnością wartości w literale obiektu JS, `toFixed(1)` w JS zaokrągla dokładne remisy w górę, a printf do parzystej (`Przetargi.fixed1`), moduły ładujące dane z `static var` cache, `Object.values` zachowuje kolejność wstawiania także po JSON.
- Zostaje: G4 (silnik rozgrywki w GDScripcie, port `silnik.js`).

## Status G4
ZROBIONE. `janusz_godot/engine/silnik.gd` to port `prototypes/janusz/silnik.js` w GDScripcie: stan gry (Dictionary zgodny z JSON), zegar i księga, czekanie/sen/urlop/telefony, ekipa na zleceniach, kontrakty, przetargi, rok i prestiż, Nowa Gra+, szafa, wypłata, reklamacje, upomnienia, raporty miesięczne oraz cały przebieg zlecenia (`new_job` -> `apply_option` -> `settle_job`). Okna wyboru to dane (`ask` + `answer`, `Callable` jako obsługa), a widok podpina `on_menu`, `on_top`, `on_prompt`, `on_screen`. Bramka spełniona: 21 skryptowanych scenariuszy daje w Godocie identyczny stan co w JS po każdym kroku (`silnik` 21/21, razem z modułami 67394 sprawdzeń, 0 różnic).
- Scenariusze (`engine/scenariusz.gd`, generator w `tools/golden.js`, moduł `silnik`): ten sam skrypt komend (`set`, `call`, `wait`, `waitUntilCall`, `answer`, `job`, `contractStages`, `crewDispatch`, `crewFinish`, `payday`, `drain`...) uruchamia się w JS i w Godocie z tym samym ziarnem. Po komendach z `snap` porównywany jest cały stan gry (ST), meta-postęp, zdarzenia widoku (menu, top, okna) i ostatnie okno wyboru. Scenariusze pokrywają: zlecenia dzienne i nocne z pomocnikiem, telefony z rywalem, kontrakt do końca z rezygnacją, przetargi, ekipę (wyjazd, odbiór, wypadki), rok z prestiżem i Nowa Gra+, wypłatę, reklamacje, upomnienia, raport miesięczny, szafę i ubrania firmowe, narzędzia z awarią, długie przebiegi po 16 zleceń.
- Zostaje poza silnikiem (UI i dane widoku): ekrany Alledrogo, siedziby, finansów, osiedla i fabuły (komendy w widoku JS, nieprzeniesione do `silnik.js`), `load_game` z migracjami starych zapisów (uproszczone). Wejdą z G6 (UI).
- Pułapki z G4: stan to referencje (słowniki), więc kopie robią `duplicate(true)` tam, gdzie JS tworzył nowy obiekt; licznik id przedmiotów (`Alledrogo.set_seq`) trzeba zerować na starcie scenariusza; `toFixed(1)` w tekstach (odbiór kontraktu) przez `Przetargi.fixed1`; lambdy w `ask` nie mogą zmieniać zmiennych lokalnych z zewnątrz (stan idzie przez słowniki).
- Dalej: G5 zrobione (patrz niżej), następne G6 (UI).

## Status G5
ZROBIONE. `scenes.js` (84 KB kodu rysującego) nie jest portowany ręcznie: `tools/js2gd.js` (transpiler na AST acorn, wartościowa semantyka JS przez `render/jsrt.gd`) generuje `janusz_godot/render/scenes.gd` (`node tools/zbuduj_render.js`, wywoływane z `tests/run.sh`). Ręcznie napisane są tylko `render/pix.gd` (paleta, siatka, `rect`, `rgba`) i stopka `tools/render/scenes_footer.gd` (`px`, `has`, `nightRGBA`, `job`, funkcje `golden_*`).
- Parytet obrazu (`golden` moduł `scenes`, 334 przypadki): 19 robót x (8 stanów z losowych opcji + klatki 0-7, 2 noce, 3 sceny z ludkami, 1 animacja narzędzia), 10 narzędzi x 4 fazy, 24 siedziby (4 poziomy, 4 pory roku, ulepszenia, bus, noc). Siatka porównywana wierszami znaków, noc przez MD5 bajtów RGBA. Wszystko zgodne za pierwszym razem po poprawkach kompilacji.
- `render/pixel_canvas.gd`: TextureRect z ImageTexture (filtr najbliższy), `show_grid` / `show_job`; w grze wołać 4 razy na sekundę. Ikony i portrety nie są portowane: PNG z `assets/pixel/` (eksport z `pixel.js`) ładuje się jako zwykłe tekstury.
- Pułapki: współrzędne ułamkowe w `px`/`rect` nic nie rysują (jak w JS), `Uint8ClampedArray` zaokrągla do parzystej (`_clamp_byte`), porównanie z `undefined` jest fałszywe (`JS.num` zamienia null na NaN), `JS.get` nie może się tak nazywać (konflikt z `Object.get`), lambdy z dekonstrukcją `([a, b]) =>` i spread w wywołaniu obsługuje transpiler, `Callable(self_script(), ..)` w inicjalizacji statycznej zwraca null (używamy nazw funkcji).
- Zostaje: UI (G6).
