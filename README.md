# SPVR Hands 1.2

> **Development build / Тестовая версия**
>
> This build is still in testing. Controls and installation steps may change.
>
> Мод в разработке. Управление и способ установки могут измениться.

Unofficial PC VR mod for **Standard Procedures**. Built for Meta Quest 3, Virtual Desktop and OpenXR. Requires the Windows game on Steam. Game files are not included.

## Installation

1. Close the game. Make a separate copy of the game folder for VR.
2. Download the mod using **Code → Download ZIP** and extract it. Open the extracted folder containing StartVR.cmd.
3. Copy the contents of that folder next to Standard_Procedures.exe in your VR copy. Keep the .gd files and override.cfg together. If another mod already uses override.cfg, stop and back it up before merging settings.
4. Start Steam, connect the headset through Virtual Desktop and run StartVR.cmd. The menu appears on a virtual screen. First-person VR starts when you control a character.

Use the original installation to play without the mod. To update the VR copy, close the game and replace the mod files with the new version.

## Quick controls

| Action | Quest controller |
| --- | --- |
| Move / turn | Left / right stick |
| Pick up | Grip near the object |
| Use held item | Trigger on the same hand |
| Inventory / gesture menu | Tap / hold Y |
| Menu and inventory | Aim either controller and press its trigger. Hold to drag, release to drop. |
| Pointer feedback | White when aiming, gray while pressed. Use the left stick to scroll. |
| Kick / fall into ragdoll | Tap / hold left stick click for 0.65 s |
| Reach while down | Hold either trigger and move that hand to a fixed surface. Release to let go. |
| Get up | B |
| Recenter | Click both sticks together |

## Установка на русском

1. Закрой игру и сделай отдельную копию папки Standard Procedures для VR.
2. На GitHub нажми **Code → Download ZIP**. Распакуй архив и открой папку с файлом StartVR.cmd.
3. Скопируй её содержимое прямо в папку с Standard_Procedures.exe в VR-копии. Если там уже есть override.cfg от другого мода, сохрани его и объедини настройки вручную.
4. Запусти Steam, подключи Quest 3 через Virtual Desktop и запусти StartVR.cmd. Меню откроется на виртуальном экране. После появления персонажа включится вид от первого лица.

[Полное управление на русском](Управление.md)

## Multiplayer

StartVR.cmd is the standard launcher. SharedVR.cmd and Viewer.cmd opt into experimental pose sharing between compatible VR and desktop clients. Check the rules of the server you join.
