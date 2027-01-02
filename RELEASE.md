# ApexTune 2027.1.2

Українською — нижче.

## New

- **Telemetry of installed apps.** “Privacy” has tweaks that stop data from being sent by Firefox, Brave, VS Code, Microsoft Office, the NVIDIA driver and AMD User Experience Program. You only see those for apps that are on your PC, and each can be undone. NVIDIA does not document its settings, so the tweak says that a full result is not guaranteed.
- **A warning after a blue screen.** If Windows crashed within a week after your changes, ApexTune tells you at the next start: when, which error code, and which of the changes could affect drivers. From there you can review and undo them. It also says when the cause is most likely something else. A power cut does not count as a crash.
- **Ready-made sets.** Gaming PC, laptop, slow PC, privacy, and GeHi, the setup the author of ApexTune uses. A set opens in its own window with only the tweaks that will change on your PC, and you apply them from there. Tweaks marked “Careful” and those that cannot be undone start unticked; one button ticks them too, after a warning. What does not suit your PC stays unticked, with the reason.
- **Turn Windows Update off completely.** Forbids automatic updates and turns off the update services. It is marked “Careful”: security updates stop as well, and Microsoft Store apps may not install. It can be undone. If Windows turns updates back on by itself, ApexTune shows “Reset”.
- **Bring back what a Windows update reset.** “Reset” with the number of settings now shows at the top of every page. “Bring all back” applies only them again, with the same options as before.
- **A clearer summary.** If changes need a restart, “Restart now” is right there. Tweaks that were on already are shown as “Already on, nothing to change”.
- **Check one tweak again.** If Windows did not say whether a tweak is on, the panel on the right says why and has a “Check again” button.
- **Backups: apply or look inside.** Choose a backup in “Settings” and apply it right away, or open its tweaks tab by tab. Each tab shows how many tweaks the backup has there and how many would change. Importing a backup and loading a profile use the same window.
- **Nine more optional tweaks:**
  - do not let timers wake the PC;
  - automatic cleanup once a month: Windows itself removes temporary files and anything that has been in the Recycle Bin for over 30 days, but not Downloads or OneDrive files;
  - clipboard history (Win+V);
  - no Windows startup sound;
  - do not let Windows install Razer and Logitech software by itself when you plug in a mouse or keyboard;
  - Brave without Rewards, Wallet, VPN and the Leo AI assistant;
  - battery percentage on the taskbar;
  - no lock screen: straight to sign-in;
  - the classic Windows Photo Viewer in “Open with”.

## Faster

- Clicking a tweak, opening “Installed” and using the window after an undo.
- Drives and junk sizes are checked once a day instead of on every start.
- `Data\Logs\startup.txt` now also shows the full start time.

## Fixed

- **Removing games from Steam and other launchers.** ApexTune showed “Not removed” right after opening Steam, before you could confirm anything there. Now it waits until the launcher removes the game, shows the correct result and then looks for leftovers. If you change your mind in the launcher, press “Stop”. ApexTune stops waiting by itself after 10 minutes.
- The launcher's own folders are never offered as leftovers of a game.
- The buttons in the “Profile” menu are now lined up.

## Install

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Or download `ApexTune.zip`, unpack it and run `Start.bat`.

---

# Українською

## Нове

- **Телеметрія встановлених програм.** У «Приватності» з'явилися твіки, які вимикають надсилання даних у Firefox, Brave, VS Code, Microsoft Office, драйвері NVIDIA та AMD User Experience Program. Видно лише ті, чиї програми є на вашому ПК, і кожен можна повернути. NVIDIA своїх параметрів не описує, тому твік чесно каже, що повного результату не обіцяє.
- **Попередження після синього екрана.** Якщо протягом тижня після ваших змін Windows упала, під час наступного запуску ApexTune скаже про це: коли, з яким кодом і які зі змін могли вплинути на драйвери. Звідти їх можна переглянути й повернути. Якщо причина, найімовірніше, інша, він теж про це скаже. Вимкнення світла збоєм не вважається.
- **Готові набори.** Ігровий ПК, ноутбук, слабкий ПК, приватність і GeHi: налаштування, якими користується автор ApexTune. Набір відкривається в окремому вікні, де видно лише те, що зміниться на вашому ПК, і звідти ж застосовується. Твіки «Обережно» та ті, що не відкочуються, спершу без позначки: одна кнопка позначає і їх після попередження. Те, що вашому ПК не підходить, лишається без позначки, а причину видно поруч.
- **Вимкнути оновлення Windows повністю.** Забороняє автоматичні оновлення й вимикає служби оновлення. Має позначку «Обережно»: оновлення безпеки теж не приходитимуть, а програми з Microsoft Store можуть не встановлюватися. Твік можна повернути. Якщо Windows сама ввімкне оновлення, ApexTune покаже «Скинуто».
- **Повернення того, що скинуло оновлення Windows.** Угорі кожної сторінки тепер видно «Скинуто» з кількістю налаштувань. «Повернути всі» застосовує знову лише їх, з тими самими варіантами, що були.
- **Зрозуміліший підсумок.** Якщо зміни потребують перезавантаження, поруч є «Перезавантажити зараз». Твіки, які вже діяли, показано як «Уже діє, змінювати не треба».
- **Перевірити один твік ще раз.** Якщо Windows не повідомила, чи діє твік, панель праворуч пояснює причину й має кнопку «Перевірити ще раз».
- **Резервні копії: застосувати або переглянути.** Виберіть копію в «Налаштуваннях» і застосуйте її одразу або відкрийте її твіки за вкладками. Біля кожної вкладки видно, скільки там твіків із копії та скільки з них щось змінять. Імпорт копії та завантаження профілю відкривають таке саме вікно.
- **Ще дев'ять твіків за бажанням:**
  - не будити ПК за таймером;
  - автоматичне очищення раз на місяць: сама Windows прибирає тимчасові файли й те, що лежить у Кошику понад 30 днів, але не «Завантаження» і не файли OneDrive;
  - історія буфера обміну (Win+V);
  - без звуку запуску Windows;
  - не дозволяти Windows самій ставити програми Razer і Logitech, коли ви під'єднуєте мишку чи клавіатуру;
  - Brave без Rewards, гаманця, VPN та ШІ-помічника Leo;
  - відсоток заряду батареї на панелі завдань;
  - без екрана блокування: одразу вхід;
  - класичний переглядач фото Windows у меню «Відкрити за допомогою».

## Швидше

- Клік по твіку, відкриття «Встановлених» і робота вікна після відкату.
- Диски й розмір сміття перевіряються раз на добу, а не під час кожного запуску.
- У `Data\Logs\startup.txt` тепер є й повний час запуску.

## Виправлено

- **Видалення ігор зі Steam та інших лаунчерів.** ApexTune показував «Не видалено» одразу після відкриття Steam, ще до того, як ви могли щось там підтвердити. Тепер він чекає, доки лаунчер видалить гру, показує правильний результат і потім шукає залишки. Якщо передумали видаляти в лаунчері, натисніть «Зупинити». Через 10 хвилин ApexTune перестане чекати сам.
- Папки самого лаунчера ніколи не пропонуються як залишки гри.
- Кнопки в меню «Профіль» тепер вирівняні.

## Встановлення

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Або завантажте `ApexTune.zip`, розпакуйте та запустіть `Start.bat`.
