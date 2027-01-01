# stay

Keeps you in a list of macOS apps. Switch to anything else and it sends you back.

> **Vibe coded.** Claude wrote all of this and I have not read the code.
> It has a few tests and I use it on my own Mac. Read it before you trust it.

## Install

Needs macOS and the Swift compiler (`xcode-select --install`).

    scripts/install.sh      # builds ~/.local/bin/stay

## Use

    stay WezTerm Obsidian 25                          # 25 min, back to the last listed app
    stay --else=hide Safari                           # no end, other apps get hidden
    stay --else='say no' --else=back WezTerm 1h       # any shell command, $STAY_APP is the app
    stay --grace=5s WezTerm                           # 5 s to peek before it reacts
    stay off

Ctrl+Option+Cmd+Escape ends it too. Only normal Dock apps are enforced.

## Limits

- It reacts after the switch, so the other app flashes briefly. No keys are blocked.
- Apps only, not windows or browser tabs.
- `--else=hide` can loop with the AeroSpace window manager: a hidden app gets focused
  again and again. Use `back` there.
