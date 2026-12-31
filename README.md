<div align="center">
  <p><img src=".github/readme/icon.svg" alt="Badlo app icon: two white arrows passing each other on blue" width="112" height="112"></p>
  <h1>Badlo</h1>
  <p>Type Roman Urdu on Apple's own keyboard and send it in simple English.<br>For iPhone, with your own Claude API key.</p>
</div>

<p align="center"><img src=".github/readme/01.jpg" alt="A Roman Urdu message typed on Apple's keyboard." width="25%"><img src=".github/readme/02.jpg" alt="The Badlo keyboard reading the message." width="25%"><img src=".github/readme/03.jpg" alt="The first screen of the app with a converted message and the Undo and Redo buttons." width="25%"><img src=".github/readme/04.jpg" alt="The Badlo keyboard after Undo, with the sender's own words back in the field." width="25%"></p>

## Features

- **Apple's keyboard stays**: type as always, Badlo only does the converting
- **Works in any app** that allows other keyboards
- **Sounds like a person**: short, everyday English that keeps your tone
- **Comes back by itself**: English replaces the text and Apple's keyboard returns
- **Undo and Redo**, without asking Claude again
- **Nothing is saved**, and the app is under 1 MB · iOS 26 and up

## How to use it

1. Type in Roman Urdu.
2. Hold the globe key and choose **Badlo**.
3. Read the English and send it. Open Badlo again to undo.

## Set up

1. Add your Claude API key in the app.
2. In Settings, turn on the Badlo keyboard and **Allow Full Access**, so it can reach Claude.

## Privacy

Messages are never stored. Undo and Redo work from memory and are gone when iOS
closes the keyboard. The API key stays in the iPhone's Keychain. The text in a
field is sent to Anthropic when Badlo converts it, so don't open Badlo on
passwords or bank details.

## Build

Needs Xcode 26 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

1. `cd ios && xcodegen generate`
2. Open `Badlo.xcodeproj`, choose your team and run it on an iPhone.
