# Garmin Minigolf

A top-down minigolf game for the Garmin Forerunner 965, written in Monkey C (Connect IQ).
Nine holes, par 27, with blocks, doglegs, sand, water and windmills.

## Controls
| Action | Buttons | Touch |
|---|---|---|
| Aim | hold UP / DOWN | drag backwards |
| Shoot | START to begin the power meter, START again to hit | let go |
| Cancel a shot | BACK | drag back to where you started |
| Next hole | START | tap |
| New round | hold UP, then confirm | |
| Quit | BACK | |

Your round is saved as you play, so you can quit and carry on later.

## Build and run
1. Install the Connect IQ SDK with Garmin's SDK Manager and download the Forerunner 965 device.
2. In VS Code, install the *Monkey C* extension and run **Monkey C: Generate a Developer Key**.
3. Open this folder and press F5 to start it in the simulator.
4. For the watch: run **Monkey C: Build for Device**, then copy the `.prg` to `GARMIN/APPS` over USB.

Keep the developer key out of the repository.
