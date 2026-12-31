<p align="center">
  <strong>English</strong> · <a href="README.ko.md">한국어</a> · <a href="README.ja.md">日本語</a>
</p>

<p align="center">
  <img src="design/readme-logo.png" width="88" alt="A charcoal Pocket Time console with a Poké Ball on the screen">
</p>

<h1 align="center">Pocket Time</h1>

<p align="center">
  <a href="https://github.com/h0ng95/pocket-time/releases/latest"><img src="https://img.shields.io/github/v/release/h0ng95/pocket-time?label=Release&amp;color=6356ce" alt="Latest release"></a>
  <a href="https://github.com/h0ng95/pocket-time/releases"><img src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2Fh0ng95%2Fpocket-time%2Fbadges%2Fdownloads.json" alt="Total Windows and macOS installer downloads across all releases"></a>
  <a href="https://github.com/h0ng95/pocket-time/stargazers"><img src="https://img.shields.io/github/stars/h0ng95/pocket-time?style=flat&amp;label=Stars&amp;color=ad6200" alt="GitHub stars"></a>
</p>

<p align="center">
  <strong>While you focus, your partner explores your desktop.</strong>
</p>

<p align="center">
  I made Pocket Time because I love Pokémon and wanted my partner by my side while I work.<br>
  It’s an <strong>unofficial, noncommercial fan game</strong>. It’s free to play.
</p>

<p align="center">
  <strong><a href="https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-windows-x64.exe">Download for Windows x64</a></strong>
  &nbsp;·&nbsp; <strong><a href="https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-macos.dmg">Download for macOS (DMG)</a></strong>
  &nbsp;·&nbsp; <a href="https://github.com/h0ng95/pocket-time/releases/tag/v0.4.5">v0.4.5 release notes</a>
</p>

<p align="center">
  <a href="#installation">Installation</a> ·
  <a href="#a-quick-tour">A quick tour</a> ·
  <a href="#bonus-xp-for-ai-usage">AI bonus XP</a> ·
  <a href="#contributing">Contributing</a> ·
  <a href="docs/PLAY.md">Player guide</a> ·
  <a href="docs/DEVELOPMENT.md">Developer guide</a> ·
  <a href="ROADMAP.md">Roadmap</a>
</p>

![A 25-minute expedition. The console hides, Croconaw shows the time left on the desktop, and the results screen shows levels and rewards.](design/screens/pocket-time.en.gif)

Pocket Time is a **desktop timer that helps you raise Pokémon while you focus**. Your party earns XP as you work. Save up encounter tickets and use them to meet wild Pokémon on your next break. You can step away without missing a chance to catch one.

**Pocket Time supports English, Japanese, and Korean.** It follows your system language and defaults to English if none of your preferred languages are supported. Use the globe on the [first partner screen](design/screens/starter.en.png) or in [Settings](design/screens/settings.en.png) to switch instantly. Each device remembers its own choice.

The [console](design/screens/home.en.png) has six tabs for **Home**, **Shop**, **Party**, **Dex**, **Battle**, and **Center**. Open Settings with the **gear** in the upper right or the **SELECT** button.

The player guide, developer guide, and roadmap are in Korean.

<a name="시작하기"></a>

## Installation

Download the installer for your operating system. You can run Pocket Time without Flutter or any developer tools.

**What's new in v0.4.5**

- Collect clues for 26 Legendary and 9 Mythical Pokémon as you focus. Open **Dex → Legend clues** to see where to go, who to bring, and how much time you need.
- Once you meet the requirements, start the battle when you're ready. Each special encounter has its own backdrop and a brief intro the first time you challenge it. Larger Legendary Pokémon now take up more space in battle.
- Your unlocked encounters and retry timers carry over from earlier versions.

**Using v0.3.0 or earlier?** Install v0.4.5 manually once using the steps below. Your existing save carries over.

**On v0.4.0 or later**, go to **Settings → Update → Check now**. If an update is available, finish any expedition or battle, then select **Update and restart**. Pocket Time backs up your save and verifies the update before installing it.

Pocket Time checks for updates at launch and every six hours. You can still explore and save offline.

### Windows x64

1. Download [PocketTime-0.4.5-windows-x64.exe](https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-windows-x64.exe).
2. Run the installer. It installs Pocket Time for your Windows account only.
3. Open **Pocket Time** from the Start menu and choose your first partner.

