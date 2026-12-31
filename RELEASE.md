# ApexTune 2026.12.19

Українською — нижче.

## Faster start

- **The state from last time is shown at once.** You no longer wait for the check: Windows is checked in the background, and anything that changed is corrected. If you press “Apply” before that, ApexTune checks the items you selected first. This works from the second start of this version.
- **The checks no longer start all at the same time.** Drives and cleanup sizes are read later, or as soon as you open their page. An old laptop has less to do in the first seconds.
- **“Checked at 18:30”** on “Home”, with a “Check again” button.

## Progress

- **The bar moves smoothly**, even when one item takes minutes and the others take a second.
- **Time left** for installing, cleaning and tweaks. ApexTune remembers how long each item took on this PC, so the estimate appears from the second run.
- **The taskbar icon** shows the progress and turns red on an error. If you are in another window, it blinks when the work ends.

## Fixed

- If you turned some tweaks on and others off in one go, the ones turned off could still be shown as applied until the next start.

## Install

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Or download `ApexTune.zip`, unpack it and run `Start.bat`.

---

# Українською

## Швидший запуск

- **Стан минулого разу видно одразу.** Чекати на перевірку більше не треба: Windows перевіряється у фоні, а все, що змінилося, виправляється. Якщо натиснути «Застосувати» раніше, ApexTune спершу перевірить вибрані пункти. Це працює з другого запуску цієї версії.
- **Перевірки більше не починаються всі одночасно.** Диски й розміри для очищення читаються пізніше або щойно ви відкриєте їхню сторінку. Старому ноутбуку легше в перші секунди.
- **«Перевірено о 18:30»** на «Головній» із кнопкою «Перевірити ще раз».

## Хід роботи

- **Шкала рухається плавно**, навіть коли один пункт триває хвилини, а решта по секунді.
- **Скільки лишилося** для встановлення, очищення і твіків. ApexTune запам'ятовує, скільки тривав кожен пункт на цьому ПК, тож оцінка з'являється з другого разу.
- **Значок на панелі завдань** показує хід роботи, а після помилки червоніє. Якщо ви в іншому вікні, він блимне, коли робота скінчиться.

## Виправлено

- Якщо одним разом увімкнути одні твіки й вимкнути інші, вимкнені могли до наступного запуску показуватися як застосовані.

## Встановлення

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

Або завантажте `ApexTune.zip`, розпакуйте та запустіть `Start.bat`.
