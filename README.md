# Friday Night Funkin' - VibeCode Engine v0.0.1

A vibecoded FNF engine, based on Psych Engine 0.7.3 (template with mobile support).

Status: early version, build not tested yet.

## VibeCode features
* **Vibe Meter**: hit 25 notes without missing to enter VIBE MODE (color-cycling meter and HUD beat bump). Visual only. Toggle it in Visuals and UI. Lua/HScript callback: `onVibeMode`.
* **Vibe Trail**: afterimages behind your character during VIBE MODE. Toggle it in Visuals and UI.
* **Vibe Streak**: current and best streak under the meter, saved per song and difficulty when you finish a song.
* **Ghost Race**: race your own best run. A live +/- shows your score against it, second by second. Saved per mod, song, difficulty and playback rate when you finish a song. Off in Botplay, Practice and charting.
* **Song Map**: a timeline in the pause menu with your progress and a red mark for each place you missed.
* **Potato Mode**: one switch in Graphics for low-end phones. It also turns on GPU Caching to save RAM. Turning it off restores your previous settings.
* **AI Coach**: tips in the pause menu about your weakest arrow and early or late hits. It is rule-based and runs on your device, not a language model.
* **VBC charts**: a compact binary chart format. Use **Save VBC** in the Chart Editor, or run `python tools/json2vbc.py chart.json`. Put `name.vbc` where `name.json` would go; if both exist in the same place, `.vbc` wins, so re-export after editing the JSON. `events.json` can stay as it is. It shrinks files only: note count is still limited by your device's RAM.

* **Video Rendering (beta)**: turn on **Render Video** in Options > Video Rendering, then play a song from Freeplay. Botplay plays it and the video is saved in `renders/`, without audio. Desktop needs FFmpeg; Android uses the phone's encoder. **Half Resolution** gives 360p instead of 720p. Turn the option off to play normally.

* **VibeBot**: an offline chat bot, opened with **CHAT BOT** in the main menu. It is scripted, not a real AI: replies are mixed from prewritten parts, giving over 100,000 combinations.

* **Psych 1.0 charts** (`psych_v1`) load directly. Custom events, characters and stages used by a chart still need their mod files.
* **Song search**: **SEARCH** in Freeplay (or press F).
* **Cutscene Editor**: in the editor menu. Keyframe the position, size, rotation and fade of BF, GF, the opponent and the camera. Play the song once first so the editor uses it. It saves `cutscene.json` and plays before the countdown; tap to skip.
* **Part Animator**: in the editor menu. Build animations from the loose parts of a sprite atlas, with layers, keyframes, tweening, pivots and undo. Put `spritemap1.json` + `spritemap1.png` in `mods/images/cutscene_parts/<name>/`; add `Animation.json` (compact Adobe Animate export) to import its symbols. Saved animations can be placed in the Cutscene Editor with ADD ANIM.

## Performance
* Rating, combo and number pop-ups are recycled instead of being created and destroyed on every hit.

## Template Credits:
* Ali Alafandy - Templator.

## Mobile Credits:
* Lily - Head Porter and linc_luajit-rewriten.
* Karim - Second Porter.
* Moxie - Helper.

### Mobile Special Thanks
* MAJigsaw77 - Author of old mobile controls, new storage stuff and FlxRuntimeShader.
* FutureDorito - iOS Helper.
* Sector - Touch Pad Artist.

## Psych Credits:
* Shadow Mario - Programmer
* Riveren - Artist

### Psych Special Thanks
* bbpanzu - Ex-Programmer
* Yoshubs - Ex-Programmer
* SqirraRNG - Crash Handler and Base code for Chart Editor's Waveform
* KadeDev - Fixed some cool stuff on Chart Editor and other PRs
* iFlicky - Composer of Psync and Tea Time, also made the Dialogue Sounds
* PolybiusProxy - .MP4 Video Loader Library (hxCodec)
* Keoiki - Note Splash Animations
* Smokey - Sprite Atlas Support
* Nebula the Zorua - some Lua reworks
* superpowers04 - LUA JIT Fork
_____________________________________

