# Teasters

**Версия 0.0.1** — 2D-файтинг для ПК на [Godot Engine 4.8](https://godotengine.org/) (рендерер GL Compatibility, Windows).

В игре есть главное меню, выбор персонажа и локации, бои один на один, магазин, секретные коды и режим башни.

## Персонажи

HORE, SEKAI, KINDA, BLETH, WOLKAI, FORE (FORE открывается секретным кодом).

## Локации

Desert Ruins, Silent Forest, Ancient Ruins, Laboratory, Hidden Dojo, Volcano Core.

## Запуск из редактора

1. Установите Godot Engine 4.8.
2. В менеджере проектов нажмите «Импорт» и выберите `project.godot` из этой папки.
3. Нажмите F5 — запустится главная сцена `MainMenu.tscn`.

## Готовая сборка для Windows

Скачайте `Teasters.exe` из раздела **Releases** на GitHub (или из папки `build/` локальной копии) и запустите двойным щелчком. Установка не требуется.

## Сборка `.exe` самостоятельно

1. Установите шаблоны экспорта для Godot 4.8 (Редактор → Управление шаблонами экспорта).
2. Откройте проект и выберите Проект → Экспорт → `Windows Desktop`.
3. Нажмите «Экспортировать проект». В пресете включён встроенный PCK — на выходе получается один файл `Teasters.exe`.

## Структура проекта

- `project.godot` — настройки проекта;
- `MainMenu.tscn` — главная сцена (меню);
- `Character_select.tscn`, `LocationSelect.tscn`, `Battle.tscn`, `SHOP.tscn`, `SecretCodes.tscn`, `TK.tscn` и другие — сцены игры;
- `*.gd` — скрипты;
- `asset/`, изображения, аудио и шрифты — ресурсы;
- `export_presets.cfg` — пресет экспорта для Windows.

## Сохранения

Прогресс хранится в `user://teasters_save.cfg` (на Windows — `%APPDATA%\Godot\app_userdata\Teasters\teasters_save.cfg`).

## Примечания

- Папка `.godot/` — кэш импорта ресурсов; в репозиторий она не входит (указана в `.gitignore`).
- Проект использует рендерер GL Compatibility, поэтому запускается на широком диапазоне видеокарт.
