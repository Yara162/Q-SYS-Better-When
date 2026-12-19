# Q-SYS-Better-When

The Q-SYS **When** component, with time entry that works on a touch panel.

When's Time control wants `HH:MM`, but the numeric keypad a Q-SYS touch panel
(e.g. TSC-70-G3) shows for a number-only text box has no `:` key. Better When
keeps everything When has and adds two ways to set the time that need no colon:

| Control     | What it is                    | Example                     |
|-------------|-------------------------------|-----------------------------|
| `time`      | Same as When: 24-hour `HH:MM` | `18:30`                     |
| `time.hhmm` | 24-hour, digits only (keypad) | `1830`, `830` = 8:30 AM     |
| `time.list` | Dropdown, every half hour     | `12:00 AM` … `11:30 PM`     |

All three set the same start time; change one and the other two follow.
`time` and `time.hhmm` also take `19:00`, `7pm` or `7:30 PM` from a keyboard.
A bad entry (e.g. `2575`) is refused, the last good time comes back, and
`status` says why.

![Q-SYS When (top) next to Better When (bottom) in Designer](assets/when-vs-better-when.png)

## Install

Copy `dist/BetterWhen.qplug` to `Documents\QSC\Q-Sys Designer\Plugins` (or
double-click it), restart Designer, then drag **Better When** from the
**Smart Spaces WI** folder.

## Controls and pins

Same names and pins as When, so it wires the same way:

| Control               | Type         | Pin      | Notes                                    |
|-----------------------|--------------|----------|------------------------------------------|
| `enable`              | Toggle       | In / Out | On by default                            |
| `active`              | LED          | Out      | On for `length` seconds when it fires    |
| `days.sun`…`days.sat` | Toggles      | In       | All on by default                        |
| `time`                | Text `HH:MM` | In       | 24-hour                                  |
| `length`              | 0–10 s       | In       | 0.1 s (100 ms) by default, like When     |
| `time.hhmm`           | Text `HHMM`  | In       | **new**: keypad entry                    |
| `time.list`           | Combo box    | In       | **new**: half-hour dropdown              |
| `next`                | Text         | Out      | **new**: next firing, e.g. `Wed 08:30`   |
| `status`              | Status       | Out      | **new**: OK / "Time not set" / bad entry |

The event fires once, in the minute it is due, by the Core's local clock.
A time off the half-hour grid (e.g. `0815`) still works; the dropdown shows
`8:15 AM` even though it is not one of its choices.

## Replacing a When

1. Drop in a Better When for each When (e.g. *Power On When*, *Power Off When*),
   give it the same name, set days, time and length, and move the wire from the
   old `Active` pin to the new one. Then delete the old When.
2. On the UCI, link the day buttons and time controls to the new component:
   * Day buttons → `days.sun` … `days.sat`
   * Keypad text box → `time.hhmm` (number-only entry is fine), with a hint
     label such as `HHMM (24hr)`, e.g. `1900` = 7:00 PM
   * And/or a combo box → `time.list`

## Tested On

| | |
|---|---|
| Q-SYS Core | Core Nano, firmware 10.5.2 |

Also covered by tests against a fake Q-SYS runtime: the time parser, keeping
the three time controls in step, firing once per minute on the selected days,
the `active` pulse length, Enable, and keeping settings across a restart.

## Development

Needs only Lua 5.3:

```
sh tools/build_qplug.sh                                   # writes dist/BetterWhen.qplug (logo embedded)
lua5.3 tests/test_betterwhen.lua src/BetterWhen.lua       # runtime tests
lua5.3 tests/test_betterwhen.lua dist/BetterWhen.qplug    # same, on the built plugin
lua5.3 tests/test_layout.lua                              # pages, About page, logo
```

Edit `src/BetterWhen.lua`, then rebuild; `dist/BetterWhen.qplug` is committed
so it can be downloaded directly.

## License

MIT, copyright (c) 2026 YZ, SmartSpaces. Free to use, change and share, as long as the copyright notice and licence text stay with it. See [LICENSE](LICENSE).
