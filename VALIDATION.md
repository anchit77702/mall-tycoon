# v0.1 validation record

Environment: Windows, Godot 4.7.2. Project uses Compatibility rendering and no third-party assets.

## Deterministic integration
```powershell
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/smoke.gd
```
Result: 55 checks, 0 failures. Instantiates the same main.tscn that players use; includes route connectivity, lease controls, visitor motion, obstruction protection, team staffing, utility and parking upgrades, daily economics, milestone, save file and load handler, JSON persistence, invalid out-of-bounds data, affordability, vacancy, board projection, HUD time row, and mouse ray selection.

The tested six-lease scenario forecast 180 visitors/day, 211 demand, 116/150 power load, 180 parking capacity, 85% quality, $1,488 rent and $658 daily expenses, for $830 profit/day.

## Boot checks
Headless project editor import and a 120-frame headless startup of the actual project entrypoint were tested.

## Limits of validation
Headless integration exercises real scene construction, control handlers and camera geometry, not a visual screenshot review or a lengthy manual player session. No claim about target GPU FPS or production release quality. A Windows executable export was not produced; run from Godot as described in README.
