# Sunscar for Windows x64

**Direct download (Windows x64):** [Sunscar-Windows-x64.zip](https://github.com/Vishalofficail5/Sunscar/releases/latest/download/Sunscar-Windows-x64.zip)

Extract the entire ZIP into a writable folder. Keep Sunscar.exe and Sunscar.pck
together. Double-click Sunscar.exe and choose Start. No installation is needed.
Use Windows x64 with OpenGL 3.3 support. The default window is 1280 by 720.

## Play

Move with WASD. Aim with the mouse. Use the left mouse button to attack or
hold for a heavy attack. Right-click to spin and press Space to dodge.
Use F1 for settings and key bindings.

Defeat Dusk Talon, then follow the pass right to the next gate. Each of the
ten passes has its own terrain and five runners that drop one healing material each.
Carry up to three. Press H while idle to heal 35% over 0.8 seconds. You can
take damage during the heal. The waterfall restores 50% once per attempt.
Touch the shrine before the gate to respawn there after death.
Death resets enemies, water and supplies. Each new pass starts with a fresh shrine.
The run goes through Dusk Talon, Bone Bellower, Brineback, Kilnfang,
Twin-Horn Matriarch, Mire Leviathan, Cinderwing, Blight Stalker,
Skybreaker Titan, The Sun Eater and Void Regent.

## Saves and troubleshooting

The shrine checkpoint now persists across sessions in Godot's Sunscar user
folder (`user://sunscar_route.json`) under %APPDATA%\Godot\app_userdata.
Clearing Void Regent clears the route save so the next run starts at Dusk Talon.
Profile and settings files use the same folder. The development launcher uses
a separate local profile under .tools/profile.
If the game fails to open, extract both game files again and check the
graphics driver. See RELEASE.md for build notes.
