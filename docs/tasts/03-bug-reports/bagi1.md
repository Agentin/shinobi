# Bug Reports — Shinobi

Сводный журнал дефектов и UX-замечаний, найденных в ходе ручного тестирования.
Источник шагов и наблюдений — [02-test-sessions/tets1](shinobi/docs/tasts/02-test-sessions/tets1).

## BUG-01: Pause menu has no exit option

- **Тип:** Bug (UX / interface)
- **Severity:** Medium
- **Priority:** Medium
- **Найдено в:** Test 02 — Pause Menu

### Steps to Reproduce
1. Начать игру.
2. Нажать `Esc`.
3. Открыть меню паузы, изучить пункты.

### Expected Result
В меню паузы есть «Exit to main menu» и/или «Quit game».

### Actual Result
Меню паузы не содержит опций выхода. Игрок не может выйти из игры через интерфейс.

### Note
Возможно, поведение намеренное. Требует подтверждения от гейм-дизайнера.

---

## BUG-02: Player is immortal (HP floor = 1)

- **Тип:** Bug (функциональный)
- **Severity:** Critical
- **Priority:** High
- **Найдено в:** Test 01 — Player Vitality

### Steps to Reproduce
1. Начать новую игру.
2. Намеренно получить урон от врагов.
3. Продолжать получать урон / стоять под атакой.

### Expected Result
HP уменьшается, при 0 — персонаж умирает, срабатывает death/респавн.

### Actual Result
HP никогда не опускается ниже 1. Персонаж фактически бессмертен, death-сценарий недостижим.


---

## UX-01: No controls tutorial / key bindings screen

- **Тип:** UX (enhancement)
- **Severity:** Medium
- **Priority:** Medium
- **Найдено в:** Test 03 — UX / Visuals

### Steps to Reproduce
1. Запустить игру впервые.
2. Попробовать играть без внешней документации.

### Expected Result
Перед стартом — экран с раскладкой клавиш. Или внутриигровые подсказки/таблички с назначением управления и способностей.

### Actual Result
Подсказок нет. Игрок угадывает назначение клавиш и способностей.

---

## UX-02: Invisible wall on left side, no reward for shuriken-climb

- **Тип:** UX / level design (enhancement)
- **Severity:** Low
- **Priority:** Low
- **Найдено в:** Test 03 — UX / Visuals

### Steps to Reproduce
1. На левой части карты найти высокую точку.
2. Использовать сюрикен, чтобы подняться наверх.
3. Взаимодействовать с верхней точкой.

### Expected Result
Награда за нестандартное использование механики: пасхалка (торт, табличка «Ты молодец», бонус).

### Actual Result
Невидимая стена, никакой обратной связи.

---

## Сводка

| ID | Название | Тип | Severity | Статус |
|---|---|---|---|---|
| BUG-01 | Player is immortal | Bug | Critical | Open |
| BUG-02 | No exit option in pause | Bug/UX | Medium | Open (требует подтверждения) |
| UX-01 | No controls tutorial | UX | Medium | Open |
| UX-02 | Invisible wall / no reward | UX/Level | Low | Open |
