# World State — Version 25

Summary of the 3D scene saved to Roblox Cloud (`placeId: 87018390003252`, `universeId: 10795827498`).

## Exterior & Environment (`workspace.IceCreamWorld`)
- **Ground (`GrassBase`):** `780 × 4 × 820` stud grass plate (top at `Y = 0`), `Plastic` + `Studs`.
- **Main Road:** Blue-slate stud road (`28 × 0.5 × 480`, `Z = -240..+240`) with yellow dashes and sidewalks.
- **Mountains (`Mountains`):** 32 sharp 4-sided pyramidal peaks built with `CornerWedgePart`s (grey rock bases + white snow caps, all `Plastic` + `Studs`), arranged around the perimeter clear of both leaderboard walls and future plot expansion wings:
  - North ridge: `Z ≈ -318` (`X = -220..+220`)
  - South ridge: `Z ≈ +318` (`X = -220..+220`)
  - West ridge: `X ≈ -228` (`Z = -235..+235`)
  - East ridge: `X ≈ +228` (`Z = -235..+235`)
  - Plus 4 corner filler peaks.
- **Dual Road-End Leaderboards (`Landmarks`):**
  - `GlobalLeaderboards` at `Z = -240` (`52 × 24 × 4` dark-grey stud wall, `56 × 2.2 × 5` cap, side pillars): **MONEY** (`MostCashBoard`) & **SOLD** (`MostSoldBoard`), facing `+Z`.
  - `GlobalLeaderboards_South` at `Z = +240`: **TIME PLAYED** (`TimePlayedBoard`) & **ROBUX SPENT** (`RobuxSpentBoard`), facing `-Z`.

## Plots (`Plot_1`–`Plot_6`)
- West row (`X = -22, rotY = +90°`): `Plot_1 (Z=100)`, `Plot_2 (Z=0)`, `Plot_3 (Z=-100)`
- East row (`X = +22, rotY = -90°`): `Plot_4 (Z=100)`, `Plot_5 (Z=0)`, `Plot_6 (Z=-100)`

### Exterior per Plot
- Front windows (`8×8` recessed with dark-slate frames), wide open `12×12` doorway, 2 blocky stud bushes flanking the entrance, 2 roof chimneys, dark-slate `ICE CREAM FACTORY` marquee (`LightInfluence = 0`), and brown wood stud `[Player]'s Factory` sign.
- Long orange-wood stud walkway leading to a low 4-legged wooden `SaleCounter` with flat red stud tablecloth (no roofed stall).
- Tilted yellow-bordered `CUSTOMER SPEED` upgrade sign on the left and magenta `BILLBOARD / 2X SELL PRICE!` pad on the right.

### Starter Warehouse Interior (`56 W × 48 D × 22 H`)
- Dark slate `FloorBase` (`top = 0.12`) with non-overlapping `0.2`-stud lighter grey walkway tiles (`top = 0.32`: `Walkway_CenterZ`, `Walkway_CrossFront_L/R`, `Walkway_CrossBack_L/R`).
- Cool blue-grey walls, ceiling beams, rectangular `Neon` fluorescent fixtures, yellow/black hazard pillar at back-right corner.
- Left wall: 2 massive `12×14` recessed windows overlooking the snow-peak mountains; 3 tilted white memo notes (`TO-DO:`, `RECIPE`, `ORDER!`) with colored pins mounted on the solid center pier (`LeftWall_Mid`).
- Back wall: Elevated dark-charcoal 4-leg conveyor table with 4 white dashed L-corner squares, round wooden `MixingBowl` (`Add Base 0/5`) on left pedestal, separate 4-leg `OutputTray` on right, chunky cylindrical grey pipes with collars and small round red/blue valve caps, wall-mounted station labels + arrows, and orange-framed 4-quadrant Upgrade Board.
- Right wall: Two `10×12` boarded expansion doorways (`BoardedDoor_2`: `EXPAND: SPRINKLES $2K`, `BoardedDoor_3`: `REBIRTH OFFICE $100B`) with blue `BlueprintPoster` (`FACTORY PLAN` grid diagram) mounted cleanly between them.
- Clutter grounded flush on `FloorBase` (`bot = 0.12`): 5 stacked taped cardboard boxes (`BoxR1–R3`, `BoxL1–L2`), 2 blocky stud potted trees (`PottedTree_L`, `PottedTree_R`), wooden ingredient crate (`SupplyTub`), and `RebirthKiosk`.

## ServerStorage Templates
Zero expansion wings are spawned in `Workspace` at game start. Stored in `ServerStorage.TycoonTemplates`:
- `Wing_2_Sprinkles`
- `Wing_3_Smores`
- `Wing_4_DoubleChocolate`
- `Wing_5_LemonSorbet`
- `Wing_6_RaspberrySwirl`
- `Wing_7_VoidGalaxy`

*(Pending next pass: `RebirthOffice` template for `BoardedDoor_3`.)*
