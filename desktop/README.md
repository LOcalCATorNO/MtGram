# MtGram Desktop

Клиент MtGram и Motion Lab собираются отдельными целями. Клиент использует Rust 1.100.1, Tokio, CXX-Qt 0.10.0, Qt 6.12.1, SQLite и JSON-интерфейс TDLib.

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\desktop\setup-client.ps1 -BuildTdLib
```

Скрипт использует локальный Qt SDK из `setup-motion-lab.ps1` и MSBuild из `D:/VS`. Ключ `-FetchOnly` скачивает Cargo-зависимости, CXX-Qt CMake и Corrosion в рабочую папку. После этого сборка клиента без `-BuildTdLib` использует этот кэш. Для TDLib скрипт собирает `tdjson.dll` на закреплённом коммите официального проекта и кладёт его зависимости рядом с EXE.

Для входа задайте `MTGRAM_API_ID` и `MTGRAM_API_HASH` в обычном PowerShell и запустите `desktop/out/telegram-client-portable/mtgram.exe` из этой же оболочки. Если TDLib собрана отдельно, укажите её абсолютный путь в `MTGRAM_TDLIB_DLL`. Сессия хранится в `%LOCALAPPDATA%/MtGram`. `MTGRAM_TEST_DC=1` включает отдельный тестовый контур. [Получение Telegram API ID](https://core.telegram.org/api/obtaining_api_id)

Состояние клиента и оставшиеся модули перечислены в [FEATURES](FEATURES.md), варианты интерфейса описаны в [DESIGN](DESIGN.md), а хореография в [MOTION](MOTION.md).

## Motion Lab

Нативная лаборатория эффектов для Windows x64. Требуются MSVC с Windows SDK, CMake 3.24 или новее и Qt 6.12 с Qt Quick, Qt SVG и Qt Shader Tools. Автоматическая сборка использует Qt 6.12.1. Иконки взяты из Lucide, лицензия включена в [ресурсы](motionlab/icons/LICENSE).

## Сборка и проверки

На этой машине [setup-motion-lab.ps1](setup-motion-lab.ps1) скачивает Qt без аккаунта, собирает проект через MSBuild из `D:/VS` и запускает копию с библиотеками Qt из `desktop/out/motion-lab-portable/`.

Команды выполняются из корня репозитория в PowerShell. Укажите установленный комплект Qt в `CMAKE_PREFIX_PATH` и добавьте его `bin` в PATH перед запуском. Этот пример рассчитан на стандартную установку Qt и Visual Studio 2022.

```powershell
$qtPrefix = 'C:/Qt/6.12.1/msvc2022_64'
$env:PATH = "$qtPrefix/bin;$env:PATH"
cmake -S desktop -B desktop/out/lab -G 'Visual Studio 17 2022' -A x64 "-DCMAKE_PREFIX_PATH=$qtPrefix"
cmake --build desktop/out/lab --config Release
cmake --build desktop/out/lab --config Release --target mtgram_motion_lab_qmllint
ctest --test-dir desktop/out/lab -C Release --output-on-failure
& ./desktop/out/lab/Release/mtgram_motion_lab.exe
```

В Visual Studio 2026 используйте генератор `Visual Studio 18 2026` с CMake 4.2 или новее. Для проверки только C++-физики передайте `-DMTGRAM_BUILD_MOTION_LAB=OFF` при конфигурации отдельного каталога.

Снимки сохраняются в `desktop/out/lab/motionlab/captures/`. Тест проверяет загрузку всех сцен, наличие содержимого в кадре и доступность графического эффекта. Снимки предназначены для просмотра человеком. Для визуальной проверки переходов используйте сценарии ниже.

| Сцена | Проверка |
|---|---|
| Жидкое стекло | Провести линзу по пересечениям сетки и проверить смещение линий. Переключить все профили и сравнить блик, цвет каймы и fallback. |
| Пружина | Быстро сменить цель несколько раз. Смена направления происходит после торможения от прежней скорости. |
| SVG | Запустить обводку и переключить геометрию в середине прорисовки. |
| Текст | Повторить запуск во всех четырёх режимах. Убедиться, что ни одна буква не обрезана после завершения. |
| Общий элемент | Открыть разные образцы, пока предыдущий переход продолжается. Иконки и рамки расположены на тех же элементах, которые участвуют в перестройке. |
| Инерция | Сделать резкий свайп мышью. Сравнить ход полосы прокрутки, колесо, клавиши и перетаскивание. |
| Контекстное меню | Открыть у края сцены, пройти по пунктам клавишами, закрыть Escape и проверить возврат фокуса. |
| Указатель | Сравнить курсор и наклон панели в полном профиле и при отключённых эффектах. |
| Пространство | Переключить оптику и движение, сразу вернуться к вектору. Проверить порядок перекрытия плоскостей. |

Графические цели и границы описаны в [архитектуре](ARCHITECTURE.md). Результаты проверок ведутся в [DEVLOG](DEVLOG.md).
