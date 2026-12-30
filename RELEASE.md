# ApexTune 2026.12.15

Українською — нижче.

Everything new since 2026.12.7, the previous release on GitHub: versions 2026.12.8 to 2026.12.15.

## 2026.12.15: a new look, checked results and a restore point

### New look

- **Home with a dial.** It shows how much of the basic set is already active. Around it are the sections with progress bars, the last change, your PC, drives and quick actions. The menu is now at the bottom.
- **A hint panel.** Point at a tweak or click it, and the panel on the right says what it does, who needs it, what will stop working and whether it can be undone. Options are chosen there too.
- **Easier selection.** Cards go in two columns. “Select group” ticks a whole group, and Shift+click ticks everything between two cards. The panel always shows how much is selected and in which sections.
- **A run window.** The list of items with the time of each one, how long the current item takes, when Windows last replied and the total time. After 30 seconds of silence it says that the step is still running.
- **A console.** “Show console” opens the full log with the time of every line. You can copy it, and it stays available after the work ends.
- **Work can be minimized.** The window turns into a green button at the top. Meanwhile you can look through the pages and read hints.

### Every change is checked

- **“Done” means it really worked.** After each tweak ApexTune reads the setting again and looks at the error codes of Windows tools. If the change was not kept, you see “Done with remarks” and the reason.
- **“Changed, takes effect after a restart”.** A separate group for changes Windows shows only after a restart.
- **“Could not check”.** If Windows does not answer, ApexTune says so instead of calling the tweak off. A filter shows all such items.
- **“No effect on this PC”.** A mark with the reason, for example when the PC has too little memory for the tweak. Such items are not counted and are not ticked by “Select all”.

### Restore point

- **You decide each time.** The restore point is no longer a tweak. After the “What will change” window ApexTune recommends a point and asks: Yes or No.
- **Always before the changes.** With “Yes” the point is created first. If it fails, ApexTune asks whether to continue without it.
- **Nothing left behind.** The Windows limit on how often points are created is put back afterwards.
- **A close cross.** “What will change” and the other ApexTune message windows now have a cross in the corner. It works like Cancel: nothing is applied.

### Clearer waiting

- **Clear cancelling.** “Stopping after this step. Do not turn off the PC”.
- **No freezing on slow checks.** The driver check, Windows Update, startup and PC information load in the background with “Checking…”.
- **Shorter preparation.** Before applying, ApexTune checks again only the tweaks you selected, not all of them. The change history and hardware information are not read repeatedly either.

### Fixed

- Visual C++ packages 2008 to 2015+ opened their own windows during “After install”. Now all 12 install silently.
- Safety copies are checked one by one, and ApexTune names those that were not saved.
- Driver installation reports the real result: installed, a restart is needed, nothing new or an error.

## 2026.12.14: speed and order

### A faster start

- **The window opens sooner and is ready sooner.** ApexTune no longer compiles helper code at every start, reads the registry directly, and runs the slow Windows checks in the background.
- **English starts without a delay.** Translated files are kept in `Data\Cache` and made again only when the program changes.
- **Start time in the GitHub check.** Every new version is started next to the previous release, and the result is in the check summary.

### Easier to find things

- **Search looks everywhere.** Besides tweaks it finds pages, tools, problems from “Troubleshooting”, settings and programs in the catalog. Press a result to open it.
- **Jumps in long sections.** A row of buttons under the title leads straight to a group, UAC included.
- **Cleanup on its own.** “Tools” now has three tabs: “Cleanup”, “Drives”, “Repair and tweaks”.
- **A safer “Select all”.** It skips items marked “Careful” and everything that cannot be undone. You can still tick those yourself.

## 2026.12.13: Edge, Windows AI and small conveniences

### Removing Microsoft Edge

