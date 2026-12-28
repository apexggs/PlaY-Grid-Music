<div align="center">

<img src="docs/readme/banner.svg" width="100%" alt="PlaYGrid Music: open source desktop music player by Apex ggs">

<img src="https://readme-typing-svg.demolab.com?font=Figtree&weight=700&size=24&duration=2600&pause=900&color=22D3EE&center=true&vCenter=true&width=720&lines=YouTube+Music+streaming;Word-by-word+synced+lyrics;AutoMix%2C+crossfade+and+equalizer;Listen+together+with+friends" alt="Streaming, synced lyrics, AutoMix, equalizer and group listening">

[![Stars](https://img.shields.io/github/stars/apexggs/PlaY-Grid-Music?style=for-the-badge&color=facc15&labelColor=0a0a0a)](https://github.com/apexggs/PlaY-Grid-Music/stargazers)
[![Forks](https://img.shields.io/github/forks/apexggs/PlaY-Grid-Music?style=for-the-badge&color=22d3ee&labelColor=0a0a0a)](https://github.com/apexggs/PlaY-Grid-Music/forks)
[![Issues](https://img.shields.io/github/issues/apexggs/PlaY-Grid-Music?style=for-the-badge&color=f472b6&labelColor=0a0a0a)](https://github.com/apexggs/PlaY-Grid-Music/issues)
[![License](https://img.shields.io/badge/license-GPL--3.0-a78bfa?style=for-the-badge&labelColor=0a0a0a)](LICENSE)

![Flutter](https://img.shields.io/badge/Flutter-3.47+-02569B?style=flat-square&logo=flutter&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-0078D6?style=flat-square)
![Linux](https://img.shields.io/badge/Linux-FCC624?style=flat-square&logo=linux&logoColor=black)
![macOS](https://img.shields.io/badge/macOS-000000?style=flat-square&logo=apple&logoColor=white)

**[✨ Features](#-features)** · **[⌨️ Shortcuts](#️-shortcuts)** · **[🛠️ Build](#️-build-from-source)** · **[🤝 Contribute](#-contributing)**

<img src="docs/readme/nowplaying.svg" width="100%" alt="Now playing with synced lyrics">

</div>

<img src="docs/readme/wave.svg" width="100%" alt="">

## 📊 Live stats

<div align="center">
<img src="docs/readme/stats.svg" width="100%" alt="Stars, forks, watchers and public repositories">
</div>

## ✨ Features

<table>
<tr>
<td width="50%" valign="top">

### 🎧 Listen

- YouTube Music browsing, library sync and playback
- Local files and folders
- Downloads with tags and MP3 support
- Podcasts
- Queue, autoplay and radio

</td>
<td width="50%" valign="top">

### 🎚️ Sound

- AutoMix and crossfade
- Equalizer and sound effects
- Headphone correction profiles
- Loudness normalization
- Audio output and device selection

</td>
</tr>
<tr>
<td valign="top">

### 🎤 Lyrics

- Synced and word-by-word lyrics
- Multiple providers, including LRCLIB, KuGou and Musixmatch
- Translation
- Many lyric animation styles

</td>
<td valign="top">

### 🎨 Look

- Black and white theme, AMOLED black
- Liquid Glass chrome and dynamic artwork colours
- Animated artwork and Canvas
- Mini player and interface scaling

</td>
</tr>
<tr>
<td valign="top">

### 👥 Social

- Jam rooms: listen together
- Discord Rich Presence
- Last.fm, ListenBrainz and Libre.fm scrobbling

</td>
<td valign="top">

### 🗂️ Library

- Import playlist links from YouTube, Spotify, Apple Music and Deezer
- M3U and CSV export
- Backup and restore
- Listening statistics

</td>
</tr>
</table>

🌍 **15 languages**: English, Türkçe, 简体中文, Русский, Português (Brasil), Español, Bahasa Indonesia, हिन्दी, Deutsch, Français, Italiano, 日本語, 한국어, العربية, Tiếng Việt

<img src="docs/readme/wave.svg" width="100%" alt="">

## ⌨️ Shortcuts

| Action | Key |
|---|---|
| Play / pause | <kbd>Space</kbd> |
| Seek | <kbd>←</kbd> <kbd>→</kbd> |
| Show lyrics | <kbd>Ctrl</kbd> + <kbd>L</kbd> |
| Back / forward | <kbd>Alt</kbd> + <kbd>←</kbd> <kbd>→</kbd> |
| Global play / pause | <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>P</kbd> |
| Global next / previous | <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>N</kbd> / <kbd>B</kbd> |

## 🛠️ Build from source

You need Flutter 3.47+, Rust, and the desktop toolchain for your system (Visual Studio 2022 with C++ on Windows, Xcode on macOS).

```bash
git clone https://github.com/apexggs/PlaY-Grid-Music.git
cd PlaY-Grid-Music
flutter pub get
cargo build --manifest-path native/quickjs_cipher/Cargo.toml --release
dart tool/obfuscate_secrets.dart
flutter run -d windows   # or linux / macos
```

On Windows, copy `native/quickjs_cipher/target/release/quickjs_cipher.dll` to the project root after the cargo step.

<details>
<summary><b>Linux packages (Ubuntu 22.04)</b></summary>

```bash
sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev \
  liblzma-dev libstdc++-12-dev libayatana-appindicator3-dev libasound2-dev \
  libmpv-dev libkeybinder-3.0-dev libwebkit2gtk-4.1-dev libsecret-1-dev \
  libjsoncpp-dev
```

</details>

Optional settings are in `.env.example`. Do not put real secrets in it, because it ships inside the app.

## 🤝 Contributing

This project is open source, and contributions are welcome.

1. Fork the repository.
2. Create a branch for your change.
3. Run `flutter test`.
4. Open a pull request.

Found a bug? [Open an issue](https://github.com/apexggs/PlaY-Grid-Music/issues).

## 📜 License and credits

- Released under the [GNU GPL-3.0](LICENSE).
- Based on **KatMusic** by **Arct Developments**.
- Lyric animations adapted from [LyricalStudio](https://github.com/arijit-debug/LyricalStudio) and [theaestheticslyrics](https://github.com/darshanseenivasakumar/theaestheticslyrics) (MIT). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

> [!NOTE]
> PlaYGrid Music is not affiliated with or endorsed by YouTube, Spotify, Apple, Deezer, Last.fm or Discord. Follow the terms of the services you use.

<img src="docs/readme/wave.svg" width="100%" alt="">

<div align="center">

**Made with 🎵 by Apex ggs**

⭐ Star this repo if you like it

</div>
