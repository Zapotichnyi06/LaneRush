# Lane Rush

Lane Rush is my iOS arcade racing prototype built with Swift, UIKit and SceneKit.

The idea is simple: the player drives through fast road environments, changes lanes, avoids traffic, collects coins and tries to beat the best score. I wanted the project to feel like a compact mobile game prototype with a working loop, garage, shop, sound and different driving scenes.

## Features

- 3D driving scene built with SceneKit
- lane-based controls
- traffic obstacles and collision handling
- score, distance, speed and coins during a run
- restart flow after game over
- garage with multiple vehicles
- vehicle purchases and selected car persistence
- scene shop with different environments
- nitro purchase and upgrades
- menu and gameplay music settings
- local best score saving
- Game Center leaderboard support

## Environments

The game currently includes several driving locations:

- Autobahn
- Metro Line
- Industrial Zone
- Neon Tunnel

Each scene has its own mood, lighting and road-side details.

## Tech Stack

- Swift
- UIKit
- SceneKit
- GameKit
- Xcode

## How to Run

1. Open `LaneRush.xcodeproj` in Xcode.
2. Select an iPhone simulator or a real iPhone.
3. Build and run the project.

For Game Center features, use a real device or a simulator/account setup that supports Game Center authentication.

## Current Status

This is a playable prototype. The main gameplay loop is already in place: start a run, dodge traffic, earn coins, lose on collision, restart and improve the score.

The project is still open for future improvements like more polished UI, more vehicles, additional environments, missions, upgrades and better visual effects.
