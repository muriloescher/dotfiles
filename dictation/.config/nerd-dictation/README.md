# Nerd Dictation

`setup-nerd-dictation` manages the executable and model directories under this path.

Expected model layout:

- `~/.config/nerd-dictation/models/en`
- `~/.config/nerd-dictation/models/pt`
- `~/.config/nerd-dictation/models/de`

`~/.config/nerd-dictation/model` remains the default English-compatible path.

Hold `Super+N` in Alacritty to dictate in English. Release to paste the
transcript into the focused pane, then edit it or submit it yourself. Run
`setup-whisper-dictation` to install the local English Whisper model. If
Whisper has yet to be installed, the shortcut uses the smaller Vosk model
at `models/en-ptt`.

Dunst shows **Writing voice draft…** while Whisper transcribes and dismisses
the notification when it finishes.