- **Only the browser goes away.** WebView2 always stays, because other programs need it.
- **Your data is a separate choice.** Bookmarks, passwords and history are deleted only if you tick “Delete Edge data too”. The tick is off by default, and without it the data stays on the drive.
- **A way back.** The “Bring Edge back” button on the card installs Edge again. Deleted data does not come back.
- **An honest result.** If Windows does not let Edge go, ApexTune says so and does not touch the data. A Windows update may install Edge again; ApexTune will tell you.

### Windows AI and Microsoft Defender

- **Remove the Windows AI package (CoreAI).** Careful: ApexTune cannot bring it back.
- **Hide the AI components page** in Windows Settings.
- **Do not send file samples to Microsoft.** Optional.
- **Turn off cloud protection.** Careful: Defender recognizes new viruses worse. Tamper Protection may refuse this change. ApexTune does not bypass it: it checks the result and says if nothing changed. Defender itself is never turned off.

### Small conveniences

- Music and games are not turned down during calls.
- No more “finish setting up your device” screen.
- Windows does not archive apps you rarely open.
- Gallery can be removed from File Explorer.
- The blue screen shows more details about the error.

## 2026.12.12: a shorter menu and disk cleanup

### A shorter menu and clearer cards

- **Fewer sections.** Games and Performance are now one section. Startup is a tab in “Programs”, and Drives is a tab in “Tools”.
- **Gear and language at the top.** The Settings gear and the language button sit side by side.
- **Your PC on “Home”.** Processor, graphics card, memory, system drive and Windows version in one card.
- **Labels on tweaks.** You see at once what needs a restart, what cannot be undone and what is new. One short line says who needs the tweak.
- **Filter.** By risk, by restart, only new ones or without those already applied.
- **Lists instead of a single option.** Search on the taskbar, what File Explorer opens and how long to delay major updates.
- **Dark theme for Windows.** A new optional tweak in “System”.

### Disk cleanup

- **Categories with sizes.** Temporary files, thumbnails, error reports, update caches, shader cache, memory dumps and the Recycle Bin. Only what you tick is deleted.
- **Windows Disk Cleanup.** A button opens the standard window, where you choose yourself.
- **Old update files.** Removes versions Windows has already replaced. Installed updates can still be uninstalled.

## 2026.12.11: repair and details

### Help when something stops working

- **“Troubleshooting” section.** Pick one of 22 problems, such as “Notifications do not arrive”, and see which active tweaks may have caused it. Undo them one by one or all together.
- **Windows Update repair.** First shows what is wrong, then turns the update services on, removes update blocks and clears the update cache. Network settings are not touched.
- **Interrupted work.** If the PC was turned off halfway, ApexTune says so at the next start and offers to undo the changes.
- **Removed apps are back.** If removed built-in apps are installed again, for example after a Windows update, you will see it on “Home”.

### See everything before you agree

- **Tweak details.** The “ⓘ” on each card shows exactly what the tweak changes: the value now, the new or the old one, and whether a restart is needed.
- **`.reg` preview.** Before the import you see what each file will add, change and delete.
- **Check before applying.** A warning about low disk space, a pending Windows restart or running on battery.
- **Visible progress in “After install”.** Each step shows its state, elapsed time and download size.
- **More tests before every release.** GitHub applies all safe tweaks twice, cuts the work off halfway, cancels it and checks that every value returns to the start.

## 2026.12.10: a steady interface

- **Pages stay put.** Every page opens where you left it. Ticking items, applying, searching and closing the search no longer throw the list back to the top.
- **Nothing moves under the cursor.** Buttons turn gray instead of disappearing, the bottom bar is always in place, and messages on “Home” appear below the tiles.
- **“Home” shows more.** The last change with a way into the history, and whether a restart is needed and why.
- **One look.** The same colors, text sizes and corners in every window.
- **Short transitions.** If animations are turned off in Windows, ApexTune does not use them either.

## 2026.12.9: undo and import

### Undo and import

