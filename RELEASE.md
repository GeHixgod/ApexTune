# ApexTune 2026.12.18

Українською — нижче.

## New

- **“Show all tray icons” tweak** (System → Taskbar, Windows 11). App icons leave the hidden menu behind the arrow and stay by the clock. Windows still hides the icon of a newly installed app: apply the tweak again then. It can be undone.
- **Arke installs by itself.** ApexTune downloads it from the official GitHub, checks the checksum and installs it. Before, it only opened the page. It is also updated this way.

## Faster

- **Preparing winget takes about a third of the download.** On a PC without winget, ApexTune used to start with slow ways and could fetch over 300 MB for every kind of processor. Now it takes only the files for your PC, about 90 MB, and skips those you already have. The window shows how much has been downloaded.

## Fixed

- **Classic context menu** and other File Explorer tweaks: ApexTune now offers to restart File Explorer right away. Before, the change showed only after you signed in again. The menu tweak also repairs an incomplete registry entry.
- **Visual C++ 2005** downloads again: Microsoft removed the page ApexTune took the link from.
- The frame of the selected button in the bottom menu should no longer be cut off when Windows display scaling is on.
- Long Windows error texts no longer show up as separate lines in the middle of the progress window.
- Some cleanup messages were in Ukrainian in the English version.

## Install

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Or download `ApexTune.zip`, unpack it and run `Start.bat`.

---

# Українською

## Нове

- **Твік «Показувати всі значки в треї»** (Система → Панель завдань, Windows 11). Значки програм виходять із прихованого меню за стрілкою і завжди видні біля годинника. Значок щойно встановленої програми Windows однаково спершу ховає: тоді застосуйте твік ще раз. Його можна відкотити.
- **Arke встановлюється сам.** ApexTune завантажує його з офіційного GitHub, звіряє контрольну суму і встановлює. Раніше лише відкривалася сторінка. Оновлюється він так само.

## Швидше

- **Для підготовки winget треба завантажити приблизно втричі менше.** На ПК без winget ApexTune починав із повільних способів і міг завантажувати понад 300 МБ для всіх видів процесорів. Тепер він бере лише файли для вашого ПК, близько 90 МБ, і пропускає ті, що вже є. Вікно показує, скільки завантажено.

## Виправлено

- **Класичне контекстне меню** та інші твіки Провідника: ApexTune одразу пропонує перезапустити Провідник. Раніше зміну було видно лише після нового входу у Windows. Твік меню також виправляє неповний запис у реєстрі.
- **Visual C++ 2005** знову завантажується: Microsoft прибрала сторінку, з якої ApexTune брав посилання.
- Рамка вибраної кнопки в нижньому меню більше не має обрізатися, коли у Windows увімкнено масштаб екрана.
- Довгі тексти помилок Windows більше не вискакують окремими рядками посеред вікна виконання.
- Частина повідомлень очищення в англійській версії була українською.

## Встановлення

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Або завантажте `ApexTune.zip`, розпакуйте та запустіть `Start.bat`.
