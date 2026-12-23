# Archived concept brief (before v0.1)

# Mall Tycoon — Shopping Mall Management Simulator

Design concept · Godot 4 · 3D isometric construction and business simulation

Mall Tycoon puts the player in charge of the mall as a property owner, not individual stores. Independent tenants operate their shops, choose prices, employ their own workers and manage sales, while the player provides the infrastructure and services that make the mall attractive.

## Gameplay direction

- Construct floors, corridors, retail units, parking, escalators and public amenities.
- Lease units to retailers and negotiate contracts based on space and reputation.
- Employ shared security, cleaning, maintenance, parking and stock-handling staff.
- Manage utilities and backup generation, shopper flow, facilities and operating costs.
- Grow rental income and expand the mall without taking over each tenant's inventory or product pricing.

## Proposed architecture

```mermaid
flowchart LR
  A[Mall construction and leases] --> B[Tenant simulation]
  C[Visitors and transport] --> B
  D[Shared services and utilities] --> B
  B --> E[Rent and reputation]
  E --> A
```

## Milestone plan

1. Build a modular ground-floor layout with a few leasable units.
2. Add tenant leases, basic rent and operating expenses.
3. Add shopper navigation, shared service employees and parking.
4. Add multi-floor expansion and economic progression.
5. Evaluate multiplayer only after a stable single-player loop.

**Status:** concept and technical design. No runnable source or completed implementation is claimed.