- **Change history.** “Settings” → “Change history” keeps every run as a separate line. For each item you see what was there before, what is there now and what it will be after the undo. Looking changes nothing.
- **Three ways to undo.** Single items, one run, or everything back to a chosen date.
- **Your own changes are safe.** If you changed a value after ApexTune, it is marked and skipped unless you tick it.
- **Checked result.** After the undo every value is read again: restored, skipped, failed or waiting for a restart.
- **Preview when importing.** A settings backup or a profile first shows what will be added, what may stop working, what is already applied and what the file does not have. Turning off what is not in the file is a separate tick, off by default.
- **A handier “What will change” window.** Items are grouped: cannot be undone, may affect how things work, no known side effects. You can untick any item right there.

### Fixed

- Undoing one backup said “Done” even when something was not restored, and it was easy to think that newer changes were undone too.
- After an undo, the next “Apply” could list unrelated items as ones to restore.
- Services that were running before ApexTune start again after the undo.
- Undone entries stay in the history instead of being erased.

Backups from earlier versions still work. For them ApexTune cannot tell whether you changed something later.

## 2026.12.8: English and new tweaks

- **English interface.** The globe button in the menu switches between English and Ukrainian, and the choice is remembered. Everything is translated: tweaks, warnings, dialogs, logs and reports.
- **Eight optional tweaks.** Data collection tasks (CEIP, Compatibility Appraiser), inking and typing samples, online speech recognition, Microsoft account settings sync, window transparency, taskbar icons on the left, search on the taskbar, no Task view button.
- **Orange warnings.** Tick a tweak that breaks something, and you see at once what will stop working.
- **A clear window before applying.** For each tweak it says in plain words what will change and what may stop working. Registry paths and task names are now only in the log.
- **“No effect in your Windows”.** A mark on tweaks that do nothing in your edition, such as Home or LTSC.
- **Quicker undo.** “Undo these changes” right after applying, and “Undo section” for everything changed in one section.
- **Back and forward** between sections with mouse buttons 4 and 5 or Alt+← and Alt+→.
- The menu shows how many tweaks are applied in each section, for example 26/27.
- Collapsed blocks in “Settings” show the number of backups, runs and your version of Windows.
- Get Help is no longer ticked for removal by default: Windows troubleshooters need it.
- GitHub now tests the program in both languages before every release.

## Install

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Or download `ApexTune.zip`, unpack it and run `Start.bat`.

---

# Українською

Усе нове після 2026.12.7, попереднього релізу на GitHub: версії від 2026.12.8 до 2026.12.15.

## 2026.12.15: новий вигляд, перевірений результат і точка відновлення

### Новий вигляд

- **Головна зі шкалою.** Вона показує, яка частина базового набору вже діє. Навколо розділи зі смугами, остання зміна, ваш ПК, диски й швидкі дії. Меню тепер унизу.
- **Панель підказок.** Наведіть на твік або натисніть його, і панель праворуч розкаже, що він робить, кому потрібен, що перестане працювати й чи можна його повернути. Там само вибирають варіант.
- **Легше вибирати.** Картки йдуть у два стовпці. «Вибрати групу» позначає всю групу, а Shift із натисканням позначає все між двома картками. Панель завжди показує, скільки вибрано і в яких розділах.
- **Вікно виконання.** Список пунктів із часом кожного, скільки триває поточний пункт, коли Windows відповіла востаннє і скільки минуло всього. Після 30 секунд тиші вікно пояснить, що крок ще виконується.
- **Консоль.** «Показати консоль» відкриває повний журнал із часом кожного рядка. Його можна скопіювати, і він доступний після завершення.
- **Роботу можна згорнути.** Вікно стає зеленою кнопкою вгорі. Тим часом можна гортати сторінки й читати підказки.

### Кожну зміну перевірено

