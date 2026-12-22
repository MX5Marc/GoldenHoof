# Golden Hoof 1.0.0.0

[Illustrated player guide](docs/Golden-Hoof-Player-Guide.pdf) · [Derwen Modding downloads](https://github.com/MX5Marc/Derwen-Modding-Downloads/releases)

**Mod for Farming Simulator** · FS25 · PC

Put a harvested maize field or a young winter cereal crop to work between harvests. Move sheep and goats by livestock trailer, or use temporary electric fencing to give sheep a strip of leafy oilseed radish.

### Move your flock

Drive a compatible livestock trailer onto a suitable field you own. Press **R** when the field prompt appears. The flock uses the field boundary. Watch the grazing display and return with an empty trailer to collect the animals. Milk and wool production stay at the husbandry.

### Choose the right cover

- **Winter wheat, barley and oats** can be grazed from September to January on the northern calendar while the growth stage allows. The flock eats weeds first. Staying too long can damage the crop.
- **Harvested maize** provides less feed. The cut stalks stay visible.
- **Leafy oilseed radish** needs a temporary fence and a sheep-only load. Newly sown cover is too young.

### Set up a strip

Equip the **Golden Hoof Fence Post** from the shop. Aim at the field boundary and use the primary action at both ends of a dividing line. The secondary action cancels an unfinished line or removes a nearby fence where permitted. Unload in the strip you want to graze. Fence editing is available to the local host.

### Install

Download **`FS25_DM_GoldenHoof.zip`** from **Assets**. Keep it zipped in `Documents/My Games/FarmingSimulator2025/mods`. Select **Golden Hoof** when you load your save.

The illustrated **`Golden-Hoof-Player-Guide.pdf`** is a separate download. Only the mod ZIP goes in the mods folder.

Electric fence model by Eire Agri Modding.

### Use and sharing

You can play, make private edits and share gameplay videos. Multiplayer use is welcome where supported. Please share the official download link. Get written permission before redistributing files, publishing edits, bundling the mod with a map or reusing scripts or assets. Third-party rights remain in place.

Read the [Derwen Modding Licence v1.0](LICENSE.txt) or see the end of `modDesc.xml` in the ZIP.

## Packaging

From the repository root, run `git archive --format=zip -o ../FS25_DM_GoldenHoof.zip HEAD`. The archive contains the game files with `modDesc.xml` at the root. Upload the PDF separately.

The 1.0.0.0 package passed 14 of 15 GIANTS Test Runner 0.9.24 groups with zero package warnings. PublicLuaCheck flagged 218 protected calls. These remain in place to handle failures, including errors from optional integrations. The checks included GIANTS Editor 10.0.14. Gameplay testing remains separate.
