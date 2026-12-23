# COSMIC PARTY

[Plan kolejnych etapów](PLAN.md) · [Podglądy kontrolera](screenshots/controller)

## Lobby, głosowanie 3D i ekran rozgrywki w Godot 4

Po starcie z lobby wybierz planetę na telefonie. Masz 10 sekund na zmianę głosu.
Kolejność jest taka sama jak na kontrolerze — A Coins, B Pong, C Hot Potato,
E Falling Floor i D Random. Remisy i losowanie rozstrzyga serwer C.
Po zbliżeniu kamery zobaczysz zasady i odliczanie. Coins ma przestrzenną
arenę z astronautami i obracającymi się monetami. W Hot Potato 3D bomba
przeskakuje między astronautami na pokładzie reaktora. W Falling Floor 3D
pęka i spada 48 platform nad kosmiczną przepaścią. W [Pongu 3D](screenshots/match/pong.png)
świetlna smuga pokazuje tor piłki, a po obu stronach kortu widać składy
i wynik drużyn. Gry mają wspólny interfejs i klasyfikację.
Wersja Pygame nadal działa przez `make run`.

Uruchom w katalogu projektu pod Linuksem lub w Ubuntu w WSL.
Wersja testowana to Godot 4.5.1 Standard, renderer Compatibility.
Make szuka programu w `~/.local/bin/godot`, następnie w PATH.

```bash
make demo-3d
# albo po instalacji zależności opisanych niżej
make run-3d
```

Demo uruchamia cztery postacie bez serwera. Klawisze 1–4 usuwają lub dodają
postać i wybierają platformę. Tab przełącza wybór (złota ramka).
R zmienia gotowość, C kolor, F minę, a spacja uruchamia skok i głosowanie.
Podczas głosowania wybierz gracza klawiszem 1–4, potem zagłosuj literą A–E.
Spacja kończy głosowanie wcześniej. Wybierz **Spacja → A → Spacja**, aby
rozegrać 30 sekund Coins. Po odliczaniu przejmij strzałkami ostatnio
wybranego astronautę. Pozostałe postacie same biegną do najbliższej monety.
Zwycięża gracz z najwyższym wynikiem. Przy remisie każdy ze zwycięzców
dostaje punkt.

Wybierz **Spacja → C → Spacja**, żeby zagrać w Hot Potato. Zostaw w lobby
co najmniej dwie postacie. Po odliczaniu strzałki przejmują wybranego gracza.
Z bombą podbiegnij do rywala. Pierścień wyznacza zasięg przekazania.
Po 1,5 sekundy trzymania bomba automatycznie przechodzi do najbliższego
rywala w zasięgu. Przekazanie nie resetuje zegara. Po 15–30 sekundach
posiadacz bomby odpada, a pozostali aktywni gracze dostają po punkcie.
W grze sieciowej steruj joystickiem na telefonie.

Wybierz **Spacja → E → Spacja**, żeby zagrać w Falling Floor. Po odliczaniu
przejmij wybranego astronautę strzałkami. Zejdź z pomarańczowych pól w ciągu
1,5 sekundy. Każda kolejna fala zostawia mniej miejsca. Przegrywasz też,
jeśli wejdziesz w powstałą już dziurę. Wygrywa ostatni gracz na platformie.
Jeżeli ostatni gracze spadną w tym samym kroku symulacji, każdy z nich
otrzymuje punkt. W trybie sieciowym steruj joystickiem na telefonie.

Wybierz **Spacja → B → Spacja**, żeby zagrać w Ponga do 3 punktów.
Po odliczaniu przejmij paletkę strzałkami ↑ i ↓. Na [telefonie](screenshots/controller/pong.png)
dotknij dowolnego miejsca na panelu na wysokości, na którą ma pojechać
paletka. Przesuwaj kciuk w pionie, żeby śledzić piłkę. Biała kreska wskazuje
cel, a kolorowa paletka pokazuje pozycję z serwera. Po podniesieniu palca
paletka dojedzie do celu i tam zostanie.

