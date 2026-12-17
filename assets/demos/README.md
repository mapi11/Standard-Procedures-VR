# Gameplay clips

Record one complete action per clip. Aim for 4–6 seconds, 16:9, 640 × 360 px, 12–15 fps and under 3 MB per GIF. Leave a short pause at both ends. Keep the relevant HUD in frame. Hide player names and private notifications.

| File | Shot |
| --- | --- |
| hands.gif | Pick up an item and swap hands with X + R3. |
| reload.gif | Remove a magazine, insert another and rack the bolt. |
| inventory.gif | Open inventory and drag an item to a quick slot. |
| interaction.gif | Open a door and toggle a light. |
| throw.gif | Pull a grenade pin and throw. |
| melee.gif | Hold the trigger and land a melee hit. |
| healing.gif | Show a bandage and the progress bar completing. |
| ragdoll.gif | Fall, grab a fixed surface and get up. |
| vip.gif | Show the marker, keypad and call. |

Save the finished GIFs here using the exact lowercase filenames above. Keep source videos outside the repository. Run the following in PowerShell from the repository root before committing.

```powershell
./assets/demos/update.ps1
git diff -- README.md Управление.md
```

The script updates only the marked sections of both guides. Missing clips are skipped. Edit captions in update.ps1. Stage the GIFs and both guides together. No ZIP rebuild is needed for documentation changes.
