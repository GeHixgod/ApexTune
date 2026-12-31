# ApexTune 2026.12.17

Українською — нижче.

## Safety

- **Safe update.** If the power goes off while ApexTune is updating, `Start.bat` brings the previous version back by itself. The same happens if the new version does not open. This protects updates made from 2026.12.17 and later.
- **One task at a time.** If the window closed because of an error and the work is still running, ApexTune shows its progress after you open it again and does not start another one over it.
- **Undo for your `.reg` files.** Files imported in “After install” now appear in “Change history”, and each one can be undone. The previous values and deleted keys come back. Lines of a file that ApexTune did not recognize cannot be undone, and it tells you how many there are.
- **Warnings for your PC.** ApexTune warns you about items that may do harm on this very computer:
  - Game Bar and the power plan on Ryzen 7900X3D, 7950X3D, 9900X3D and 9950X3D;
  - remote desktop, when you are connected through it;
  - core isolation, when FACEIT or Riot Vanguard is installed;
  - OneDrive, when your folders are in it;
  - SMBv1, when network folders are open through it.

## Before / after

- A new tile on “Home” shows the Windows start time, used memory and the number of processes before the tweaks and now. The start time comes from the log of Windows itself.

## Speed

- Backup copies before applying are made at the same time, not one after another.
- After applying, the window no longer checks again what has just been checked.

## Fixed

- Cleanup no longer stops with an error when a step frees more than 2 GB.

## Program icons

- **Every program in the catalog has its icon.** Added Everything, WizTree, HWiNFO, WinRust, IrfanView, XnView MP and Paint.NET, which showed only a letter.
- **Dark icons are easy to see.** Alacritty and LibreOffice got their color icons. Other almost black icons, such as Zed and Espanso, now lie on a light tile. This also works for your installed programs and startup.

## Install

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Or download `ApexTune.zip`, unpack it and run `Start.bat`.

---

# Українською

## Безпека

- **Безпечне оновлення.** Якщо під час оновлення ApexTune зникне світло, `Start.bat` сам поверне попередню версію. Так само буде, якщо нова версія не відкриється. Захист діє для оновлень, які починаються з 2026.12.17 або новішої.
- **Одна робота за раз.** Якщо вікно закрилося через збій, а робота ще триває, після запуску ApexTune покаже її хід і не почне іншу поверх неї.
- **Відкат ваших `.reg`.** Файли, імпортовані в «Після інсталяції», тепер є в «Історії змін», і кожен можна скасувати. Повертаються попередні значення й видалені розділи. Рядки, яких ApexTune не розпізнав, повернути не можна, і він каже, скільки їх.
- **Попередження для вашого ПК.** ApexTune попереджає про пункти, які можуть зашкодити саме на цьому комп'ютері:
  - Game Bar і план живлення на Ryzen 7900X3D, 7950X3D, 9900X3D і 9950X3D;
  - віддалений робочий стіл, коли ви через нього підключені;
  - ізоляція ядра, коли встановлено FACEIT або Riot Vanguard;
  - OneDrive, коли в ньому лежать ваші папки;
  - SMBv1, коли через нього відкрито мережеві папки.

## Було / стало

- Нова плитка на «Головній» показує час запуску Windows, зайняту пам'ять і кількість процесів до твіків і зараз. Час запуску береться з журналу самої Windows.

## Швидкість

- Резервні копії перед застосуванням робляться одночасно, а не одна за одною.
- Після застосування вікно більше не перевіряє вдруге те, що щойно перевірено.

## Виправлено

- Очищення більше не завершується помилкою, коли один крок звільняє понад 2 ГБ.

## Іконки програм

- **Кожна програма в каталозі має іконку.** Додано Everything, WizTree, HWiNFO, WinRust, IrfanView, XnView MP і Paint.NET: раніше там була лише літера.
- **Темні іконки добре видно.** Alacritty та LibreOffice отримали кольорові іконки. Інші майже чорні іконки, як-от Zed і Espanso, тепер лежать на світлій підкладці. Це працює і для встановлених програм, і для автозавантаження.

## Встановлення

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Або завантажте `ApexTune.zip`, розпакуйте та запустіть `Start.bat`.
