# ApexTune

<sub>by GeHi</sub>

**English** · [Українська](#українською)

A windowed program for tuning Windows 11: tweaks for games, performance and privacy, startup control, installing and uninstalling programs, and undo. Written in PowerShell, it installs nothing into the system. The interface is in English and Ukrainian.

## Quick start

In PowerShell (internet required):

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

The command downloads the latest release, checks its SHA-256, unpacks it to `C:\ApexTune` and starts it. Backups, logs and the `Setup` folder are kept.

Or download `ApexTune.zip` from the [releases page](https://github.com/GeHixgod/ApexTune/releases/latest), unpack it and run `Start.bat`.

## Language

The globe button at the top right, next to the gear, switches between English and Ukrainian. The choice is remembered. On the first start ApexTune opens in Ukrainian on Ukrainian Windows and in English everywhere else. Undo entries, backups and profiles work the same in both languages.

## Updating

When a new version is out, the “Home” page shows “Update to …”. ApexTune downloads the archive from GitHub, checks its SHA-256, replaces its own files and opens again. The `Data` and `Setup` folders are not changed. If the replacement fails, the previous version is restored. If the power goes off in the middle, run `Start.bat`: it brings the previous version back by itself. The same happens if the new version does not open.

## Sections

| Section | What is there |
|---|---|
| Home | A dial with the basic set, how much is applied in each section, the last change, whether a restart is needed, your PC, drives, quick actions and what needs attention |
| Games and speed, System, Privacy | Tweaks. The mark next to each one says “Recommended”, “Optional” or “Careful”, and one line says who needs it |
| Tools | “Cleanup”: disk cleanup. “Drives”: drive health and what takes up space, view only. “Repair and tweaks”: Windows check, PC report, drive tweaks. “After install”: drivers, DirectX and Visual C++ on a fresh Windows, driver backup |
| Programs | “Catalog” installs and updates; “Installed” removes one or several programs, Microsoft Store apps included, and looks for leftovers; “Startup” shows programs and scheduled tasks that start with Windows, with a switch for each entry |
| Problems | Pick what stopped working and see which active tweaks may have caused it; Windows Update repair; system file check |
| Settings (the gear at the top right) | Change history and undo, backups, logs, PC information, “Report a problem” |

Mouse buttons 4 and 5, or Alt+← and Alt+→, move back and forward between sections. Every page opens where you left it.

## Finding what you need

- Search (Ctrl+F) looks through the whole program: tweaks, pages, tools, problems, settings and the program catalog. Press a result to open it.
- In long sections a row of buttons under the title jumps to a group, for example “UAC” in “System”.
- Point at a tweak or click it: the panel on the right says what it does, who needs it, what will stop working and whether it can be undone.
- “Select group” ticks a whole group, and Shift+click ticks everything between two cards. Both leave out the same items as “Select all”.
- “Select all” ticks everything in the section except items marked “Careful” and those that cannot be undone.
- Labels on a card say in advance: “Restart”, “Cannot be undone”, “Partly undoable”, “New”.
- The “Filter” button leaves only some of the tweaks: by risk, by restart, only new ones or without those already applied.
- Where Windows allows one option out of several, you choose it in the panel on the right. For example, search on the taskbar can be hidden, an icon, an icon with a label or a box.

## Disk cleanup

- “Tools” → “Cleanup” shows how much each category takes: temporary files, thumbnails, error reports, update caches, shader cache, memory dumps, the Recycle Bin. Only what you tick is deleted. The Recycle Bin is not ticked at first.
- “Open” starts the standard Windows Disk Cleanup, where you choose yourself, for example the previous version of Windows.
- “Old update files” removes versions of system files that Windows has already replaced. ApexTune does not use `/ResetBase`, so installed updates can still be uninstalled.

## Edge, Windows AI and Defender

- “Remove Microsoft Edge” removes only the browser. WebView2 always stays. Bookmarks, passwords and history are deleted only with a separate tick, which is off by default. “Bring Edge back” on the same card installs it again.
- The CoreAI package cannot be brought back with ApexTune. If you only want the AI features off, use the other items in the same group.
- Sending file samples and cloud protection are two separate items. If Tamper Protection refuses a change, ApexTune says so and does not bypass it. Defender itself is never turned off.

## Before you apply

- The program changes system settings. Before applying, it says in plain words what will change and what may stop working, then recommends a restore point and asks whether to create it. The point is made before the changes. Exact registry paths, services and tasks are written to the log.
- “What exactly it changes in Windows” in the panel on the right shows every detail: each value now and after applying, or before ApexTune if it is already applied, and whether a restart is needed.
- ApexTune warns you before applying if the system drive is almost full, Windows is waiting for a restart, or the PC runs on battery.
- If something will stop working because of a tweak, the panel on the right says so in orange before you tick it, and the “What will change” window repeats it.
- Tweaks that do nothing in your edition of Windows are marked “No effect in your Windows”.
- ApexTune opens with the state from last time and checks Windows in the background. If you press “Apply” before that, it checks the items you selected first. “Checked at …” with the “Check again” button is on “Home”.
- After each tweak ApexTune reads the result again. If the change was not kept, you see “Done with remarks” and the reason.
- “Could not check” means Windows did not answer, so the current state is unknown. “No effect on this PC” means the tweak would change nothing here, and says why.
- These cannot be undone: removing built-in apps, OneDrive, the CoreAI package and Edge data, cleaning files.
- “For your PC” in the panel on the right and in “What will change” is about this very computer. For example, not to turn Game Bar off on a Ryzen with two chiplets and 3D V-Cache, or remote desktop while you are connected through it. “Select all” skips such items.
- Temp cleanup does not touch files created or changed within the last day.
- If another account gave the administrator rights, ApexTune warns you: appearance, privacy and startup settings would apply to that profile, not yours.
- If some settings were reset by a Windows update, ApexTune shows them at startup and offers to restore them.
- If apps you removed with ApexTune are installed again, for example after a Windows update, “Home” tells you and offers to remove them.

## While the work is running

- The run window shows the list of items with their time, how long the current item takes, when Windows last replied and the total time.
- “Show console” opens the full log with the time of every line; “Copy” copies it. Both stay available after the work ends.
- “Minimize” turns the window into a green button at the top. You can look through the pages meanwhile, but the selection cannot change. The summary appears by itself.
- The bar keeps moving while one long item is running. ApexTune remembers on your PC how long each item took and shows roughly how long is left from the next run on.
- The taskbar icon shows the progress and turns red on an error. If you are in another window, the icon blinks when the work ends.
- “Stop” finishes the current step first, so nothing is left half done.
- If the window closed because of an error, the work goes on. Open ApexTune again: it shows the progress of that work and does not start another one over it.

## Undo

- “Undo these changes” in the summary, right after applying.
- “Undo section” marks everything ApexTune changed in the open section; nothing happens until you confirm.
- “Settings” → “Change history” keeps every run as a separate line. For each item it shows what was there before, what is there now and what it will be after the undo. You can restore single items, one run, or everything back to a chosen date.
- `.reg` files imported in “After install” are in the history too: ApexTune writes down the old values before the import. Lines it did not recognize cannot be undone, and it says how many there are.
- If you changed a value yourself after ApexTune, it is marked and skipped unless you tick it.
- After the undo ApexTune reads every value again and tells you what was restored, skipped or failed. The run stays in the history, marked as undone.
- If the work was cut off, for example by a power cut, ApexTune says so at the next start and offers to look through the changes and undo them.

## Before / after

The “Before / after” tile on “Home” compares the Windows start time, used memory and the number of processes before your first tweaks and now. Windows itself measures the start time and keeps it in its log, so the result appears after a restart or two. ApexTune remembers memory and processes before the first time tweaks are applied; “Start the comparison again” remembers the current state. These numbers also depend on open programs, so compare them about the same time after signing in.

## Moving settings between PCs

Import a settings backup in “Settings” or load a profile in any tweak section. A window opens first: what will be added, what may stop working, what is already applied and what the file does not have. Turning off what is not in the file is a separate tick, off by default.

## Uninstalling programs and leftovers

1. The program's own uninstaller runs first. If you cancel it, ApexTune touches nothing.
2. Then ApexTune looks for leftovers: folders with the exact name of the program, shortcuts and startup entries that lead to deleted files, and its registry keys.
3. You see the list and decide. Folders with settings and data are not ticked at first: they may hold game saves and profiles.
4. Folders and shortcuts go to the Recycle Bin. Very large folders that do not fit there are deleted by Windows right away. Copies of registry keys are in `Data\Backups\Uninstall_…`.

ApexTune skips system and shared folders, folders of other installed programs, and programs that have a second version on the PC. So some leftovers may remain: that is better than deleting too much.

Microsoft Store apps are removed by Windows itself together with their data, so ApexTune does not look for their leftovers.

## Driver backup before reinstalling Windows

1. In “Tools” → “After install” press “Save drivers…” and choose a USB stick or another drive. The system drive is usually wiped during a reinstall.
2. An `ApexTune` folder appears on the chosen drive: the drivers, the program itself and your files from `Setup`.
3. On the new Windows run `Start.bat` from there and press “Restore drivers” in the same section. No internet is needed. Windows installs only what fits the devices of this PC.

## The Setup folder

It is not in the archive. ApexTune creates `Setup` with all its subfolders when you press “Start the check” or “Create folders for drivers” in “After install”. The “Folder” button next to each step opens the right one: `2_LAN` for the network, `3_Chipset` for the chipset, `4_GPU` for the graphics card. `Setup\1_Reg` gets `Disable automatic driver installation.reg`, which turns off driver installation through Windows Update. It is imported only if you run that step and agree. Before the import ApexTune shows what every `.reg` file in the folder will add, change and delete, because `.reg` files cannot be undone.

While the steps run, each card shows its state, the elapsed time and the progress of downloads.

## DirectX and Visual C++

Missing packages are downloaded from official Microsoft servers, and their digital signature is checked before they start. You can put your own installers into `Setup`: they take priority.

## If something does not work

Open “Problems” and pick the problem. ApexTune shows which active tweaks may have caused it and offers to undo them, one by one or all together.

“Windows Update repair” first shows what is wrong. After your consent it turns the update services on, removes update blocks and clears the update cache. It does not touch network settings. The list of installed updates in Windows Settings becomes empty, but the updates themselves stay.

“Settings” → “Report a problem…” collects logs, versions and the processor and graphics card names into one archive. The program removes user names, the PC name, email and network addresses. It sends nothing itself: look through the archive and attach it to an [issue](https://github.com/GeHixgod/ApexTune/issues/new).

## Files

- `ApexTune.ps1`, `Start.bat`, `App`: the program itself, the same as in `ApexTune.zip`.
- `App\Lang`: translations, one file per language.
- `Data`: created while you work, holds backups, logs, reports, the last state, how long items took and ready translations (`Cache`). Old logs and automatic backups are removed by a button in “Settings”; undo entries stay.
- `Setup`: your drivers, installers and `.reg` files.
- `get.ps1`: quick start. `Release.ps1`, `RELEASE.md` and `.github`: publishing releases.

---

# Українською

[English](#apextune) · **Українська**

Програма з графічним вікном для налаштування Windows 11: твіки для ігор, швидкодії та приватності, автозавантаження, встановлення й видалення програм, відкат змін. Написана на PowerShell, нічого не встановлює в систему. Інтерфейс українською та англійською.

## Запуск

У PowerShell (потрібен інтернет):

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Команда завантажує останній реліз, перевіряє його SHA-256, розпаковує в `C:\ApexTune` і запускає. Резервні копії, журнали та папка `Setup` зберігаються.

Або завантажте `ApexTune.zip` зі [сторінки релізів](https://github.com/GeHixgod/ApexTune/releases/latest), розпакуйте та запустіть `Start.bat`.

## Мова

Кнопка з глобусом угорі праворуч, поруч із шестернею, перемикає українську та англійську. Вибір запам'ятовується. Під час першого запуску ApexTune відкривається українською в українській Windows і англійською в решті. Відкат, копії та профілі працюють однаково обома мовами.

## Оновлення

Коли виходить нова версія, на сторінці «Головна» з'являється рядок «Оновити до …». ApexTune завантажує архів із GitHub, звіряє його SHA-256, замінює свої файли й відкривається знову. Папки `Data` і `Setup` не змінюються. Якщо заміна не вдалася, повертається попередня версія. Якщо посеред заміни зникне світло, запустіть `Start.bat`: він сам поверне попередню версію. Так само буде, якщо нова версія не відкриється.

## Розділи

| Розділ | Що там |
|---|---|
| Головна | Шкала базового набору, скільки застосовано в кожному розділі, остання зміна, чи потрібне перезавантаження, ваш ПК, диски, швидкі дії та на що звернути увагу |
| Ігри та швидкодія, Система, Приватність | Твіки. Позначка біля кожного підказує: «Радимо», «За бажанням» або «Обережно», а один рядок пояснює, кому це потрібно |
| Інструменти | «Очищення»: очищення диска. «Диски»: стан дисків і що займає на них місце, лише перегляд. «Ремонт і твіки»: перевірка Windows, звіт про ПК, твіки для дисків. «Після інсталяції»: драйвери, DirectX і Visual C++ на щойно встановленій Windows, копія драйверів |
| Програми | «Каталог» встановлює та оновлює; «Встановлені» видаляє одну або кілька програм, зокрема з Microsoft Store, і шукає залишки; «Автозавантаження» показує програми та завдання Планувальника, що запускаються разом із Windows, з перемикачем для кожного запису |
| Проблеми | Виберіть, що перестало працювати, і побачите, які твіки могли це спричинити; ремонт Windows Update; перевірка системних файлів |
| Налаштування (шестерня вгорі праворуч) | Історія змін і відкат, резервні копії, журнали, відомості про ПК, «Повідомити про помилку» |

Бічні кнопки миші 4 і 5 або Alt+← і Alt+→ повертають до попереднього розділу й назад. Кожна сторінка відкривається на тому місці, де ви її залишили.

## Як знайти потрібне

- Пошук (Ctrl+F) працює по всій програмі: твіки, сторінки, інструменти, проблеми, налаштування та каталог програм. Натисніть на результат, щоб відкрити його.
- У довгих розділах рядок кнопок під заголовком веде до потрібної групи, наприклад до «UAC» у «Системі».
- Наведіть на твік або натисніть його: панель праворуч розкаже, що він робить, кому потрібен, що перестане працювати й чи можна його повернути.
- «Вибрати групу» позначає всю групу, а Shift із натисканням позначає все між двома картками. Обидва пропускають ті самі пункти, що й «Вибрати все».
- «Вибрати все» позначає весь розділ, крім пунктів із міткою «Обережно» і тих, що не можна відкотити.
- Мітки на картці попереджають заздалегідь: «Перезавантаження», «Не відкочується», «Відкочується частково», «Нове».
- Кнопка «Фільтр» лишає тільки частину твіків: за ризиком, за перезавантаженням, лише нові або без уже застосованих.
- Там, де у Windows діє один варіант із кількох, його вибирають у панелі праворуч. Наприклад, пошук на панелі завдань можна сховати, лишити значком, значком із написом або рядком.

## Очищення диска

- «Інструменти» → «Очищення» показує, скільки займає кожна категорія: тимчасові файли, ескізи, звіти про помилки, кеші оновлень, кеш шейдерів, знімки пам'яті, Кошик. Видаляється лише те, що ви позначили. Кошик спершу не позначений.
- «Відкрити» запускає стандартне «Очищення диска» Windows, де ви вибираєте самі, наприклад попередню версію Windows.
- «Старі файли оновлень» прибирає версії системних файлів, які Windows уже замінила новішими. ApexTune не вмикає `/ResetBase`, тому встановлені оновлення й далі можна видалити.

## Edge, Windows AI та Defender

- «Видалити Microsoft Edge» прибирає лише браузер. WebView2 лишається завжди. Закладки, паролі та історія видаляються лише за окремою галочкою, яку спочатку знято. Кнопка «Повернути Edge» на цій самій картці встановлює його знову.
- Пакет CoreAI повернути через ApexTune не можна. Якщо досить вимкнути функції ШІ, скористайтеся іншими пунктами цієї групи.
- Надсилання зразків файлів і хмарний захист це два окремі пункти. Якщо зміну не дозволяє «Захист від підробки», ApexTune так і скаже й не обходитиме його. Сам Defender не вимикається ніколи.

## Перед тим як застосовувати

- Програма змінює системні налаштування. Перед застосуванням вона простими словами показує, що зміниться та що може перестати працювати, а потім радить створити точку відновлення й запитує, чи робити це. Точка створюється перед змінами. Точні шляхи реєстру, служби й завдання записуються в журнал.
- Кнопка «Що саме змінює у Windows» у панелі праворуч показує все докладно: кожне значення зараз і після застосування, а якщо твік уже діє, то й до ApexTune, і чи потрібне перезавантаження.
- Перед застосуванням ApexTune попередить, якщо на системному диску мало місця, Windows чекає на перезавантаження або ПК працює від батареї.
- Якщо через твік щось перестане працювати, панель праворуч скаже про це помаранчевим ще до вибору, а вікно «Що зміниться» повторить.
- Твіки, які нічого не змінять у вашому виданні Windows, мають мітку «Не діє у вашій Windows».
- ApexTune відкривається зі станом минулого разу й перевіряє Windows у фоні. Якщо натиснути «Застосувати» раніше, спершу перевіряться вибрані пункти. «Перевірено о …» з кнопкою «Перевірити ще раз» є на «Головній».
- Після кожного твіка ApexTune перечитує результат. Якщо зміна не збереглася, ви побачите «Виконано із зауваженнями» і причину.
- «Не вдалося перевірити» означає, що Windows не відповіла й теперішній стан невідомий. «На цьому ПК не діє» означає, що твік тут нічого не змінить, і пояснює чому.
- Не можна відкотити: видалення вбудованих програм, OneDrive, пакета CoreAI й даних Edge, очищення файлів.
- «Саме для вашого ПК» у панелі праворуч і у вікні «Що зміниться» стосується саме цього комп'ютера. Наприклад, не вимикати Game Bar на Ryzen із двома чиплетами та 3D V-Cache або віддалений робочий стіл, доки ви через нього підключені. «Вибрати все» такі пункти пропускає.
- Очищення Temp не чіпає файлів, які створено або змінено за останню добу.
- Якщо права адміністратора дав інший обліковий запис, ApexTune попередить: налаштування вигляду, приватності й автозавантаження стосувалися б його профілю, а не вашого.
- Якщо після оновлення Windows якісь налаштування злетіли, ApexTune покаже їх під час запуску і запропонує повернути.
- Якщо програми, які ви видалили через ApexTune, знову з'явилися, наприклад після оновлення Windows, «Головна» повідомить про це й запропонує їх видалити.

## Поки йде робота

- Вікно виконання показує список пунктів із часом кожного, скільки триває поточний пункт, коли Windows відповіла востаннє і скільки минуло всього.
- «Показати консоль» відкриває повний журнал із часом кожного рядка, «Копіювати» копіює його. Обидві кнопки доступні й після завершення.
- «Згорнути» перетворює вікно на зелену кнопку вгорі. Тим часом можна гортати сторінки, але не змінювати вибір. Підсумок з'явиться сам.
- Шкала рухається й тоді, коли виконується один довгий пункт. ApexTune запам'ятовує на вашому ПК, скільки тривав кожен пункт, і з наступного разу показує, скільки приблизно лишилося.
- Значок на панелі завдань показує хід роботи, а після помилки червоніє. Якщо ви в іншому вікні, він блимне, коли робота скінчиться.
- «Зупинити» спершу завершує поточний крок, тому нічого не лишається зробленим наполовину.
- Якщо вікно закрилося через збій, робота триває. Відкрийте ApexTune знову: він покаже хід цієї роботи й не почне іншу поверх неї.

## Відкат

- «Відкотити ці зміни» в підсумку, одразу після застосування.
- «Відкотити розділ» позначає все, що ApexTune змінив у відкритому розділі; без вашого підтвердження нічого не станеться.
- «Налаштування» → «Історія змін»: кожен запуск записано окремим рядком. Для кожного пункту видно, що було, що є зараз і що стане після відкату. Можна повернути окремі пункти, один запуск або все до вибраної дати.
- Файли `.reg`, імпортовані в «Після інсталяції», теж є в історії: ApexTune записує попередні значення ще до імпорту. Рядки, яких він не розпізнав, повернути не можна, і він каже, скільки їх.
- Якщо ви самі змінили значення після ApexTune, воно позначене й пропускається, доки ви не поставите галочку.
- Після відкату ApexTune перечитує кожне значення й показує, що повернено, пропущено або не вдалося. Запис лишається в історії з позначкою «скасовано».
- Якщо робота обірвалася, наприклад через вимкнення світла, ApexTune скаже про це під час наступного запуску й запропонує переглянути та відкотити зміни.

## Було / стало

Плитка «Було / стало» на «Головній» порівнює час запуску Windows, зайняту пам'ять і кількість процесів до перших твіків і зараз. Час запуску міряє сама Windows і записує у свій журнал, тому результат з'являється після одного-двох перезавантажень. Пам'ять і процеси ApexTune запам'ятовує перед першим застосуванням твіків; «Почати порівняння заново» запам'ятовує теперішній стан. Ці числа залежать і від відкритих програм, тож порівнюйте їх приблизно через той самий час після входу.

## Перенесення налаштувань між ПК

Імпортуйте копію в «Налаштуваннях» або завантажте профіль у розділі з твіками. Спершу відкриється вікно: що додасться, що може перестати працювати, що вже діє і чого немає у файлі. Вимкнення того, чого немає у файлі, вмикається окремою галочкою й типово вимкнене.

## Видалення програм і залишки

1. Спершу працює власний деінсталятор програми. Якщо його скасувати, ApexTune нічого не чіпає.
2. Потім ApexTune шукає залишки: папки з точною назвою програми, ярлики й автозавантаження, що ведуть до видалених файлів, та її розділи реєстру.
3. Ви бачите список і вирішуєте самі. Папки з налаштуваннями та даними спочатку не позначені: там можуть бути збереження ігор і профілі.
4. Папки та ярлики потрапляють у Кошик. Дуже великі папки, що в нього не вміщуються, Windows видаляє одразу. Копії ключів реєстру лежать у `Data\Backups\Uninstall_…`.

Системні та спільні папки, папки інших установлених програм і програми, у яких на ПК є друга версія, ApexTune пропускає. Тому частина залишків може лишитися: краще так, ніж видалити зайве.

Програми з Microsoft Store видаляє сама Windows, разом із їхніми даними, тому залишків для них ApexTune не шукає.

## Копія драйверів перед перевстановленням Windows

1. В «Інструментах» → «Після інсталяції» натисніть «Зберегти драйвери…» і виберіть флешку або інший диск. Системний диск під час перевстановлення зазвичай очищають.
2. На вибраному диску з'явиться папка `ApexTune`: драйвери, сама програма та ваші файли з `Setup`.
3. На новій Windows запустіть звідти `Start.bat` і в тому ж розділі натисніть «Повернути драйвери». Інтернет не потрібен. Windows встановить лише те, що підходить пристроям цього ПК.

## Папка Setup

В архіві її немає. ApexTune створює `Setup` з усіма підпапками, коли ви натискаєте «Почати перевірку» або «Створити папки для драйверів» у розділі «Після інсталяції». Поруч із кожним кроком є кнопка «Папка», яка відкриває потрібну: `2_LAN` для мережі, `3_Chipset` для чипсета, `4_GPU` для відеокарти. У `Setup\1_Reg` одразу з'являється `Disable automatic driver installation.reg`, який вимикає встановлення драйверів через Windows Update. Його буде імпортовано, лише якщо ви виконаєте цей крок і погодитеся. Перед імпортом ApexTune показує, що кожен `.reg` із папки додасть, змінить і видалить, бо відкату для `.reg` немає.

Під час роботи на картці кожного кроку видно його стан, час і хід завантаження.

## DirectX і Visual C++

Відсутні пакети завантажуються з офіційних серверів Microsoft, перед запуском перевіряється їхній цифровий підпис. Свої інсталятори можна покласти в папку `Setup`: вони мають пріоритет.

## Якщо щось не працює

Відкрийте розділ «Проблеми» і виберіть проблему. ApexTune покаже, які твіки, що зараз діють, могли її спричинити, і запропонує повернути їх по одному або всі разом.

«Ремонт Windows Update» спершу показує, що не так. Після вашої згоди він вмикає служби оновлення, прибирає заборони й очищає кеш оновлень. Мережевих налаштувань він не чіпає. Список установлених оновлень у «Параметрах» Windows стане порожнім, але самі оновлення лишаться.

«Налаштування» → «Повідомити про помилку…» збирає журнали, версії та назви процесора й відеокарти в один архів. Імена користувачів, назву ПК, пошту й мережеві адреси програма прибирає. Сама вона нічого не надсилає: перегляньте архів і додайте його до [звернення](https://github.com/GeHixgod/ApexTune/issues/new).

## Файли

- `ApexTune.ps1`, `Start.bat`, `App`: сама програма, вона ж лежить в `ApexTune.zip`.
- `App\Lang`: переклади, по одному файлу на мову.
- `Data`: створюється під час роботи, містить копії, журнали, звіти, минулий стан, тривалість пунктів і готові переклади (`Cache`). Старі журнали й автоматичні копії прибирає кнопка в «Налаштуваннях»; записи для відкату лишаються.
- `Setup`: ваші драйвери, інсталятори та `.reg`.
- `get.ps1`: швидкий запуск. `Release.ps1`, `RELEASE.md` і `.github`: випуск релізів.