- **«Виконано» означає, що справді спрацювало.** Після кожного твіка ApexTune перечитує налаштування й зважає на коди помилок засобів Windows. Якщо зміна не збереглася, ви побачите «Виконано із зауваженнями» і причину.
- **«Змінено, запрацює після перезавантаження».** Окрема група для змін, які Windows покаже лише після перезавантаження.
- **«Не вдалося перевірити».** Якщо Windows не відповідає, ApexTune так і каже, а не вважає твік вимкненим. Фільтр показує всі такі пункти.
- **«На цьому ПК не діє».** Мітка з причиною, наприклад коли для твіка замало пам'яті. Такі пункти не входять у лічильники, і «Вибрати все» їх пропускає.

### Точка відновлення

- **Щоразу вирішуєте ви.** Точка відновлення більше не твік. Після вікна «Що зміниться» ApexTune радить створити точку й запитує: «Так» чи «Ні».
- **Завжди перед змінами.** Якщо «Так», спершу створюється точка. Якщо не вийшло, ApexTune запитає, чи продовжити без неї.
- **Без сторонніх слідів.** Обмеження Windows на частоту створення точок потім повертається.
- **Хрестик у вікнах.** «Що зміниться» та інші вікна з повідомленнями ApexTune тепер мають хрестик у кутку. Він діє як «Скасувати»: нічого не застосовується.

### Зрозуміле очікування

- **Зрозуміле скасування.** «Зупиню після цього кроку. Не вимикайте ПК».
- **Повільні перевірки не гальмують вікно.** Перевірка драйверів, стан Windows Update, автозавантаження й відомості про ПК завантажуються у фоні з написом «Перевіряю…».
- **Коротша підготовка.** Перед застосуванням ApexTune заново перевіряє лише вибрані твіки, а не всі. Історію змін і відомості про ПК теж не читає повторно.

### Виправлено

- Пакети Visual C++ від 2008 до 2015+ відкривали власні вікна у «Після інсталяції». Тепер усі 12 встановлюються тихо.
- Кожну запасну копію перевірено окремо, і ApexTune називає ті, що не збереглися.
- Встановлення драйверів показує справжній результат: встановлено, потрібне перезавантаження, нічого нового або помилка.

## 2026.12.14: швидкість і порядок

### Швидший запуск

- **Вікно раніше відкривається і раніше готове до роботи.** ApexTune більше не компілює допоміжний код під час кожного запуску, читає реєстр напряму, а повільні перевірки Windows виконує у фоні.
- **Англійська без затримки.** Перекладені файли зберігаються в `Data\Cache` і створюються заново, лише коли змінюється програма.
- **Час запуску в перевірці GitHub.** Кожна нова версія запускається поруч із попереднім релізом, результат є в підсумку перевірки.

### Легше знайти потрібне

- **Пошук по всій програмі.** Крім твіків, він знаходить сторінки, інструменти, проблеми з розділу «Щось не працює?», налаштування та програми з каталогу. Натисніть на результат, щоб відкрити його.
- **Переходи в довгих розділах.** Рядок кнопок під заголовком веде одразу до потрібної групи, зокрема до UAC.
- **Очищення окремо.** В «Інструментах» тепер три вкладки: «Очищення», «Диски», «Ремонт і твіки».
- **Безпечніше «Вибрати все».** Кнопка пропускає пункти з міткою «Обережно» і все, що не можна відкотити. Позначити їх самостійно й далі можна.

## 2026.12.13: Edge, Windows AI і дрібні зручності

### Видалення Microsoft Edge

- **Зникає лише браузер.** WebView2 лишається завжди, бо він потрібен іншим програмам.
- **Дані вибираєте окремо.** Закладки, паролі та історія видаляються, лише якщо поставити галочку «Видалити й дані Edge». Спочатку її знято, і без неї дані лишаються на диску.
- **Можна повернути.** Кнопка «Повернути Edge» на картці встановлює його знову. Видалені дані не повернуться.
- **Чесний результат.** Якщо Windows не дала видалити Edge, ApexTune так і скаже й не чіпатиме даних. Оновлення Windows може встановити Edge знову, ApexTune про це повідомить.

### Windows AI та Microsoft Defender