### Podium 3D i rewanż

W demie po jednej rundzie zobaczysz [podium](screenshots/match/podium.png)
z wynikami tej rundy. Skrót **P** w lobby pokazuje ceremonię z przykładową
klasyfikacją. Po 4 sekundach **Spacja** rozpoczyna nowe głosowanie z tą
samą załogą i zerowym wynikiem. **Esc** wraca od razu do lobby.

W grze sieciowej podium pojawia się po zakończeniu meczu. Przy
[remisie](screenshots/match/podium-tie.png) wszyscy liderzy dostają korony.
Po 4 sekundach gospodarz może wybrać na telefonie **Play Again**.
Wracacie do lobby z tą samą liczbą rund i gotowym gospodarzem. Gdy
pozostali potwierdzą gotowość, rozpoczyna się głosowanie. **Back to Lobby**
lub upływ 15 sekund od początku ceremonii przywraca lobby bez gotowości.
F11 przełącza pełny ekran w obu trybach. Zamknij okno, by zakończyć.

W trybie sieciowym zeskanuj QR z telefonu w tej samej sieci. Adres można
ustawić przez `CONTROLLER_IP=192.168.0.113 make run-3d`.
Porty i wymagania dla NAT opisano niżej. Nie uruchamiaj dwóch serwerów naraz.

Przy wolnym renderowaniu w WSL (llvmpipe) można użyć Godota dla Windows
z backendem w WSL. Uruchom z projektu na dysku Windows w domyślnej
dystrybucji WSL. Wskaż ścieżkę do programu przez `GODOT` lub zapisz ją
w lokalnym, ignorowanym pliku `.cosmic.mk`, np.

```make
GODOT ?= /mnt/c/Tools/Godot_v4.5.1-stable_win64_console.exe
```

Godot pobiera ramki STATE z portu 6000. QR generuje interpreter Pythona
wybrany przez Make (w konfiguracji mieszanej przez wsl.exe).
Scena powstaje w czasie działania. Otwórz `godot/project.godot` i użyj F5
z działającym bridge lub ustaw argumenty projektu `--demo`.
Modele są proceduralne. Krój Exo 2 jest objęty [licencją OFL](godot/OFL.txt).
Teksturę mgławicy wygenerowano za pomocą ImageGen.

Do testu głosowania i ekranów meczu służy `make check-match`.
Do pomiaru bez limitu 60 FPS służy `make benchmark-3d`. Wyniki pojawiają
się w terminalu, a kolejne obrazy w katalogu `captures/` są nadpisywane.
Pomiar obejmuje rozruch w pierwszej próbce i czas zapisu poprzedniego
obrazu w następnych próbkach.

## Wersja Pygame

Wieloosobowa, sieciowa gra imprezowa typu arkadowego, zbudowana w architekturze rozproszonej na potrzeby projektu z przedmiotu **Przetwarzanie Współbieżne i Rozproszone**. 

Rozgrywka opiera się na koncepcji wspólnego ekranu (np. telewizor/monitor z uruchomionym modułem graficznym), gdzie sterowanie postaciami odbywa się asynchronicznie za pomocą smartfonów połączonych z lokalną siecią bez konieczności instalowania zewnętrznych aplikacji.

---

## 📐 Architektura Systemu

System działa w architekturze hybrydowej, łącząc wysokowydajny serwer dedykowany (C), warstwę translacji protokołów (Python WebSockets) oraz klientów renderujących.

```text
Telefony ─── HTTP / WebSocket (8080) ──► bridge.py ── TCP (15001) ──► server.c
                                             ▲
                                             │ TCP (6000)
                                       game_display.py
```

### Komponenty Systemu

