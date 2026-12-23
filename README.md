# Mall Tycoon — playable prototype v0.1

[Download v0.1-preview source release](https://github.com/anchit77702/mall-tycoon/releases/tag/v0.1-preview) — import `project.godot` and press F5.

An original single-player 3D management simulation made with Godot. You own and operate the mall, not the stores inside it. Independent tenants run their own businesses, set their own prices and handle their own inventory.

## Run locally

1. Install Godot 4.x (tested on Godot 4.7.2).
2. Open Godot Project Manager, choose Import and select `project.godot` in this folder.
3. Open the imported project and press F5. No external assets, downloads, accounts or add-ons are required.

## Play

Start with $16,000, an entrance, a corridor and two vacant stores. Use Inspect to select a vacant unit, choose a tenant and click Lease. Expand by building corridors and stores that connect to the entrance. Shops earn rent based on accessibility, foot traffic and service quality. Hire shared service teams, increase utility capacity and expand parking to support growth.

| Input | Action |
|---|---|
| Left click | Inspect the tile or apply the selected construction tool |
| Right click | Inspect/select a tile |
| C / U / X | Build corridor / retail unit / demolish |
| Esc | Inspect mode |
| Q / E | Orbit camera |
| W A S D | Pan camera |
| Scroll wheel | Zoom |
| Space | Play/pause |
| N | Advance a day |
| On-screen controls | Hire/dismiss teams, lease/end leases, expand capacity, select 1×/2×/5× speed |
| Save mall / Load mall | Local JSON save; successful load pauses simulation |
| New mall | Confirm a fresh session; existing saved file is retained until you save again |

### First milestone

Reach 6 active leases, 150 visitors per day and positive daily profit. Lease both starter stores and add four more units beside connected corridors. Choose different tenants (Cafe, Fashion, Electronics, Books and Groceries). Add service teams for cleaning, security, maintenance, parking and shared stock handling; expand parking and power as required. Watch the business forecast and settle a day. Continue building after the milestone.

### What is implemented

- 11 × 9 modular, procedural 3D grid, cutaway shop scenes, camera controls and construction/inspection tools.
- Five tenant categories with different rents, demand, power needs and original representative displays.
- Entrance-connected paths; visitors visibly walk along routes to accessible shops. Active shop access cannot be accidentally severed by demolition.
- Daily finance, reputation, footfall, operating cost, utilities and parking limits.
- Five categories of shared service teams with hiring and recurring cost.
- Local save/load, reset, speed controls, and a reachable early-game goal.

### Scope

Early prototype, not a finished game. A single mall floor, abstract parking/power capacities, aggregated service teams and representative visitor animations are intentional. Individual service workers, tenant supply chains, tenant price/inventory simulation, elevators, multiple floors, deeper contracts, multiplayer, sound, and production 3D assets are not implemented. All visuals are generated from original meshes and materials. There is no cloud service or account requirement.

## Development

`mall_model.gd` contains the simulation; `mall_view.gd` constructs the world, HUD and controls; `main.tscn` is the entry scene. See AGENTS.md and VALIDATION.md.

Run the deterministic integration test with Godot:
```powershell
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/smoke.gd
```
