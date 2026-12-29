# 5. DirectX (June 2010)

Якщо локального `directx_Jun2010_redist.exe` або розпакованого `DXSETUP.exe` немає, ApexTune автоматично отримує офлайн-пакет через офіційний Microsoft Download Center. Після перевірки цифрового підпису пакет розпаковується в тимчасову папку, запускається `DXSETUP.exe /silent`, а тимчасові файли видаляються. Завантажений пакет кешується в `Setup/Downloads`.

Пакет додає legacy side-by-side бібліотеки для деяких старих ігор; він не замінює системну версію DirectX Windows.

Офіційне джерело: https://download.microsoft.com/download/8/4/a/84a35bf1-dafe-4ae8-82af-ad2ae20b6b14/directx_Jun2010_redist.exe