- **Видалити пакет Windows AI (CoreAI).** Обережно: повернути його через ApexTune не можна.
- **Сховати сторінку «Компоненти ШІ»** у «Параметрах» Windows.
- **Не надсилати зразки файлів до Microsoft.** За бажанням.
- **Вимкнути хмарний захист.** Обережно: Defender гірше розпізнаватиме нові віруси. «Захист від підробки» може не дозволити цю зміну. ApexTune його не обходить: перевіряє результат і каже, якщо нічого не змінилося. Сам Defender не вимикається ніколи.

### Дрібні зручності

- Музика та ігри не стихають під час дзвінків.
- Windows більше не просить «завершити налаштування пристрою».
- Windows не архівує програми, які ви рідко відкриваєте.
- «Галерею» можна прибрати з Провідника.
- Синій екран показує більше подробиць про помилку.

## 2026.12.12: коротше меню й очищення диска

### Коротше меню й зрозуміліші картки

- **Менше розділів.** «Ігри» та «Швидкодія» тепер один розділ. «Автозавантаження» стало вкладкою у «Програмах», а «Диски» вкладкою в «Інструментах».
- **Шестерня та мова вгорі.** Налаштування й зміна мови стоять поруч.
- **Ваш ПК на «Головній».** Процесор, відеокарта, пам'ять, системний диск і версія Windows на одній картці.
- **Мітки на твіках.** Одразу видно, що потребує перезавантаження, що не відкочується і що з'явилося нового. Один короткий рядок пояснює, кому це потрібно.
- **Фільтр.** За ризиком, за перезавантаженням, лише нові або без уже застосованих.
- **Список замість одного варіанта.** Пошук на панелі завдань, що відкриває Провідник і на скільки відкласти великі оновлення.
- **Темна тема Windows.** Новий твік «За бажанням» у «Системі».

### Очищення диска

- **Категорії з розміром.** Тимчасові файли, ескізи, звіти про помилки, кеші оновлень, кеш шейдерів, знімки пам'яті та Кошик. Видаляється лише позначене.
- **«Очищення диска» Windows.** Кнопка відкриває стандартне вікно, де ви вибираєте самі.
- **Старі файли оновлень.** Прибирає версії, які Windows уже замінила. Встановлені оновлення й далі можна видалити.

## 2026.12.11: ремонт і подробиці

### Допомога, коли щось перестало працювати

- **Розділ «Щось не працює?».** Виберіть одну з 22 проблем, наприклад «Не приходять сповіщення», і побачите, які твіки могли її спричинити. Повернути їх можна по одному або всі разом.
- **Ремонт Windows Update.** Спершу показує, що не так, а потім вмикає служби оновлення, прибирає заборони й очищає кеш оновлень. Мережевих налаштувань не чіпає.
- **Перервана робота.** Якщо ПК вимкнувся на півдорозі, ApexTune скаже про це під час наступного запуску й запропонує повернути зміни.
- **Видалені програми повернулися.** Якщо видалені вбудовані програми знову з'явилися, наприклад після оновлення Windows, ви побачите це на «Головній».

### Усе видно до вашої згоди

- **Подробиці твіку.** Значок «ⓘ» на кожній картці показує, що саме змінює твік: значення зараз, нове або попереднє, і чи потрібне перезавантаження.
- **Перегляд `.reg`.** Перед імпортом видно, що кожен файл додасть, змінить і видалить.
- **Перевірка перед застосуванням.** Попередження, якщо мало місця, Windows чекає на перезавантаження або ПК працює від батареї.
- **Видимий хід у «Після інсталяції».** Кожен крок показує свій стан, час і розмір завантаженого.
- **Більше перевірок перед кожним релізом.** GitHub двічі застосовує всі безпечні твіки, обриває роботу на півдорозі, скасовує її й перевіряє, що кожне значення повернулося до початкового.

## 2026.12.10: стабільний інтерфейс