# Features

## Attractive animated dialogue boxes:

![](https://user-images.githubusercontent.com/44785097/127706669-71cd5cdb-5c2a-4ecc-871b-98a276ae8070.gif)


## Mod Support
* Probably one of the main points of this engine, you can code in .lua files outside of the source code, making your own weeks without even messing with the source!
* Comes with a Mod Organizing/Disabling Menu.


## Atleast one change to every week:
### Week 1:
  * New Dad Left sing sprite
  * Unused stage lights are now used
  * Dad Battle has a spotlight effect for the breakdown
### Week 2:
  * Both BF and Skid & Pump does "Hey!" animations
  * Thunders does a quick light flash and zooms the camera in slightly
  * Added a quick transition/cutscene to Monster
### Week 3:
  * BF does "Hey!" during Philly Nice
  * Blammed has a cool new colors flash during that sick part of the song
### Week 4:
  * Better hair physics for Mom/Boyfriend (Maybe even slightly better than Week 7's :eyes:)
  * Henchmen die during all songs. Yeah :(
### Week 5:
  * Bottom Boppers and GF does "Hey!" animations during Cocoa and Eggnog
  * On Winter Horrorland, GF bops her head slower in some parts of the song.
### Week 6:
  * On Thorns, the HUD is hidden during the cutscene
  * Also there's the Background girls being spooky during the "Hey!" parts of the Instrumental

## Cool new Chart Editor changes and countless bug fixes
![](https://github.com/AliAlafandy/FNF-PsychEngine-0.7.3-Template/blob/main/docs/img/chart.png?raw=true)
* You can now chart "Event" notes, which are bookmarks that trigger specific actions that usually were hardcoded on the vanilla version of the game.
* Your song's BPM can now have decimal values
* You can manually adjust a Note's strum time if you're really going for milisecond precision
* You can change a note's type on the Editor, it comes with five example types:
  * Alt Animation: Forces an alt animation to play, useful for songs like Ugh/Stress
  * Hey: Forces a "Hey" animation instead of the base Sing animation, if Boyfriend hits this note, Girlfriend will do a "Hey!" too.
  * Hurt Notes: If Boyfriend hits this note, he plays a miss animation and loses some health.
  * GF Sing: Rather than the character hitting the note and singing, Girlfriend sings instead.
  * No Animation: Character just hits the note, no animation plays.

## Multiple editors to assist you in making your own Mod
![Screenshot_3](https://user-images.githubusercontent.com/44785097/144629914-1fe55999-2f18-4cc1-bc70-afe616d74ae5.png)
* Working both for Source code modding and Downloaded builds!

## Story mode menu rework:
![](https://i.imgur.com/UB2EKpV.png)
* Added a different BG to every song (less Tutorial)
* All menu characters are now in individual spritesheets, makes modding it easier.

## Credits menu
![Screenshot_1](https://user-images.githubusercontent.com/44785097/144632635-f263fb22-b879-4d6b-96d6-865e9562b907.png)
* You can add a head icon, name, description and a Redirect link for when the player presses Enter while the item is currently selected.

## Awards/Achievements
* The engine comes with 16 example achievements that you can mess with and learn how it works (Check Achievements.hx and search for "checkForAchievement" on PlayState.hx)

## Options menu:
* You can change Note colors, Delay and Combo Offset, Controls and Preferences there.
 * On Preferences you can toggle Downscroll, Middlescroll, Anti-Aliasing, Framerate, Low Quality, Note Splashes, Flashing Lights, etc.

## Other gameplay features:
* When the enemy hits a note, their strum note also glows.
* Lag doesn't impact the camera movement and player icon scaling anymore.
* Some stuff based on Week 7's changes has been put in (Background colors on Freeplay, Note splashes)
* You can reset your Score on Freeplay/Story Mode by pressing Reset button.
* You can listen to a song or adjust Scroll Speed/Damage taken/etc. on Freeplay by pressing Space.
* You can enable "Combo Stacking" in Gameplay Options. This causes the combo sprites to just be one sprite with an animation rather than sprites spawning each note hit.
