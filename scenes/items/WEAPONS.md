# Ranged Weapons and Ammo

How guns, ammo and ammo boxes work, and how to add new ones. Built on the
existing item system: guns are `Item`s with an `ItemData` `.tres`, picked up,
switched and dropped exactly like the bat or flashlight.

---

## Controls

| Input | What it does |
|---|---|
| **Left click** | Fire. Hold it for automatic guns |
| **R** | Reload (the `reload` input action) |
| Click with an empty gun | Starts reloading |
| Walk into an ammo box | Collects it, unless you already carry the most of that type |

The HUD shows `loaded / spare` in the bottom-right corner while you hold a gun.

At night the werewolf holds its claws, so it can't fire guns (same as any other item).

---

## Adding a new gun (no code needed)

1. **Copy `scenes/items/shotgun.tscn`** (for example to `pistol.tscn`) and open it.
2. Select the root node and set its numbers in the Inspector (see the table below).
3. **Swap the model:** replace the `Mesh` node's mesh (or put a model there,
   keeping the node named `Mesh`; pickups size their collision box from it).
   Move `Muzzle` to the end of the barrel; the flash light sits there.
4. Optionally set **Shot Sound** to an audio file.
5. **Copy `scenes/items/shotgun.tres`** (for example to `pistol.tres`), set
   **Display Name**, point **Held Scene** at the new scene, and set
   **Max Throw Damage**.
6. Place it in a level with an `ItemSpawnPoint` (see below).

### The numbers (all on the `RangedWeapon` root node)

| Setting | What it does | Shotgun |
|---|---|---|
| **Damage** | Damage per ray | 10 |
| **Pellets** | Rays per shot. 1 for most guns, several for a shotgun | 8 |
| **Spread Degrees** | Rays scatter up to this far from where you aim. 0 = perfectly accurate | 6 |
| **Max Range** | How far a ray reaches, in metres | 50 |
| **Fire Cooldown** | Seconds between shots | 0.9 |
| **Automatic** | Hold the button to keep firing | off |
| **Ammo Type** | Pistol / Rifle / Sniper / Shotgun | Shotgun |
| **Magazine Size** | Rounds loaded at once | 6 |
| **Reload Time** | Seconds for the whole magazine, or for one round if the next setting is on | 0.5 |
| **Reload One At A Time** | Load one round at a time (shotgun style). Firing stops the reload | on |
| **Shot Sound** | Optional sound everyone nearby hears | none |

Players have 100 health (the werewolf 200 at night), so a shotgun blast that
lands all 8 pellets does 80.

---

## Ammo

There are four ammo types (`Ammo.Type` in `scripts/items/ammo.gd`). Each player
carries spare ammo per type, up to a maximum:

| Type | Most a player carries | Box | Rounds per box |
|---|---|---|---|
| Pistol | 60 | `scenes/items/ammo/pistol_ammo.tres` (`ammo_box_mp_1`) | 15 |
| Rifle | 120 | `scenes/items/ammo/rifle_ammo.tres` (`ammo_box_mp_5`) | 30 |
| Sniper | 20 | `scenes/items/ammo/sniper_ammo.tres` (`ammo_box_mp_4`) | 5 |
| Shotgun | 24 | `scenes/items/ammo/shotgun_ammo.tres` (`shotgun_ammo_2`) | 8 |

- **Changing a box:** open its `.tres` and change **Amount** or **Model**.
- **Changing a carry limit:** edit `MAX_CARRY` in `scripts/items/ammo.gd`.
- **Adding an ammo type:** add it to the `Type` list and `MAX_CARRY` in
  `ammo.gd`, then make a `.tres` for its box. (Add new types at the end of the
  list: the `.tres` files store the type as a number.)

**Rules:**
- **Loaded rounds belong to the gun.** Drop a gun with 4 shells in it, and
  whoever picks it up gets those 4. A gun from a spawn point starts full.
- **Spare rounds belong to the player** and are **lost on death**. Guns still
  drop with their loaded rounds.
- **Full players leave boxes alone.** If you're full when you walk into a box,
  it stays. It only checks when you walk in, so step out and back in after
  firing.

---

