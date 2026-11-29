# Gigolo Remake

A remake of *Gigolo*, a 1982 Atari 2600 memory-and-evasion game, built in Lua for the TIC-80 fantasy console. The remake keeps the original's core loop of memorizing, budgeting, and dodging, while rebuilding it with new art, smarter enemies, and a censored version of the original's adult-themed scene so it works as a classroom project.

**[Play it in your browser](https://moon-lilies.github.io/gigolo-remake/)** (arrow keys to move, Z and X for the A and B buttons)

![Gameplay screenshot](screenshot-gameplay.png)

Project for a games systems course (CS 86), built with a partner. Educational project; not affiliated with the original game's publisher.

## About the original

*Gigolo* (American Multiple Industries, 1982) is an adult-themed Atari 2600 game in which the player walks a neighborhood, memorizes which houses seven visitors enter, and tries to visit them while managing money and avoiding a patrolling police officer and a mugger. Underneath its subject matter, it is a game about memory, resource management, and pursuit, which is what we set out to preserve.

## How the remake plays

1. **Memorize.** Seven characters leave the jail one at a time and walk into seven of the twelve houses. The houses flash briefly as they enter, which is easier to see than the original's low-contrast colors.
2. **Get cash.** Walk into the ATM for $55 at a time, up to $220. Each house visit costs $20.
3. **Visit.** Walk into the door of a house that has someone inside, then alternate UP and DOWN to score bonus points during a short mini-game. The original's explicit scene is replaced with a censored screen.
4. **Stay out of trouble.** Entering an empty house, repeating a visit, or running out of cash makes you fall down and brings the police after you. Carry more than $100 and a mugger comes out of the jail, takes your cash, and docks your score.
5. **Survive.** You have three turns. Visit all seven characters in a round to win a bonus.

You can hold A or B to run, which lets you outrun the mugger but not the police unless you're careful.

## Design choices

- **Keep the essence, change the content.** The goal was to preserve the game as a historical artifact without recreating its explicit content. The remake keeps the premise and the mechanics and censors the scene, rather than turning it into a different game.
- **Make it more playable.** Playtesters struggled to avoid the police, so the chasing officer moves at the player's running speed, and the stun when you enter a wrong house is what lets him catch up. The police chase you only after a mistake, which makes the first minutes less punishing.
- **Replace the manual.** Original Atari cartridges came with a paper manual, so the remake has a "How to play" screen.

The full design write-up, written together with my partner, is in [`writeup/README.md`](writeup/README.md).

## Technical highlights

- **Pathfinding.** The playfield is divided into a grid, and the police and mugger use breadth-first search to build a distance field to the player, then walk downhill through that field so they follow the streets around houses instead of bumping into walls.
- **Collision.** Houses, the jail, and the ATM are sprites with rectangular hitboxes, and invisible door sprites trigger game logic when entered. The same barriers surround the neighborhood.
- **Game state.** The game is a state machine covering the title screen, rules, intro, play, visit mini-game, arrest, victory, and game over, with the tuning constants (speeds, costs, timers, scores) grouped at the top of the file.
- **Structure.** Written in about 1,000 lines of Lua using the `middleclass` and `std.strict` libraries, and bundled into a single exported file with `amalg` for the web build.

## Tech stack

Lua, TIC-80, middleclass, std.strict, amalg

## Running it

The easiest way is the browser link above. To run it locally in TIC-80:

```bash
cd game
tic80 --fs .
```

Then, at the TIC-80 prompt, type `load game.lua` and `run`.

To rebuild the web export after changing the game:

```bash
cd game
amalg.lua -o exported_game.lua middleclass std.strict -s game.lua
tic80 --fs .
```

Then, in TIC-80, run `load exported_game.lua` and `export html remake.zip`, unzip the result, and copy `index.html`, `cart.tic`, `tic80.js`, and `tic80.wasm` into `docs/`.

## Project structure

| Path | Contents |
| --- | --- |
| `game/game.lua` | Full game source |
| `game/exported_game.lua` | Source bundled with its libraries for export |
| `game/cart.tic` | TIC-80 cartridge |
| `game/middleclass.lua`, `game/std/` | Third-party libraries |
| `docs/` | Browser build served on GitHub Pages |
| `writeup/README.md` | Design write-up |

## My role

My partner and I chose the game together. She set up much of the sprite and tile framework and wrote the first full draft of the write-up. I wrote the majority of the code, including the pathfinding AI for the police and mugger, all of the button mapping and interactivity, and the debugging, and I edited and refined the write-up into its final form. The general framework was a joint starting point, and I built it up into the finished game.

## Credits

Built by studying the original game in an emulator and a gameplay video, using TIC-80 tutorials from the course and the Wikipedia article for background. The `middleclass` and `std.strict` libraries are open source.
