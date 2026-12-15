# Building Levels in Godot

How to build maps directly in the Godot editor. Sizes are in metres, with map
units in brackets (40 units = 1 m, like the player code and the old TrenchBroom
setup; see `trenchbroom/ENTITIES.md` section 2 for jump heights).

---

## Ladders

A ladder is two separate things:

1. **The model you see**, for example `assets/models/psx_mega_pack_2/Props/ladder_hr_1_short.glb`
   (2.7 m) or `assets/models/psx_mega_pack_2/Modular Props/ladder_hr_1_long.glb` (8.1 m).
   Both have their origin at the **top** and hang down from it, so they're made
   to hook onto the edge of a ledge. Any model can be a ladder: a pipe, a rope,
   a stack of boxes.
2. **An invisible climbing zone**, `scenes/world/ladder.tscn`. While a player
   is inside its box, they climb instead of walking.

### Placing one

1. Put the ladder model against a wall.
2. Drag `scenes/world/ladder.tscn` into the scene and put it in front of the
   ladder. Its origin is at the bottom of its box, so set the node on the floor.
3. Right-click the placed Ladder → **Editable Children**. This lets you change
   this one ladder's box without changing any other ladder (without it, Godot
   doesn't save the new size).
4. Select its `CollisionShape3D` and drag the box's handles:
   - **Width:** about the ladder's width (default 0.8 m).
   - **Depth:** from the wall out about 0.4 m (the default), so a player
     standing against the ladder is inside it. Turn the Ladder node so this
     thin side runs out from the wall.
   - **Height:** from the bottom floor to about **0.8 m (32 units) above the
     top floor**. That extra bit is what lets players climb over the edge.
5. Don't scale the Ladder node itself. Resize the box instead (the code reads
   the box's size to find the top of the ladder).

`scenes/world/ladder_test_tower.tscn` is a finished example: a 2.5 m block,
the short ladder hooked on its edge and a zone fitted to it.

### The wall behind it

**There must be something solid behind the ladder**, like a wall or the side
of a ledge. Each ladder finds that wall by itself the first time someone
climbs it: it looks 1 m out from the middle of its box, both ways along the
box's thin side, and takes the closest solid surface (players and props don't
count). The wall is how the game knows whether a player is facing the ladder.
It also stops climbers drifting through the ladder, because climbing up pushes
them gently into it (the ladder models themselves have no collision).

For a free-standing ladder, put an invisible `StaticBody3D` with a thin box
shape behind it. With no wall at all, the ladder prints a warning and uses its
box's +Z side as the wall side.

### Controls (like Source / Garry's Mod)

What W and S do depends on where you're looking:

| Where you look | W | S |
|---|---|---|
| **Down** (more than 30°) | Climb down | Climb up |
| Ahead or up, **facing the ladder** (its wall) | Climb up | Climb down |
| Ahead or up, **facing away** from it | Step away and let go | Nothing |

| Other input | What happens |
|---|---|
| **A / D** | Shuffle sideways, at half speed. Shuffling out of the box lets go |
| Nothing pressed | Hang in place: no gravity on a ladder |
| **Jump** | Let go, pushed away from the wall |
| Climbing up past the top | You step over the edge onto the floor, whichever way you're facing |
| **Getting down from the top** | Either look down and walk off the edge holding **W**, or turn to face the wall and back off the edge holding **S** |
| Walking off the top facing out, looking ahead | You don't grab the ladder: you drop (fine on short ladders, but a long drop hurts) |
| At the bottom, on the floor | Walk away normally. W while facing the ladder starts climbing |

- **Fall damage:** being on a ladder stops your fall. Letting go counts the fall from there.
- **Werewolf:** same climb speed as everyone, so climbing doesn't give it away in the daytime.
- **Multiplayer:** nothing extra is sent. Each player moves themselves and positions are already synced.

### Where it lives in the code

| File | What it does |
|---|---|
| `scripts/world/ladder.gd` | `class_name Ladder extends Area3D`. When a player enters its box it sets `player.ladder`; when they leave it clears it. `get_top()` gives the height of the box's top. `get_wall_direction()` gives the flat direction into the wall (found once, on first use). |
| `scenes/world/ladder.tscn` | The zone: an `Area3D` (collision layer off, it only watches for players on layer 1) with a 0.8 × 3 × 0.4 m box. The box is **Local to Scene**, so each placed ladder gets its own copy. |
| `scripts/player/player.gd` | `_is_climbing()` decides each frame whether we climb. `_climb_ladder()` sets the climbing velocity. `_climb_direction()` turns W/S, the look angle and `_is_facing_ladder()` into up/down. |

Values you can tune at the top of `player.gd`:

| Value | Default | What it is |
|---|---|---|
| `climb_speed` | 200 units/s (5 m/s) | Source's ladder speed |
| `ladder_jump_speed` | 270 units/s | How hard jumping pushes you off |
| `LADDER_LOOK_DOWN_ANGLE` | 30° | Looking down further than this flips W and S |
| `LADDER_TOP_MARGIN` | 1 m | Feet this close to the box's top count as standing at the top, so W walks instead of climbing |
| `LADDER_REGRAB_TIME` | 0.3 s | After jumping off, how long before a ladder can catch you again |

### Tested

Headless, on the test tower inside the real map, with a script pressing the
keys. All 7 passed:

| Scenario | Result |
|---|---|
| Bottom, facing the ladder, W | Climbs up and steps onto the top |
| Bottom, facing away, W | Walks away, doesn't climb |
| Halfway up, facing away, W | Lets go, never goes up |
| Top: look down + W | Climbs all the way to the floor, no damage |
| Top: face the wall + S | Climbs all the way to the floor, no damage |
| Top, facing out, looking ahead, W | Drops off cleanly, doesn't get stuck at the top |
| Hanging sideways, jump | Pushed away from the wall |

Also checked: two placed ladders keep their own box sizes once Editable
Children is on.
