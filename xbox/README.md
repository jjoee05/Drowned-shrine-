# Putting the game on an Xbox

1. On the phone open https://github.com/jjoee05/Drowned-shrine-/releases/tag/xbox-latest and download the files. All six the first time, then only `DrownedShrine.msix`.
2. On the Xbox, in Developer Mode, turn on Remote Access in Dev Home and note the address.
3. On a device on the same network, open that address and press Add.
4. Choose `DrownedShrine.msix`, then Next, and add all the `.appx` files as dependencies. Press Start.
5. In Dev Home, highlight the game, press the View button, open View details and set App type to **Game**. **This matters a lot:** Microsoft gives apps 1 GB of memory and a share of 45% of the graphics chip, and games 5 GB and full access.
6. Launch it from Dev Home.

If a newer version refuses to install, uninstall the old one first.

## Measuring speed on the console

- Tap **View** (the button with two squares) to show the frame-rate meter.
- **Hold View for 2 seconds** to run the benchmark. It visits all five places in about a minute, then shows a table. Photograph it and send it to the PM.
