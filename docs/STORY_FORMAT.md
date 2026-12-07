# Формат сценариев (JSON) и управление контентом

Все сцены игры лежат в `godot/Story/` в формате JSON (корневой элемент — массив объектов). Загрузка и компиляция в граф узлов выполняется через `godot/Parser/JSONDialogueLoader.gd`, а исполнение — через `godot/ScenePlayer.gd`.

---

## 1. Типы узлов JSON

### Реплика (`dialogue`)
```json
{
  "type": "dialogue",
  "character": "danila",
  "expression": "serious",
  "side": "left",
  "animation": "enter",
  "text": "Осталось [money] злотых. Пора за дело.",
  "signal": { "name": "play_sfx", "args": ["res://Assets/Audio/SFX/Splash/logo_hit.ogg", -6.0] }
}
```
- `character` — ID ресурса из `godot/Characters/*.tres`. Пустая строка `""` — рассказчик (плашка имени скрывается).
- `expression` (или `mood`) — ключ из словаря `images` персонажа. При отсутствии берётся `default_image`.
- `side` — `"left"` (по умолчанию) или `"right"`. Неактивная сторона автоматически мягко затемняется.
- `animation` — `"enter"` или `"leave"` (опционально).
- `text` — поддерживает BBCode и подстановку переменных в формате `[var_name]` или `{var_name}` (например `[money]`, `[current_day]`, `[suspicion_level]`, `[PLAYER_NAME]`).
- `translation_key` — опциональный ключ из `godot/translations.csv`.
- `signal` / `event` — встроенные события на любом узле:
  - `"shake_camera"` (`[intensity]`)
  - `"play_music"` (`["res://...ogg"]`)
  - `"stop_music"` (`[]`)
  - `"play_sfx"` (`["res://...ogg", volume_db]`)
  - `"shake_and_play_sfx"` (`[intensity, "res://...ogg", volume_db]`)

### Выбор (`choice`)
```json
{
  "type": "choice",
  "options": [
    {
      "text": "Согласиться",
      "children": [
        { "type": "command", "name": "set", "args": ["karma", "+5"] },
        { "type": "dialogue", "character": "danila", "text": "По рукам." }
      ]
    },
    {
      "text": "Отказаться",
      "children": []
    }
  ]
}
```
После завершения ветки `children` управление возвращается к следующему узлу после блока `choice` (если внутри ветки не выполнен `jump` или `scene`).

### Условие (`if` / `elif` / `else`)
```json
{
  "type": "if",
  "condition": "money>=60 and warsaw_ticket_bought==0",
  "then": [ ... ],
  "elif": [
    { "condition": "warsaw_ticket_bought==1", "then": [ ... ] }
  ],
  "else": [ ... ]
}
```
Условия вычисляются через `Godot Expression`. Неинициализированные переменные автоматически подставляются как `0`.

---

## 2. Все поддерживаемые команды (`type: "command"`)

| Команда (`name`) | Аргументы (`args`) | Действие |
|---|---|---|
| `background` | `["bg_id", "fade_in"]` или `["res://...png"]` или `["black"]` | Смена фона (и авто-открытие фото галереи по таблице `_BG_TO_GALLERY`). |
| `transition` | `["fade_in"]` / `["fade_out"]` | Плавное появление/затемнение экрана (при `fade_out` очищаются персонажи). |
| `set` | `["var_name", value]` | Установить переменную. Строки `"+10"`, `"-5"` работают как инкремент/декремент. `"money"` синхронизируется с `GameGlobal.player_money`. |
| `scene` | `["res://Story/...json"]` или `["WorldMap"]` | Завершить текущую сцену и перейти к следующей (или на карту). |
| `end_scene` | `[]` | Немедленно завершить сцену и вернуться на карту. |
| `restart_scene` | `[]` | Перезапустить текущую сцену с начала. |
| `mark` | `["label_name"]` | Именованная метка для `jump`. |
| `jump` | `["label_name"]` | Безусловный переход на метку в том же файле (поддерживаются переходы вперёд и назад). |
| `minigame` | `["factory_jam"]` / `["card_game"]` / `["cooking"]` | Запуск мини-игры с ожиданием результата. |
| `cutscene` | `["video.ogv", "true", "true"]` | Полноэкранное видео (`.ogv` / `.webm` из `res://Cutscenes/`). Аргументы: путь, `can_skip`, `auto_continue`. |
| `cinematic` | `["image.png", "zoom_in", 2.0]` | Показ CG на `CinematicLayer` с эффектами (`breathing`, `shake`, `handheld`, `heartbeat`, `wiggle`, `bounce`, `zoom_in`, `zoom_out`, `pan_left`, `pan_right`, `sepia`, `night`, `danger`, `bw`, `dark`, `normal`, `flash_white`, `flash_red`, `flash_black`, `impact`). |
| `shake` | `["camera", 1.0]` | Тряска экрана/фона (или CG-слоя, если активен). |
| `wait` | `[0.5]` | Пауза в секундах. |
| `unlock` | `["card_danila"]` | Открыть карточку в «Досье» (`GameGlobal.CARD_DATABASE`). |
| `achievement` | `["warsaw_achievement"]` | Разблокировать достижение (`GameGlobal.ACHIEVEMENT_DATABASE`) и показать уведомление. |

---

## 3. Манифест карты (`godot/Story/Manifests/main_story.json`)

Определяет регионы (`warsaw_center`, `oboyan_center`) и точки на карте (`nodes`):
- `requires` — массив условий (`"hq_briefed"`, `"!is_night"`, `"academy_stage>=5"`, `"academy_stage<5"`).
- `time_period` — опциональный список допустимых периодов суток (`0` Утро, `1` День, `2` Вечер, `3` Ночь), например `[2, 3]` для бара.
- `priority` — `"main"`, `"job"`, `"side"` (первый доступный `"main"` отображается в баннере цели сверху).

---

## 4. Добавление новых персонажей и фонов

1. **Персонаж:** создайте `.tres` в `godot/Characters/` (класс `Character`), укажите уникальный `id`, `display_name`, `default_image` и словарь `images`. `ResourceDB` подхватит его автоматически (включая экспортированные `.remap`-файлы).
2. **Фон:** создайте `.tres` в `godot/Backgrounds/` (класс `Background`) с `id` и `texture`, либо передайте прямой путь `res://...png` в команду `background`.

---

## 5. Проверка сценариев перед коммитом

Запустите встроенный валидатор из корня репозитория:

```bash
python tools/validate_story.py
```

Скрипт проверяет валидность JSON, компилирует граф узлов без коллизий, проверяет существование всех персонажей, эмоций, фонов, текстур, катсцен, CG, аудио, команд, мини-игр, меток `jump` и ссылок в `main_story.json`.
