# `StradaGUI::Raylib`: raylib for Strada

Hardware-accelerated 2D & 3D game engine bindings for Strada via [raylib](https://www.raylib.com/).

```strada
use StradaGUI::Raylib;    # lib/StradaGUI/Raylib.strada
```

## Build & Run

```sh
make all test
./examples/starfighter
./examples/cube3d
```

Includes windowing, 2D shapes & sprites (`Texture2D`), 2D/3D cameras & primitives, keyboard/mouse/gamepad input, collision helpers, and procedural synth audio (`gen_beep_sound`).
