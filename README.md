# Overclocked

A shader pack for [Aetherion Core](https://github.com/NiceMan9018/aetherion-core) on Minecraft 1.21.1 (NeoForge). It is made for speed: soft shadows, clouds, light rays, reflections on water and glowing ores, also on older graphics cards.

![Overclocked at sunset, in both of its modes](docs/overclocked.jpg)
*Similarities on the left, Horizons on the right.*

> **Early test version.** Get the zip from the [releases page](../../releases).

**It only works with Aetherion Core.** It is written in Aetherion's own format, so Iris and OptiFine can't load it.

## Two modes

- **Similarities:** blocky clouds, close to Minecraft's own look
- **Horizons:** soft, realistic clouds

It is inspired by the look of Complementary Reimagined and Unbound. It contains none of their code and isn't connected to them.

## Speed

In our tests at 1080p on an NVIDIA RTX 4050 it ran about two and a half times as fast as Complementary. On a laptop from 2018 with built-in Intel graphics (UHD 620) it reached about 30 FPS.

## Install

1. Install [Aetherion Core](https://github.com/NiceMan9018/aetherion-core/releases) 0.1.0-beta or newer, without Sodium, Embeddium, Iris or Oculus.
2. Put `Overclocked.zip` into the `shaderpacks` folder, still zipped. Please use the zip from the releases page, not GitHub's "Download ZIP".
3. In the game, go to Options > Video Settings > Shaders and choose Overclocked Similarities or Overclocked Horizons.

Always update Aetherion Core and Overclocked together. If the game says that Overclocked needs a newer version of Aetherion, update Aetherion Core.

## Something looks wrong?

Try it without a shader pack first.

- **Only with Overclocked:** [report it here](../../issues/new/choose).
- **Also without it, or with other shader packs, or the game crashes:** report it to [Aetherion Core](https://github.com/NiceMan9018/aetherion-core/issues/new/choose).

Not sure? Report it here, and we'll find out.

## Known limits

- Distant Horizons is not supported.
- The first start takes longer, because the graphics driver has to prepare the shaders.

## License

[All Rights Reserved](LICENSE.txt). You may play with it, show it in videos, and include it unchanged in a modpack that credits it, but not share it in other ways or publish changed versions.

One function is adapted from MIT-licensed code by MJP: see [CREDITS.txt](CREDITS.txt).

Its code was written almost entirely by an AI assistant.