|            Komponent          |   Język  |                                     Rola w architekturze                                                 |
| ----------------------------- | -------- | -------------------------------------------------------------------------------------------------------- |
| **`server.c`**                | C        | Autorytarny serwer gry. Zarządza maszyną stanów, współbieżną obsługą klientów, fizyką i synchronizacją.  |
| **`bridge.py`**               | Python   | Serwer HTTP oraz asynchroniczny translator protokołów (Full-Duplex Relay: WebSockets ↔ TCP).             |
| **`game_display.py`**         | Python   | Klient renderujący. Pobiera stan gry i wyświetla główną planszę (Pygame, ~60 FPS).                       |
| **`static/controller.html`**  | HTML/JS  | Lekki interfejs kontrolera uruchamiany w przeglądarce mobilnej (Web-based D-pad).                        |

---

## ⚙️ Wymagania systemowe

* **Kompilator:** GCC z pełną obsługą wątków POSIX (`pthread`) oraz biblioteki matematycznej (`-lm`).
* **Środowisko:** Python 3.10 lub nowszy. Jeśli dla wersji systemowej brakuje gotowej paczki Pygame, użyj Pythona 3.12.

Instalacja pakietów w środowisku wirtualnym:
```bash
python3 -m venv venv
source venv/bin/activate
python3 -m pip install -r requirements.txt
```

---

## 🚀 Instalacja i Uruchomienie

### Uruchomienie gry w Linuksie lub WSL

Po zainstalowaniu zależności, w głównym katalogu projektu wpisz:

```bash
make run
```

Polecenie w razie potrzeby skompiluje serwer C, uruchomi bridge i otworzy okno Pygame. Adres kontrolera pojawi się w terminalu oraz w lobby. Zamknij okno lub naciśnij `Ctrl+C`, żeby zatrzymać grę.

`make run` używa aktywnego środowiska wirtualnego, `./.venv`, `./venv` albo `~/.venvs/lego-party`, jeśli któreś z nich jest dostępne. W pozostałych przypadkach używa `python3`. Gdy środowisko jest w innym miejscu, możesz wskazać interpreter poleceniem `make run PYTHON=/ścieżka/do/venv/bin/python`.

Do samej kompilacji użyj `make`. Jeśli potrzebujesz uruchomić komponenty osobno, po kompilacji uruchom `python3 bridge.py` i `python3 game_display.py` w osobnych terminalach z aktywnym środowiskiem.

### Dołączanie do rozgrywki

Podłącz telefon do tej samej sieci lokalnej co komputer i zeskanuj kod QR widoczny w lobby. Kontroler uzupełni PIN automatycznie. Jeśli wpisujesz adres w przeglądarce ręcznie, użyj adresu i PIN-u widocznych w lobby.

Bridge domyślnie wybiera adres IPv4 interfejsu używanego przez trasę domyślną. Jeśli wybrał adres VPN lub wirtualnego interfejsu WSL albo sieć nie ma trasy domyślnej, podaj adres osiągalny z telefonu:

```bash
CONTROLLER_IP=192.168.0.113 make run
```

W WSL 2 z NAT użyj adresu LAN komputera z Windows. Żeby telefon mógł otworzyć kontroler, przekieruj port TCP 8080 z Windows do WSL i dopuść połączenia przychodzące na ten port w zaporze Windows.

---

## 🕹️ Mechanika Rozgrywki i Fazy Gry