## Placing guns and ammo in a level

Spawn points can go **anywhere in the level**. The `ItemSpawner` searches the
whole level when the round starts, so markers placed in the Godot editor and
ones built from a TrenchBroom map both work.

- **A gun:** add a `Marker3D`, attach `scripts/items/item_spawn_point.gd`, and
  set **Item** to the gun's `.tres`. Put it a little above the floor; the
  pickup falls.
- **An ammo box:** add a `Marker3D`, attach `scripts/items/ammo_spawn_point.gd`,
  and set **Ammo** to one of the `.tres` files in `scenes/items/ammo/`. Put it
  on the floor (the box models have their origin at the bottom).

`test_level` has a test shotgun and three shotgun ammo boxes beside the ladder
test tower: `Geometry/TestShotgun` and `Geometry/TestShotgunAmmo1`-`3`.

---

## How it works (for reference)

| File | What it does |
|---|---|
| `scripts/items/ranged_weapon.gd` | `RangedWeapon extends Item`. Firing, reloading, the shot effects, and the loaded-round count |
| `scripts/items/ammo.gd` | `Ammo.Type` and `MAX_CARRY` |
| `scripts/items/ammo_data.gd` | `AmmoData`: one kind of ammo box (type, amount, model) |
| `scripts/items/ammo_pickup.gd` + `scenes/items/ammo_pickup.tscn` | `AmmoPickup`: the box in the world. Walking in asks for it |
| `scripts/items/ammo_spawn_point.gd` | `AmmoSpawnPoint`: where a box starts |
| `scripts/ui/ammo_counter.gd` | The `loaded / spare` HUD label |
| `scripts/items/item.gd` | `reload()`, `get_state()` and `set_state()` hooks any item can fill in |
| `scripts/components/inventory_component.gd` | Spare ammo, the reload key, collecting boxes, passing item state through pickup and drop |
| `scripts/items/item_spawner.gd`, `item_pickup.gd` | Spawn ammo boxes too, and carry item state on dropped items |

**Who decides what (multiplayer):**
- **Hits:** the shooter's machine casts the rays from its camera, adds up the
  pellets per target, and sends one damage per target through
  `HealthComponent.damage()`. That's the same as melee weapons.
- **Shot effects:** the muzzle flash, recoil kick and impact puffs are sent to
  everyone (unreliable, since they're only visual).
- **Loaded rounds:** the gun's owner sends the count to everyone whenever it
  changes (`_sync_loaded_ammo`), so the host knows it when the gun is dropped.
- **Item state:** `Item.get_state()` travels with dropped items
  (`ItemPickup.item_state`) and with `_set_slot()`, including to late joiners.
- **Ammo boxes:** your own machine notices you walked in and checks you have
  room. The host decides who gets the box (so two players can't both take it),
  removes it for everyone, and tells you what you got.
- **Spare ammo:** only your own machine keeps it.

---

## Tested

**Headless, one machine (27 checks, all passed):**
- **Shooting:** pellets add up into one hit on a target. Each shot uses one
  shell, the cooldown blocks quick shots, and six shots empty the magazine.
- **Reloading:**
  - clicking with an empty gun starts a reload;
  - shells load one every 0.5 s and stop at full;
  - firing interrupts the reload;
  - you can't reload with no spare shells.
- **Ammo boxes:** walking in gives 8 shells and removes the box. Spare ammo is
  capped at 24, and a full player leaves the box.
- **Dropping:** a dropped shotgun keeps its loaded shells and still has them
  when picked up again.
- **HUD:** the counter shows the right numbers and hides without a gun.

**Two headless game instances over ENet on `test_level` (7 + 7 checks, all
passed):**
- **Host:** collected a box, and it vanished on the client too. It picked up
  the shotgun and shot the client from 4 m for 40 damage, seen the same on both
  machines.
- **Client:** saw the muzzle flash and all 8 impact puffs. The dropped gun
  showed 5 shells on the client, and the client picked it up with those 5.
  The host then saw the client holding it with 5.

**Not tested:**
- automatic fire, since there's no automatic gun yet;
- how it feels to play, including the look of the effects and the balance
  numbers;
- Steam.
