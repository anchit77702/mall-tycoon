# Mall Tycoon — project handover

## Direction
Mall owner manages shared infrastructure, construction, leases and services. Tenant companies own retail stock, prices, and their own retail employees. Do not turn this into an individual product-ordering supermarket simulator. This is a separate project from RoomCraft and Create: Commerce.

## Architecture
- `project.godot`: Godot 4.x, GL Compatibility, 1280×800 default, starts main.tscn.
- `main.tscn`: Node3D entrypoint with mall_view.gd.
- `mall_model.gd`: standalone RefCounted state and deterministic daily economics, construction, leasing, BFS routes, capacity, services, save JSON.
- `mall_view.gd`: procedural geometry, visitor animation, camera/grid selection, UI, runtime timer, saves to user://mall_tycoon_prototype_v01.json.
- `tests/smoke.gd`: actual main scene and model integration. Run after changing economy, UI/control layout or persistence.

Keep simulation separate from presentation. The entrance route invariant must survive construction and demolition. Do not rely on user-specific paths, paid assets or external accounts. Keep source and saved player data separate; exclude `.godot`, generated exports, logs, temp files and secrets from source commits.

## Development priorities
1. Improve interior layout, decorations, shopping and visitor behaviour.
2. Add individual service staff work routines while respecting tenant autonomy.
3. Add modular multi-floor construction, lifts and stairs.
4. Expand lease terms, tenant demand, service quality, utilities/power failures, parking and finance progression.
5. Add sound, accessibility, difficulty/balance and long-session tests.
6. Consider multiplayer only after a polished solo loop.

Preserve the first playable milestone and test actual controls rather than only model functions. Do not claim graphical, performance or feature checks that have not run.