- **Сторінки не стрибають.** Кожна відкривається на тому місці, де ви її залишили. Позначки, застосування, пошук і вихід із нього більше не кидають список на початок.
- **Нічого не рухається під курсором.** Кнопки сіріють, а не зникають, нижня панель завжди на місці, а повідомлення на «Головній» з'являються під плитками.
- **«Головна» показує більше.** Остання зміна з переходом до історії, а також чи потрібне перезавантаження й чому.
- **Єдиний вигляд.** Однакові кольори, розміри тексту та скруглення в усіх вікнах.
- **Короткі плавні переходи.** Якщо анімацію вимкнено у Windows, ApexTune теж її не використовує.

## 2026.12.9: відкат та імпорт

### Відкат та імпорт

- **Історія змін.** «Налаштування» → «Історія змін»: кожен запуск записано окремим рядком. Для кожного пункту видно, що було, що є зараз і що стане після відкату. Перегляд нічого не змінює.
- **Три способи відкату.** Окремі пункти, один запуск або все до вибраної дати.
- **Ваші зміни в безпеці.** Якщо ви змінили значення після ApexTune, воно позначене й пропускається, доки ви не поставите галочку.
- **Перевірений результат.** Після відкату кожне значення перечитується: повернено, пропущено, не вдалося або потрібне перезавантаження.
- **Перегляд під час імпорту.** Копія налаштувань або профіль спершу показує, що додасться, що може перестати працювати, що вже діє і чого немає у файлі. Вимкнення того, чого немає у файлі, вмикається окремою галочкою й типово вимкнене.
- **Зручніше вікно «Що зміниться».** Пункти поділено на групи: не можна повернути, може вплинути на роботу, без відомих побічних наслідків. Будь-який пункт можна зняти просто там.

### Виправлено

- Повний відкат писав «Готово», навіть коли щось не повернулося, і здавалося, що скасовано й новіші зміни.
- Після відкату наступне «Застосувати» могло показати сторонні пункти як такі, що буде повернено.
- Служби, які працювали до ApexTune, після відкату запускаються знову.
- Скасовані записи лишаються в історії, а не стираються.

Копії попередніх версій працюють і далі. Для них ApexTune не може визначити, чи змінювали ви щось пізніше.

## 2026.12.8: англійська мова й нові твіки

- **Англійська мова.** Кнопка з глобусом у меню перемикає українську та англійську, вибір запам'ятовується. Перекладено все: твіки, попередження, вікна, журнали та звіти.
- **Вісім твіків за бажанням.** Завдання збору даних (CEIP, Compatibility Appraiser), зразки рукописного введення й набору, онлайн-розпізнавання мовлення, синхронізація з обліковим записом Microsoft, прозорість вікон, значки панелі завдань ліворуч, пошук на панелі завдань, без кнопки «Подання завдань».
- **Помаранчеві попередження.** Позначаєте твік, який щось вимикає, і одразу бачите, що перестане працювати.
- **Зрозуміле вікно перед застосуванням.** Для кожного твіка простими словами написано, що зміниться та що може перестати працювати. Шляхи реєстру й назви завдань тепер лише в журналі.
- **«Не діє у вашій Windows».** Мітка на твіках, які нічого не змінять у вашому виданні, наприклад Home чи LTSC.
- **Швидший відкат.** «Відкотити ці зміни» одразу після застосування та «Відкотити розділ» для всього, що змінено в одному розділі.
- **Назад і вперед** між розділами бічними кнопками миші 4 і 5 або Alt+← та Alt+→.
- У меню видно, скільки твіків застосовано в кожному розділі, наприклад 26/27.
- Згорнуті блоки в «Налаштуваннях» показують кількість копій, запусків і вашу версію Windows.
- «Технічна підтримка» більше не позначена для видалення: вона потрібна засобам усунення неполадок Windows.
- Перед кожним релізом GitHub перевіряє програму обома мовами.

## Встановлення

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Або завантажте `ApexTune.zip`, розпакуйте та запустіть `Start.bat`.
