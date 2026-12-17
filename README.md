# Shinobi

Откройте `project.godot` в Godot 4.7. Нажмите **F5**, чтобы запустить игру с начала. Для быстрого запуска откройте нужную сцену и нажмите **F6**.

| Что запустить | Сцена |
| --- | --- |
| Главное меню | [UI/menu.tscn](UI/menu.tscn) |
| Первый уровень с комиксом | [Levels/Forest/level.tscn](Levels/Forest/level.tscn) |
| Арена Тоби | [Levels/Arena/sakura_temple.tscn](Levels/Arena/sakura_temple.tscn) |

## Где что лежит

- **Levels** — лес, водопад, верхняя часть уровня, снег, ловушки и арена. Платформы водопада находятся в [cascade_pass.tscn](Levels/Forest/cascade_pass.tscn), верхний маршрут в [upper_path.tscn](Levels/Forest/upper_path.tscn).
- **Characters** — герой, мобы и босс. В каждой из папок `Player`, `Mobs` и `Boss` есть свои сцены, скрипты и папка `Sprites`.
- **Weapons** и **Effects** — снаряды, эффекты боя и лечения.
- **Story** — вступительные слайды перед меню в `Cutscene` и [комикс первого уровня](Story/Prologue/prologue.tscn) с собственными звуками в `Prologue/Audio`.
- **UI** — меню, настройки, пауза и фон меню.
- **Audio** — музыка, игровые звуки и скрипты воспроизведения.
- **Assets** — общие текстуры окружения, интерфейса и эффектов.
- **Localization** — [тексты интерфейса](Localization/locale.csv) и загрузчик переводов. Для CSV используется режим импорта Keep. Игра читает этот файл напрямую.
- **docs** — [сценарий](docs/scenario.md), документация команды и тесты.

## Ссылки на текстуры и ассеты

<https://itch.io/> - много текстур

<https://kenney.nl/tools> - так себе

<https://opengameart.org/art-search-advanced?keys=&title=&field_art_tags_tid_op=or&field_art_tags_tid=medieval%2C+japanese%2C+japan%2C+feudal+japan%2C+samurai%2C+Platformer%2C+platformers&name=&field_art_type_tid%5B%5D=9&field_art_type_tid%5B%5D=14&field_art_type_tid%5B%5D=12&field_art_type_tid%5B%5D=13&field_art_type_tid%5B%5D=11&sort_by=score&sort_order=DESC&items_per_page=24&Collection=> - тут куча музыки и текстурок
