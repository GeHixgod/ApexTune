# ApexTune 2026.12.20

Українською — нижче.

## Faster

- **“Programs” opens faster.** The catalog is prepared in the background, a little at a time, while the window is idle.
- **What is already installed is shown at once**, with the state from last time. A new check runs in the background and corrects it. This works from the second time you open “Programs” in this version.
- **Icons of installed programs** are read directly from the program. The Start menu and program folders are searched only when that is not enough.
- **A long history no longer slows down the start.** Reading it takes about half the time or less.
- **Less work after the start.** ApexTune no longer starts the Windows code compiler just to find out the size of the Recycle Bin.
- **`System.Drawing` is no longer loaded at the start.** It is loaded only when icons of installed programs are shown.

## More convenient

- Click the ApexTune name or logo at the top left to open “Home”.
- A cross in the search box clears the text in one click.

## Fixed

- “Remove” did not work for a dead shortcut in the Startup folder once the cleanup sizes had been measured. In the opposite order, the Recycle Bin was shown as empty.
- The history of changes and the logs were not visible if the ApexTune folder had square brackets in its path.
- The quick start command could bring the previous version back if an update had been interrupted before that.
- The language button no longer turns dark while Windows is being checked, and the language can be switched right away.
- No outline stays around a button after a mouse click. It appears only when you move with the keyboard.
- “Priority for games” now sets SystemResponsiveness to 10 instead of 0. Windows replaces values below 10 with 20, so 0 most likely did nothing. If you applied this item before, it is shown as not applied: apply it again to get the new value. The history of changes still brings back your original value.
- Errors that used to pass silently (saving the state, starting background tasks, finishing an update) are now written to `Data\Logs\errors.txt`. The problem report includes this file.
- Texts are no longer loaded twice at the start, and leftover texts of a removed tweak are gone.

## Install

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Or download `ApexTune.zip`, unpack it and run `Start.bat`.

---

# Українською

## Швидше

- **«Програми» відкриваються швидше.** Каталог готується у фоні, потроху, поки вікно вільне.
- **Що вже встановлено, видно одразу:** ApexTune показує стан минулого разу, а нова перевірка йде у фоні й виправляє його. Це працює з другого відкриття «Програм» у цій версії.
- **Значки встановлених програм** читаються просто з програми. Меню «Пуск» і папки програм переглядаються лише тоді, коли цього не вистачає.
- **Довга історія змін більше не сповільнює запуск.** Вона читається щонайменше приблизно вдвічі швидше.
- **Менше роботи після запуску.** ApexTune більше не запускає компілятор Windows лише для того, щоб дізнатися розмір Кошика.
- **`System.Drawing` більше не завантажується під час запуску.** Вона потрібна лише для значків встановлених програм і завантажується разом із ними.

## Зручніше

- Натисніть назву або логотип ApexTune вгорі ліворуч, щоб відкрити «Головну».
- Хрестик у пошуку стирає текст одним натисканням.

## Виправлено

- «Прибрати» не працювало для мертвого ярлика в папці автозавантаження, якщо перед цим було виміряно розміри для очищення. А якщо навпаки, Кошик показувався порожнім.
- Історію змін і журнали не було видно, якщо в шляху до папки ApexTune є квадратні дужки.
- Команда швидкого запуску могла повернути попередню версію, якщо перед цим обірвалося оновлення.
- Кнопка мови більше не темніє, поки перевіряється Windows, і мову можна змінити одразу.
- Після кліку мишею навколо кнопки більше не лишається обведення. Воно з'являється лише під час керування з клавіатури.
- «Пріоритет для ігор» тепер ставить SystemResponsiveness = 10 замість 0. Значення, нижчі за 10, Windows замінює на 20, тому нуль, найімовірніше, нічого не давав. Якщо ви вже застосовували цей пункт, він буде показаний як не застосований: застосуйте його ще раз, щоб отримати нове значення. «Історія змін» і далі повертає ваше початкове значення.
- Помилки, які раніше зникали мовчки (збереження стану, запуск фонових завдань, завершення оновлення), тепер записуються в `Data\Logs\errors.txt`. Звіт про проблему містить цей файл.
- Тексти більше не завантажуються двічі під час запуску, а залишки текстів видаленого твіка прибрано.

## Встановлення

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Або завантажте `ApexTune.zip`, розпакуйте та запустіть `Start.bat`.
