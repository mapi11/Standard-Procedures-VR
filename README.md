<p align="center">
  <img src="assets/poster.png" width="240" alt="Standard Procedures VR">
</p>

<p align="center">
  <a href="https://github.com/mapi11/Standard-Procedures-VR/raw/refs/heads/main/Standard-Procedures-VR.zip"><img src="assets/download-gray-en.svg" width="236" alt="Download Standard-Procedures-VR.zip"></a><br>
  Extract the ZIP into your VR copy of the game, then run <code>StartVR.cmd</code>.
</p>

Play [Standard Procedures](https://store.steampowered.com/app/3585490/) in first-person PC VR. Aim with your hands, reload with both controllers, drag inventory items with a ray and use the game's physical grab system.

[Русская инструкция](Управление.md) · [Controls](#controls) · [Troubleshooting](#troubleshooting)

> **[Release 1.0.3](https://github.com/mapi11/Standard-Procedures-VR/releases/tag/v1.0.3)** · Unofficial PC VR mod. The ZIP contains the mod files only. No Git, Godot editor or build tools required.

## Gameplay

| Hand tracking | Reload and fire | Inventory |
| :--- | :--- | :--- |
| [![Hand tracking](assets/demos/hands.gif)](assets/demos/hands.gif)<br>Move and rotate each wrist independently. | [![Reload and fire](assets/demos/reload.gif)](assets/demos/reload.gif)<br>Seat a fresh magazine, rack the bolt and fire. | [![Inventory](assets/demos/inventory.gif)](assets/demos/inventory.gif)<br>Point at an item and hold the trigger to drag it. |

| Grenade throw | Melee | Recovery |
| :--- | :--- | :--- |
| [![Grenade throw](assets/demos/throw.gif)](assets/demos/throw.gif)<br>Pull the pin and release Grip during the swing. | [![Melee](assets/demos/melee.gif)](assets/demos/melee.gif)<br>Hold the trigger and swing your weapon to strike. | [![Recovery](assets/demos/healing.gif)](assets/demos/healing.gif)<br>Watch the red haze clear as your vision returns. |

| Hostage commands | Cash bag | VIP phone |
| :--- | :--- | :--- |
| [![Hostage commands](assets/demos/hostage.gif)](assets/demos/hostage.gif)<br>Signal the hostage to follow you out of the building. | [![Cash bag](assets/demos/cash.gif)](assets/demos/cash.gif)<br>Reach into the bag and take out a bundle of cash. | [![VIP phone](assets/demos/vip.gif)](assets/demos/vip.gif)<br>Dial the number from the note, then raise the phone to call. |


## Before you download

| What you need | Details |
| --- | --- |
| PC | VR-ready Windows 10 or 11 PC with Vulkan graphics support and the Steam version of Standard Procedures installed. Allow space for a second copy of the game. |
| Tested setup | Meta Quest 3, two tracked controllers, [Virtual Desktop](https://www.vrdesktop.net/) and VirtualDesktopXR (VDXR). The game runs on your PC. |
| Other headsets | [PICO 4 supports Virtual Desktop](https://store-global.picoxr.com/en/detail/1/3540). Standard-Procedures-VR has not been tested on PICO 4 or other OpenXR headsets. Button mappings, hand angles and pointer tracking may differ. |

## Install

1. **Find the game.** Close it. In Steam, open Library, right-click **Standard Procedures** and choose **Manage → Browse local files**. Confirm that you see `Standard_Procedures.exe`.
2. **Make a VR copy.** Copy the entire game folder to a separate writable location such as `D:\Games\SPVR`. Keep the original Steam installation for desktop play. Start with an unmodified copy. If you already have an `override.cfg` from another mod, keep it separate.
3. **Download [Standard-Procedures-VR.zip](https://github.com/mapi11/Standard-Procedures-VR/raw/refs/heads/main/Standard-Procedures-VR.zip).** The green **Code → Download ZIP** menu downloads a source archive with an extra folder.
4. **Extract directly into the VR copy.** Right-click the downloaded ZIP, choose **Extract All** and browse to the folder containing `Standard_Procedures.exe`. Select that folder as the destination, without adding a subfolder. Check that `StartVR.cmd` is next to the EXE.

Example layout (partial)

```text
D:\Games\SPVR\
├── Standard_Procedures.exe
├── Standard_Procedures.pck
├── StartVR.cmd
├── override.cfg
├── quest.gd
├── touch.gd
└── ... remaining game and mod files
```

## Connect and launch

1. Install Virtual Desktop from your headset's store and the [Virtual Desktop Streamer](https://www.vrdesktop.net/) on the PC. In Streamer, add the account you use on the headset.
2. Connect the PC to the router by Ethernet and use 5 GHz or 6 GHz Wi-Fi on the headset. Start Steam and Streamer. In Streamer's **Options**, choose **VDXR** for **OpenXR Runtime** if available.
3. Open Virtual Desktop in the headset, select your PC and check that you can see the Windows desktop. Wake both controllers.
4. Double-click **`StartVR.cmd`** in the VR copy. Use this launcher each time you want VR. The Steam Play button starts your original copy.
5. The menu appears on a virtual screen. Point at a button and press the trigger on that hand. Enter the practice range. **First-person VR starts once you control a character.** Face forward and click both sticks together to recenter.

## VR settings and team communication

- Stay near your starting position. Walking around your room can shift the camera away from your character. Face forward and click both sticks together to recenter.
- Servers with modded player limits can experience severe FPS drops.

In **Settings → Gameplay**, click VR Hands to switch between Adaptive (C, default) and Classic (A). Click Turn to cycle through 25% to 200% in 25% steps. Settings apply immediately and are saved in `SPVR.cfg` beside the game EXE. For manual edits, close the game and use `tracking_mode="adaptive"` or `"classic"` under `[hands]` and `turn_speed=1.0` under `[movement]` for 100%.

![VR Hands and Turn highlighted in Gameplay settings](assets/vr-settings.png)

Police: press X + Y together to switch between local voice and radio. Release both, then hold X + L3 to speak. Switch channels while not speaking. Incoming team pager messages appear automatically for gang members.

## Controls

Quest button names are used below. **L3** and **R3** mean pressing the left or right stick inward. **Grip** is the side button. **Trigger** is under your index finger. For combinations, hold the first button and press the second.

### Movement and menus

| Action | Input |
| --- | --- |
| Move / turn | Left stick to move, right stick left or right to turn. Look up or down with your head. |
| Sprint / walk / aim | Move forward and flick the right stick down to sprint. Flick up toward aim. Walking is the middle step. Hold for a second step. |
| Jump / crouch / stand up after a fall | A to jump. Hold B to crouch or get up. |
| Kick / fall into ragdoll | Tap L3 to kick. Hold L3 for 0.65 seconds to fall. |
| Reach while down | Both hands follow your controllers even with the triggers released. Aim a held pistol normally. Hold the trigger of an empty hand against a fixed surface to grab it. Release to let go. The game limits grabs on people and moving objects while down. |
| Recenter headset or menu panel | Face forward and click both sticks together. |
| Select / drag / scroll | Aim either ray. Press its trigger to select, hold to drag and release to drop. The white cursor turns gray while pressed. Scroll with the left stick. |
| Pause / buy / voice chat | Left Menu button / X + B / hold X + L3. |
| Hand signals and hostage commands | Hold Y, point the right stick at a command and release Y. Center the stick to cancel. |

### Hands and inventory

| Action | Input |
| --- | --- |
| Pick up / drop | Touch or look at a highlighted item within reach and squeeze Grip, then release. Tap Grip again to drop. Crouch and reach down for low items. |
| Grab a person or object | With an empty hand, hold the trigger at contact. Release to let go. |
| Inventory | Tap Y to open or close. B also closes it. Drag an icon onto a hand, quick slot or backpack. Moving the ray outside the panel cancels the drag. |
| Equip or stow in inventory | Point an empty hand at an item and squeeze that hand's Grip. Grip with an occupied hand stows its item. |
| Quick slots | Hold X, tilt the right stick up (1), right (2), down (3) or left (4), then release X. |
| Retrieve a matching magazine / stow an item | Tap R3. The game's context action chooses what to do. |
| Swap hands | X + R3. |
| Doors / lights | Look at the handle or switch. Tap Grip to push a door or X to toggle a light. X + left Grip pulls a door. |
| Other interactions | X + Grip to interact. Tap X for the secondary item action when no door or switch is targeted. X + A mounts or removes an attachment. |

### Weapons and tools

- **Gas mask.** Press the trigger on the hand holding the mask to equip it. X + A also works.
- **Beer.** Hold the case and press Grip near a visible bottle with your free hand. Press Grip near the cap to open it. X + A also works for both actions. Hold the bottle hand's trigger and tilt the bottom up to drink. Dizziness softens peripheral vision.
- **Handcuffs.** Hold the trigger on the cuff hand near the target and watch the progress bar. Medicine shows remaining uses in hand.
- **Fire or heal.** Use the trigger on the hand holding the item. Hold for medicine. Bring a scope to your eye with the controllers.
- **Reload.** Grip the magazine with your free hand and pull down about 8 cm. Bring a compatible magazine close to the socket, squeeze Grip and guide it in. Grip the bolt and pull it back about 7 cm along the weapon.
- **AKS grenade launcher.** Hold X before pressing the weapon trigger. For rifle fire use the trigger alone. Hold a VOG in the other hand and press Grip near the launcher loading point or use X + A.
- **RG.** Press Grip at the cylinder with an empty hand to open or close it. Load one VOG at a time with Grip at the open cylinder. X + A also toggles the cylinder with an empty hand or loads a held VOG.
- **RPG and Molotov.** Pull the RPG pin with the free hand's Grip, then press the weapon trigger. For a Molotov press Grip near the wick, then throw as usual. X + A with a free hand also prepares either item.
- **Belt-fed guns.** Grip the cover and lift it about 7 cm, or use X + A with a free hand. Insert the magazine, rack the bolt and lower the cover. X + A can remove a locked magazine before closing.
- **Saw.** Pull the starter about 10 cm with the free hand's Grip, or press X + A about once per second until it starts. Hold the saw trigger to cut. X + A stops the motor.
- **Melee.** Hold the weapon hand's trigger and swing. The game checks contact and speed.
- **Throw.** For a grenade, grip the ring with your free hand and pull it away about 9 cm first. Hold Grip on the throwing hand during the swing and release the button as you move toward the target. Keep hold of the controller.

### Mission actions

- **VIP call.** Follow the distance marker to the active point. Hold the phone and press X + A. Read the note, point at each digit and press the trigger. After dialing, press B and hold the phone hand's trigger until the call completes. Stay inside the point.
- **Cash.** SMOG can hold the bag hand's trigger to open the bag. Squeeze Grip near it with the other hand to withdraw a wad or deposit one you hold. X + A also works. Your own wallet works the same way without holding the trigger. Transfers are in steps of 250.
- **Hostage wallet.** X + A opens it. Drag with either trigger, hold left Grip to inspect, double-press the trigger to take an eligible item and press B to close.
- **Security cameras.** Select a feed with a ray and trigger. Pan with the left stick and zoom with the Grips.

## Multiplayer and limitations

Use `StartVR.cmd` for normal VR play. `SharedVR.cmd` (VR) and `Viewer.cmd` (desktop) enable experimental pose sharing between compatible clients. Neither is required for first-time setup.

The mod changes hand physics and interactions. Permission on public servers is unconfirmed. Test in the practice range first. For multiplayer, use a modded lobby or ask the host. Game updates and other mods can affect compatibility.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Windows cannot find the game | Extract the archive first. Check that the launcher and EXE are in the same folder and that Windows shows file extensions. |
| Black screen or desktop view only | Close the game. Reconnect in Virtual Desktop, check the OpenXR runtime and launch again with `StartVR.cmd`. Check that the original game starts normally. |
| Menu looks flat | Expected until you spawn. If it stays flat after spawning, check `spvr.log` for `SPVR: OpenXR ready` and `SPVR mode first person`. |
| Missing hands or rays | Wake both controllers, point them at the panel and recenter. Check `SPVR grip tracking L/R` in the log. On other headsets, check the OpenXR controller bindings. |
| No log or no SPVR entries | Check the VR folder is writable and contains `override.cfg`, `quest.gd` and the other scripts. Look for an extra nested ZIP folder. |

[Report a problem](https://github.com/mapi11/Standard-Procedures-VR/issues) with your game version, headset, runtime, steps to reproduce and relevant lines from `spvr.log` in the VR folder. Remove personal paths and player identifiers first.

## Update or uninstall

**Game updates.** Finish updating in Steam and run `StartVR.cmd`. The launcher checks the Steam EXE, PCK and three runtime DLLs and copies changed files into the VR folder. Local edits to these files will be overwritten. If Steam is missing, update manually by copying those files from Steam. After major updates, use a fresh copy and check mod compatibility.

**Update:** Close the game. To avoid stale scripts, make a fresh VR copy from the updated Steam installation and repeat the ZIP installation. Steam updates the original installation separately.

**Uninstall:** Return to the original Steam installation. If you made a dedicated VR copy, back up anything you want to keep and remove only that copy.

<p align="center">
  <a href="https://github.com/mapi11/Standard-Procedures-VR/raw/refs/heads/main/Standard-Procedures-VR.zip"><img src="assets/download-gray-en.svg" width="236" alt="Download Standard-Procedures-VR.zip"></a>
</p>

## License

The mod code and documentation are available under the [MIT License](LICENSE). The game, its assets, trademarks and the project artwork are excluded.
