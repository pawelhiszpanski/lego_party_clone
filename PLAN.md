# COSMIC PARTY — dalsze etapy

## 1. Kontroler i płynność

- Utrzymać limit 60 FPS w normalnej grze. Pomiar bez limitu wykonywać tylko w benchmarku.
- Przed kolejnym etapem sprawdzić na fizycznych urządzeniach Android i iOS dołączenie przez QR, anulowanie gotowości, reakcję na krótki dotyk, zmianę orientacji i powrót z tła.
- Sprawdzić na Intel UHD 720p i 1080p z czterema graczami. Poza średnią mierzyć czas klatek podczas teleportacji i przejść między ekranami. Budżet klatki przy 60 FPS wynosi około 16,7 ms.

## 2. Głosowanie i wspólny interfejs rozgrywki

Zrealizowano w Godocie. Plansze 2D służą do gry podczas dalszej migracji.
Test renderowania uruchamia `make check-match`.

- Wydzielić odbiór STATE z lobby do wspólnego modułu Godota. Utrzymać jedno połączenie przy zmianie scen.
- Przejść ze skoku w nadprzestrzeń do wyboru celu podróży. Zachować te same litery i kolejność gier na telefonie i telewizorze, pokazać głosy oraz czas z serwera.
- Przygotować wspólny pasek rundy, wyniku i czasu, odliczanie oraz ekran oczekiwania na powrót gracza.
- Sprawdzić zmianę głosu i powrót do trwającej sesji po restarcie ekranu.

## 3. Pierwsza pełna runda 3D

Coins ma działającą arenę 3D, animacje postaci, zbieranie monet oraz
obsługę zwycięstw i remisów. W demie można grać strzałkami.
Pozostaje test pełnej sesji trzech rund z fizycznymi telefonami.

- Zacząć od Coins. Odwzorować współrzędne planszy 800 × 600 na płaszczyznę 3D, zachować logikę ruchu i zbierania na serwerze C.
- Dodać animacje biegu, zbierania i wygranej. Przygotować wyniki rundy z przyrostem punktów oraz powrót do głosowania.
- W teście kontrolowanym rozegrać trzy rundy Coins. Porównać wynik i kolejność graczy z danymi serwera. Do czasu migracji innych gier zachować pełny tryb Pygame.

## 4. Pozostałe areny

- Hot Potato 3D korzysta ze wspólnej areny i ruchu z Coins. Sprawdzono przekazania, eksplozję i punktację z czterema klientami WebSocket. Wibracje wymagają sprawdzenia na fizycznym telefonie.
- Falling Floor 3D ma 48 niezależnych platform, ostrzeżenia i animowane eliminacje. Test z czterema klientami potwierdził przyznanie punktu i przejście do następnej rundy. Test lokalny sprawdza też równoczesny upadek ostatnich graczy.
- Pong 3D ma kort z podświetlanymi paletkami, smugę piłki i tablice drużyn. W teście czterech klientów mecz zakończył się wynikiem 3 do 2, obaj zwycięzcy dostali punkt i ruszyła druga runda. W mobilnej emulacji Chrome przejazd paletki przez kort zajął 516–535 ms. Pozostaje ocena wygody na fizycznych telefonach.
- Po każdej arenie wykonać test z 2–4 graczami, rozłączeniem i wznowieniem.

## 5. Pełna sesja i wydanie

- Podium 3D odsłania miejsca od trzeciego do pierwszego i honoruje wszystkich zwycięzców przy remisie. Test Godota obejmuje ceremonię, rewanż i powrót do lobby. Do sprawdzenia pozostają zmiana gospodarza podczas ceremonii, karta wyników oraz widz.
- Przejść sesje po 3, 5 i 8 rund na Windows z WSL oraz na natywnym Linuksie. Porównać czasy klatek z pomiarami pierwszego etapu.
- Dopiero po akceptacji pełnej sesji zdecydować o zmianie domyślnego ekranu w make run.