**To update manually**, [back up your save](docs/PLAY.md#백업과-복원), right-click the Poké Ball in the system tray, and select **Quit** (앱 종료 in v0.2.0). The × button leaves the app running in the tray. Run the new installer over your existing installation.

The Windows installer is unsigned.

### macOS

The DMG includes both Apple silicon and Intel builds. We tested the app on Apple silicon running macOS 26. The app targets macOS 12, but one bundled framework targets macOS 13. **We haven’t verified compatibility with macOS 12.**

1. Download and open [PocketTime-0.4.5-macos.dmg](https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-macos.dmg).
2. Drag **Pocket Time** to the **Applications** folder.
3. Eject the Pocket Time disk in Finder, then open **Pocket Time** from Applications.

**To update manually**, [back up your save](docs/PLAY.md#백업과-복원), click the paw icon in the menu bar, and select **Quit** (앱 종료 in v0.2.0). Replace the app in Applications with the new copy.

The [release notes](https://github.com/h0ng95/pocket-time/releases/tag/v0.4.5) list the SHA-256 checksums for both downloads. Follow the [file verification instructions](docs/PLAY.md#설치와-업데이트) to compare yours.

#### If you see “Pocket Time Not Opened” on first launch

The current Mac build has no Apple Developer ID signature or Apple notarization. When you first open it, macOS may warn that Apple can’t verify that the app is free of malware.

Only continue if you trust the source, downloaded the DMG directly from this project’s GitHub release, and verified that its SHA-256 checksum matches. **If macOS says the app is damaged or will damage your Mac, don’t open it.**

1. Click **Done** to dismiss the alert.
2. From the Apple menu (), open **System Settings → Privacy & Security**. Scroll down and click **Open Anyway** next to **Pocket Time**. On macOS 12, use **System Preferences → Security & Privacy → General → Open Anyway**.
3. If prompted, enter your Mac login password and click **Open**. Next time, you can open **Pocket Time** directly from Applications.

The button appears for about an hour after you try to open the app. If it’s missing, try opening **Pocket Time** again, then check the settings. See [Apple’s guide to opening apps safely](https://support.apple.com/en-us/102445).

**Terminal alternative (optional)**

Skip this if you already opened the app through Settings. The command below removes the download quarantine flag from the installed copy of **Pocket Time** and can bypass the macOS security check on first launch. **Run it in Terminal only if you trust the source and the DMG’s SHA-256 checksum matches the release notes.**

```sh
xattr -d com.apple.quarantine "/Applications/Pocket Time.app"
```

When the command finishes, open **Pocket Time** again from Applications.

## Your first expedition

1. **Choose a partner.** Start in Kanto, Johto, Hoenn, or Sinnoh. Your party travels with you when you switch regions.
2. **Set your focus timer.** On Home, keep the default of 25 minutes or choose a duration from 5 to 120 minutes. Select **Start expedition** to start the timer and hide the console.
3. **Click your partner when the exclamation mark appears.** The results show how much XP and friendship your Pokémon gained and which moves they can learn.
4. **Open Battle on your break.** Your first wild encounter is free. After that, you earn one encounter ticket for every 20 minutes of expedition time.

## A quick tour

<table>
  <tr>
    <td width="42%" align="center">
      <img src="design/screens/exploring.en.png" width="252" alt="Expedition panel showing the time left and buttons to continue or pause and open the console">
    </td>
    <td width="58%" valign="middle">
      <h3>Check the timer without losing your place</h3>
      <p>Hover over your partner for half a second to see the time left in a speech bubble above its head. Click to open the small expedition panel. Select <strong>Continue expedition</strong> to get back to work.</p>
      <p>Need a break? Select <strong>Pause and open</strong>. The console opens and both the timer and rewards pause.</p>
      <a href="docs/PLAY.md#바탕화면-파트너와-트레이">Hide your partner or pin it in place</a>
    </td>
  </tr>
  <tr>
    <td valign="middle">
      <h3>See how your whole party grew</h3>
      <p>Keep the same party for a 25-minute expedition and your partner earns <strong>4,050 base XP</strong>. The rest of your party earns <strong>2,700 XP each</strong>. Check who leveled up and how close each Pokémon is to evolving.</p>
      <p>Using Codex or Claude Code? Turn on <a href="#bonus-xp-for-ai-usage">AI bonus XP</a> to earn up to <strong>50% extra XP</strong> based on your usage during the expedition.</p>
      <a href="design/screens/level_up.en.png">Leveling up</a> · <a href="design/screens/move_lesson.en.png">Replacing a move</a> · <a href="docs/PLAY.md#혼자서-진화하기">Evolution requirements</a>
    </td>
    <td align="center">
      <img src="design/screens/party_growth.en.png" width="252" alt="Party report showing XP, friendship, and evolution requirements for Croconaw and Aipom">
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="design/screens/ball_throw.en.png" width="210" alt="An Ultra Ball shakes during a battle between Croconaw and a wild level 13 Hoothoot">
    </td>
    <td valign="middle">
      <h3>Take a turn on your break</h3>
      <p>Lower a wild Pokémon’s HP and compare the catch chances for each ball. A Pokémon you catch keeps the level it had when you met it. If your party already has six Pokémon, it goes into storage.</p>
      <p>Gym battles cost no encounter tickets. Each Badge you earn opens a new area to explore in that region.</p>
      <a href="design/screens/catch_report.en.png">First Pokédex entry</a> · <a href="docs/GYMS.md">Gym Leader teams</a>
    </td>
  </tr>
</table>

**Explore 36 areas across four regions, register 493 species in your Pokédex, and collect 32 Gym Badges.** The [screenshot gallery](design/screens/README.en.md) also covers the Pokédex, Pokémon Center, shop, and Gyms.

Search the Pokédex and PC Boxes by name or type in any supported language. Once you’ve seen Croconaw, you can find it with **Croconaw**, **엘리게이**, **アリゲイツ**, or **ありげいつ**.

## Bonus XP for AI usage

Open [Settings → AI bonus XP](design/screens/ai_settings.en.png) and connect Codex, Claude Code, or both. Both are off by default. During an expedition, usage updates **every 10 seconds**, even while the console is hidden.

<table>
  <tr>
    <th width="44%">Hover over your partner</th>
    <th width="56%">Click your partner</th>
  </tr>
  <tr>
    <td align="center" valign="middle">
      <img src="design/screens/ai_hover.en.png" width="150" alt="Desktop partner with 18 minutes 30 seconds left, 7,500 tokens used, and an estimated 30% bonus">
      <p>Check the time left, total tokens, and estimated bonus at a glance.</p>
    </td>
    <td align="center" valign="middle">
      <img src="design/screens/ai_exploring.en.png" width="252" alt="Expedition panel showing 5,000 Codex tokens and 2,500 Claude Code tokens, with 2,500 more needed for a 40% bonus">
      <p>See usage by tool and how many more tokens you need for the next bonus without pausing your expedition.</p>
    </td>
  </tr>
</table>

In the 25-minute example above, **7,500 tokens** earn a **30% bonus**. Another 2,500 tokens bring it to 40%. At 30,000 tokens, the display reads `MAX +50%`. The thresholds scale with the duration you set.

Cached tokens and usage while paused don’t count. You receive the bonus once, [when the expedition ends](design/screens/ai_result.en.png). Pocket Time reads logs from connected tools locally. It never saves or sends your conversations or code. [How token counting and bonuses work](docs/PLAY.md#ai-경험치)

## Contributing

Found a bug during an expedition, an awkward translation, or a move that differs from the games? Let us know. For larger changes like support for another AI tool, start with an issue so we can discuss the idea.

[Report a bug](https://github.com/h0ng95/pocket-time/issues/new?template=bug.yml) · [Suggest a feature](https://github.com/h0ng95/pocket-time/issues/new?template=feature.yml) · [Contribution guide](CONTRIBUTING.md)

Issues and pull requests are public. Keep AI logs, chats, save files, and private or workplace information out of them.

## Run from source

For development, install Git and FVM, then fetch the project and its dependencies.

```sh
git clone https://github.com/h0ng95/pocket-time.git
cd pocket-time
fvm install 3.50.1
fvm flutter pub get
```

Run the command for your platform from the project directory. The repository includes the sprites and game data.

| Platform | Required tools | Command |
| --- | --- | --- |
| Windows | Visual Studio with the Desktop development with C++ workload | `fvm flutter run -d windows` |
| macOS | Xcode | `fvm flutter run -d macos` |

[Build and test](docs/DEVELOPMENT.md#실행과-검사) · [Create a Windows installer or macOS DMG](packaging/README.md) · [Install and update](docs/PLAY.md#설치와-업데이트)

## FAQ

<details>
<summary><strong>Does closing the console end my expedition?</strong></summary>

Clicking <kbd>×</kbd> in the upper-right corner hides the window and your expedition continues. If you quit the app, Pocket Time counts the time you were away when you reopen it. For example, if you quit with 10 minutes left and return an hour later, you get credit for 10 minutes. A paused expedition stays paused.

</details>

<details>
<summary><strong>Where can I see how long I focused today?</strong></summary>

[Home](design/screens/home.en.png) shows your daily goal and the last seven days of activity. Only completed expeditions count, and each counts toward the day it finished. Select **Today’s goal** to [change your daily goal](design/screens/focus_goal.en.png). The default is four 25-minute sessions, or 100 minutes.

</details>

<details>
<summary><strong>How do I move my save to another computer?</strong></summary>

Pocket Time saves your progress on your computer. Go to **Settings → Backup & restore → Back up to folder**. Transfer the resulting `.ptbackup` file to your new computer and select **Restore from file** there. Review [what the backup includes and how to restore it](docs/PLAY.md#백업과-복원) first.

</details>

<details>
<summary><strong>Can I use my own pixel art for my partner?</strong></summary>

Under **Settings → Sprites**, choose one PNG or import a whole folder. The [file naming and size guide](docs/PLAY.md#내-도트-사용하기) explains how to supply regular and Shiny sprites and party icons.

</details>

---

## License and copyright

Pocket Time is an unofficial, noncommercial game made by a Pokémon fan.

The [Pocket Time Noncommercial License](LICENSE) covers original code and documentation text. You may modify, share, and contribute to the project for noncommercial purposes and use the timer personally at work. Sales, advertising revenue, integration into commercial products or services, and organization-wide or team deployments are not permitted.

Pokémon materials and third-party libraries are outside the scope of this license.

Pokémon names, characters, sprites, and related intellectual property belong to their respective rights holders, including Nintendo, GAME FREAK, Creatures, and The Pokémon Company.

[Design decisions](PLAN.md#주요-결정과-이유) · [Data sources](docs/DEVELOPMENT.md#데이터-출처와-재생성) · [Built-in sprites and Pokédex](docs/PLAY.md#기본-도트와-도감)