1. **Lobby.** Każdy gracz może wybrać kolor i minę figurki strzałkami w oknie **Edit astronaut** na kontrolerze i zatwierdzić podgląd przyciskiem **Save**. Pierwszy gracz zostaje gospodarzem. Wybiera 3, 5 lub 8 rund (domyślnie 5). Mecz zaczyna się automatycznie, gdy co najmniej dwie osoby są połączone i każda potwierdzi gotowość. Jeśli się rozłączy, rolę przejmuje jeden z obecnych graczy.
2. **Głosowanie.** Przed każdą rundą gracze mają 10 sekund na wybór zbierania monet, Ponga, Hot Potato, Znikającej planszy lub losowania.
3. **Minigra.** Plansza pojawia się przed startem i odlicza 3–2–1. Sterowanie i zegar gry ruszają po odliczeniu. Coins trwa 30 sekund, Pong toczy się do 3 punktów, a w Hot Potato gracze przekazują sobie bombę. W Znikającej planszy pomarańczowe, pękające kafelki odpadają. Wygrywa ostatnia osoba na planszy. Jeśli ostatni gracze spadną w tym samym momencie, remisują. Pary w Pongu zmieniają się w kolejnych rundach.
4. **Wynik rundy.** Każdy zwycięzca dostaje po jednym punkcie do klasyfikacji sesji. Dotyczy to też remisów, graczy ze zwycięskiej drużyny w Pongu i ocalałych w Hot Potato. Po komunikacie o zwycięzcy tabela pokazuje przyrost punktów i przesuwa wiersze na nowe miejsca. Potem automatycznie rusza kolejne głosowanie lub podium.
5. **Powrót po rozłączeniu.** Skład sesji jest zamknięty. Telefon może odzyskać swoje miejsce po rozłączeniu lub odświeżeniu tej samej karty. Jeśli brakuje graczy do wznowienia, sesja czeka do 30 sekund i w razie potrzeby kończy się z dotychczasowym wynikiem.
6. **Podium.** Po ostatniej rundzie ekran odsłania miejsca od trzeciego do pierwszego. Gracze z równą liczbą punktów zajmują wspólne miejsce. Po animacji gospodarz może kliknąć **Play Again**, aby wrócić do lobby z tą samą liczbą rund i potwierdzić własną gotowość do rewanżu. Może też otworzyć lobby, które w przeciwnym razie otworzy się automatycznie.

Na ekranie dołączania **Watch** otwiera podgląd rozgrywki po podaniu PIN-u. **Practice** uruchamia lokalny, 30-sekundowy trening zbierania monet na telefonie lub komputerze. Na podium **Download Session Card** zapisuje końcową klasyfikację jako obraz PNG.

---

## 🛰️ Protokół Komunikacyjny (TCP, port 15001 przy uruchomieniu przez bridge)

Wszystkie wiadomości przesyłane są asynchronicznie jako ciągi tekstowe UTF-8 zakończone znakiem nowej linii (`\n`).

### Klient → Serwer
* `JOIN:<pin>:<name>` – Dołączenie do otwartego lobby. W pokoju jednocześnie może grać tylko jedna osoba o danym nicku. Klient TCP może też wysłać `JOIN:<name>`.
* `RESUME:<pin>:<token>` – Odzyskanie dotychczasowego miejsca na podstawie prywatnego kodu przekazanego telefonowi przy dołączeniu.
* `ACTION:<kierunki>` – Przesłanie intencji ruchu (np. `ACTION:U`, `ACTION:RD`). Obsługuje składowe: **L**eft, **R**ight, **U**p, **D**own.
* `ACTION:pad=300` – Docelowa wysokość środka paletki Ponga od 44 do 556. Serwer przesuwa paletkę o maksymalnie 18 jednostek na krok symulacji. Wspólną paletką kieruje ostatnie polecenie drużyny.
* `ROUNDS:<3/5/8>` – Ustawienie długości sesji przez gospodarza.
* `READY:1` i `READY:0` – Potwierdzenie lub cofnięcie gotowości w lobby.
* `AVATAR:<kolor>:<mina>` – Zapis obu ustawień figurki w lobby.
* `LOBBY` – Powrót do lobby z podium na polecenie gospodarza po animacji.
* `REMATCH` – Zgłoszenie gotowości gospodarza do rewanżu z podium na polecenie gospodarza po animacji, gdy połączeni są co najmniej dwaj gracze.
* `VOTE:<A/B/C/D/E>` – Oddanie głosu w fazie wyboru minigry. D oznacza losowanie, a E Znikającą planszę.
* `PING` – Ramka kontrolna obecności klienta (Heartbeat send co 3s).
* `DISPLAY` – Rejestracja dedykowanego klienta graficznego (Pygame).

