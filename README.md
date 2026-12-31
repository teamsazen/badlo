<div align="center">
  <p><img src="design/icon/badlo.svg" alt="Badlo app icon: two white arrows passing each other on blue" width="112" height="112"></p>
  <h1>Badlo</h1>
  <p>Type Roman Urdu on Apple's own keyboard and send it in simple English.<br>For iPhone, with your own Claude or OpenAI API key.</p>
</div>

<p align="center"><img src=".github/readme/01.jpg" alt="A Roman Urdu message typed on Apple's keyboard." width="25%"><img src=".github/readme/02.jpg" alt="The Badlo keyboard reading the message." width="25%"><img src=".github/readme/03.jpg" alt="The first screen of the app with a converted message and the Undo and Redo buttons." width="25%"><img src=".github/readme/04.jpg" alt="The Badlo keyboard after Undo, with the sender's own words back in the field." width="25%"></p>

## Features

- **Apple's keyboard stays**: type as always, Badlo only does the converting
- **Works in any app** that allows other keyboards
- **Sounds like a person**: short, everyday English that keeps your tone
- **Comes back by itself**: English replaces the text and Apple's keyboard returns
- **Undo and Redo**, without asking the AI again
- **Your choice of AI**: Claude or OpenAI, and which model
- **Light and dark**, following your iPhone
- **Nothing is saved**, so the app doesn't grow as you use it

## At a glance

- **Size:** about 0.8 MB installed
- **Needs:** iPhone with iOS 26 or later, and internet to convert
- **Claude models:** Opus 5.6, Sonnet 5.6 (the usual choice) and Haiku 5.5
- **OpenAI models:** GPT-6.3 Astra, GPT-6.2 Sol, GPT-6.1 Terra and GPT-6 Luna
- **Cost:** you pay Anthropic or OpenAI for what you use, through your own API key
- **Made with:** Swift and SwiftUI, no outside libraries
- **No** ads, trackers or account

## How to use it

1. Type in Roman Urdu.
2. Hold the globe key and choose **Badlo**.
3. Read the English and send it. Open Badlo again to undo.

## Set up

1. Choose Claude or OpenAI in the app, add your API key and pick a model.
2. In Settings, turn on the Badlo keyboard and **Allow Full Access**, so it can reach the internet.

## Privacy

Badlo never stores messages. Undo and Redo work from memory and are gone when iOS
closes the keyboard. API keys stay in the iPhone's Keychain. The text in a field
is sent to the company you chose, Anthropic or OpenAI, when Badlo converts it, and
their own data rules apply. Don't open Badlo on passwords or bank details.

## Build

Needs Xcode 26 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

1. `cd ios && xcodegen generate`
2. Open `Badlo.xcodeproj`, choose your team and run it on an iPhone.

## Contributing

Suggest a feature or send a pull request that fits the look of the app. See
[CONTRIBUTING.md](CONTRIBUTING.md). Every pull request is checked by hand before
it is merged.

## License & Branding

The code is under the [MIT License](LICENSE): use it, change it and share it, also
commercially, as long as you keep the copyright and license notice as credit.

The Badlo name, logo and app icon are not included. If you publish or sell your own
version, give it your own branding. See [BRANDING.md](BRANDING.md).
