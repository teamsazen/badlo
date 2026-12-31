# Contributing to Badlo

Ideas, fixes and new features are welcome.

## Suggest a feature

[Open an issue](https://github.com/teamsazen/badlo/issues) and say what you want to do, why it helps, and how it would look. For anything bigger than a small fix, please do this before you write code.

## Send a pull request

1. Fork the repo and make a branch.
2. Change one thing, and keep it small.
3. Test it on a real iPhone, in light and dark mode. If you touched the keyboard, try it in another app too.
4. Open the pull request and fill in the form, with screenshots for anything you can see.

The checks must pass. Every pull request is reviewed by hand before it is merged.

## Keep the look and feel

- Colours come from `ios/Shared/Design/Tone.swift`, in light and dark.
- Movement follows the two arrows: things swap sideways, as in `Swap.swift`. Respect Reduce Motion.
- Use the system font, short plain words and one clear action per card.
- Leave typing to Apple's keyboard. Badlo only converts.

## Please don't

- Store or log messages, or send them anywhere except the AI the user chose.
- Add ads, trackers, accounts or outside libraries.
- Make the app bigger than 1 MB.
- Change the name, logo or icon (see [BRANDING.md](BRANDING.md)).
- Put an API key in the code, an issue or a screenshot.

## Report a problem

[Open an issue](https://github.com/teamsazen/badlo/issues) with the steps, what you expected, your iPhone and iOS version, and the app you were typing in. Leave out private messages.

By contributing, you agree that your work is shared under the [MIT License](LICENSE).
