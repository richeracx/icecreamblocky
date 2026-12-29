# My Ice Cream Factory (Roblox)

Roblox tycoon game inspired by *My Cookie Factory*, re-themed to ice cream with a classic **stud-textured industrial factory** aesthetic.

- **Roblox Place ID:** `87018390003252`
- **Universe ID:** `10795827498`
- **Latest Saved Cloud Version:** Version `25` (Team Create)

## Project Structure (Rojo-compatible)

```text
default.project.json
src/
├── ReplicatedStorage/
│   └── IceCreamShared/
│       ├── BigNumber.luau            # Big-number formatting (K..Dd)
│       ├── GameConfig.luau           # Flavors, upgrades, pricing, monetization stubs, flags
│       └── Remotes.model.json        # RemoteEvents: StateUpdate, ActionRequest, OpenUI, Notify, VFXEvent
├── ServerScriptService/
│   ├── ConeBuilder.luau              # Procedural ice cream cone / mutation builder
│   ├── NPCBuilder.luau               # Real R15 animated NPC rigs (customers, workers, restockers, manager)
│   └── GameServer.server.luau        # Server-authoritative loop, DataStore, stealing, rebirth, expansions
└── StarterPlayer/
    └── StarterPlayerScripts/
        └── GameClient.client.luau    # Client HUD, shop, flavor index, VFX, notifications
world/
└── WORLD_STATE.md                    # Exact Version 25 3D world layout, coordinates & polish log
```

## Key Features
- Single-floor `56 × 48 × 22` industrial stud warehouse per plot (`Plot_1`–`Plot_6`)
- Classic `Enum.Material.Plastic` + native `Studs` aesthetic across walls, floors, road, trees, crates, and snow-peak mountains
- Dynamic single-floor expansion system: only Starter Warehouses exist in `Workspace` at start; locked rooms stay in `ServerStorage.TycoonTemplates` (`Wing_2_Sprinkles` through `Wing_7_VoidGalaxy`)
- Real R15 Roblox characters using `Humanoid:MoveTo` with outfits/accessories (customers, greedy customers, scoopers, restockers, managers)
- Upgrades, Golden/Rainbow mutations, Flavor Index, stealing/raiding, Rebirth/Investors, DataStore saving (`USE_DATASTORE_IN_STUDIO = false` in Studio), physical leaderboards, and monetization stubs

## Note About the `.rbxl` World File
This repo versions all Luau scripts, RemoteEvent definitions, Rojo project config, and world layout documentation. The 3D scene itself is saved in **Roblox Cloud (Place `87018390003252`, Version 25)** because Roblox Studio MCP saves to Team Create / Cloud rather than exporting a local binary `.rbxl`.

If you want the binary place file tracked here too, open the place in Roblox Studio and choose **File → Save to File As...** into this folder as `MyIceCreamFactory.rbxl`, then commit and push.
