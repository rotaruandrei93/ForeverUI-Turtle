Pieces cut from DragonUI (https://github.com/NeticSoul/DragonUI, and EvilTactician's edition of it,
https://github.com/EvilTactician/wow-addon-DragonUI), MIT License, Copyright (c) 2026 NeticSoul and DragonUI contributors.
The artwork itself is World of Warcraft interface art, (c) Blizzard Entertainment.

- `plate-back`, `plate-rim`: `Textures/Nameplates/Retail/nameplate-bake.blp`
- `levelup-shade`: `Textures/NewLevelUp/levelup.blp`; `levelup-line`: `Textures/NewLevelUp/levelup_retail.tga`
- `swing-*`: `Textures/SwingTimer`; `resource-*`: `Textures/PersonalResource`; `minimap-square`: `Textures/Minimap/forever_square_frame.tga`
- `map-pins`: `Textures/WorldMap/mappins.blp`
- `newitem-*`: `Textures/UI/bagster-newitem-*.tga`; `dragonbreath`, `eye`, `battleground-*`: `Textures/Micromenu`
- `dial`, `minimap-rounded`: `Textures/Minimap/forever_*`; `pvp`: `Textures/UnitFrames/pvpforever.blp`; `level`: `Textures/UnitFrames/Forever/Level.blp`
- `compact-*`: `Textures/UnitFrames/Compact/Forever`; `power-fx`: `PlayerFrameFX.blp`; `cast-*`: `Textures/Castbar`; `marker`: `Textures/Nameplates/target-marker.tga`

`src/MinimapExtras.lua`, `UnitExtras.lua`, `Compact.lua`, `Casting.lua`, `KeyBind.lua`, `AddOnList.lua`, `BagExtras.lua`, `Services.lua`,
`Fading.lua` and `Layouts.lua` bring over what DragonUI's modules of the same purpose do, written anew for the 1.12 client.
`src/Dragons.lua` follows `modules/gamemenu_dragons.lua`, `src/NewItems.lua` the look of `modules/bags_newitems.lua`.
`src/Effects.lua` also follows DragonUI's timings and layout for the combo points, the level-up banner and the nameplates.