### Serwer → Klient
* `WELCOME:<id>` – Potwierdzenie rejestracji w strukturach serwera, zwraca przydzielony ID (0-3).
* `TOKEN:<token>` – Prywatny kod powrotu, wysyłany przed potwierdzeniem dołączenia.
* `RECONNECT:<id>` – Potwierdzenie odzyskania miejsca, wyniku i drużyny w trwającej grze.
* `DISPLAY_OK` – Potwierdzenie autoryzacji ekranu głównego.
* `PONG` – Odpowiedź na ramkę żywotności.
* `ERROR:<msg>` – Komunikat błędu (np. pełny serwer, gra w toku).
* `STATE:<json_string>` – Pełny zrzut stanu gry wysyłany w pętli co ~16.6 ms (~60 TPS).

Po zakończeniu rundy pole `result.winners` zawiera nicki wszystkich zwycięzców. `result.eliminated` zawiera nick gracza, na którym wybuchła bomba, albo `null`. Zwycięską drużynę Ponga wskazuje `pong.win`.

Pole `match` zawiera numer aktualnej rundy, limit rund, identyfikator gospodarza i klasyfikację sesji. Dodatkowe fazy `6` i `7` oznaczają odpowiednio podium i oczekiwanie na powrót graczy.

### Format ramki stanowej JSON (Przykład)
```json
{
  "phase": 1,
  "time_left": 30,
  "vote_left": 10,
  "last_game": 0,
  "result": {"winners": [], "eliminated": null},
  "va": 1, "vb": 0, "vc": 1,
  "votes": [0, -1, 2, -1],
  "players": [
    {"id": 0, "name": "Pawel", "x": 80, "y": 100, "score": 0, "color": "red", "team": 0}
  ],
  "coins": [
    {"x": 421, "y": 210}
  ],
  "pong": {"bx": 400.0, "by": 300.0, "py0": 300.0, "py1": 300.0, "s0": 0, "s1": 0, "win": -1, "spd": 9.0}
}
```

---

## 🔒 Rozwiązania Współbieżności i Problemów Sieciowych

| Zagrożenie / Problem | Zastosowane rozwiązanie |
| :--- | :--- |
| **Wyścigi (Race Conditions)** | Dostęp do krytycznych struktur danych (`players`, `coins`, `pong`) po stronie C jest w pełni izolowany za pomocą struktur blokad `pthread_mutex_t`. |
| **Opóźnienia (Network Latency)** | Model **sztywnego autorytarnego serwera** (Server-Authoritative). Klienci mobilni przesyłają jedynie intencje wejściowe (`ACTION`), cała fizyka i detekcja kolizji obliczana jest centralnie na serwerze. |
| **Zjawisko Jitteru** | Niezależny mechanizm taktowania pętli renderowania Pygame (~60 FPS) stosuje ciągłą interpolację liniową dla pozycji piłki i graczy, eliminując rwanie obrazu przy wahaniach pakietów. |
| **Nagłe rozłączenia (Drop-out)** | Mechanizm Heartbeatu. Brak ramki `PING` od klienta przez ponad 8 sekund (`HEARTBEAT_TIMEOUT`) skutkuje automatycznym wyczyszczeniem slotu gracza i zwolnieniem zasobów. |
| **Oszustwa (Cheating)** | Całkowity brak zaufania do klienta. Telefon nie zna pozycji monet ani innych graczy i nie decyduje o zmianie współrzędnych – serwer odrzuca niepoprawne pakiety. |

---

## 📁 Struktura Projektu

```text
lego_party/
├── server.c            # Wielowątkowy rdzeń serwera gry (C)
├── bridge.py           # Translator WebSocket ↔ TCP (Flask-Sock)
├── game_display.py     # Silnik renderowania i wizualizacji (Pygame)
├── Makefile            # Skrypt automatyzujący budowanie projektu
├── .gitignore          # Filtrowanie plików środowiska i binariów
└── static/
    └── controller.html # Responsywny kontroler mobilny (HTML5/JS)
```
