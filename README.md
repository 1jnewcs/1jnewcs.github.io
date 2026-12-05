```
 ______ _      __     _______ _____            _____ _  _______ _____
|  ____| |     \ \   / /_   _|  __ \     /\   / ____| |/ /  ____|  __ \
| |__  | |      \ \_/ /  | | | |__) |   /  \ | |    | ' /| |__  | |__) |
|  __| | |       \   /   | | |  _  /   / /\ \| |    |  < |  __| |  _  /
| |    | |____    | |    | | | | \ \  / ____ \ |____| . \| |____| | \ \
|_|    |______|   |_|    |_| |_|  \_\/_/    \_\_____|_|\_\______|_|  \_\
```

# 🎣 Fly Tracker

**Know what you can tie, before you sit down at the bench.**

🌐 **Live site:** https://1jnewcs.github.io/

![status](https://img.shields.io/badge/status-live-brightgreen) ![patterns](https://img.shields.io/badge/patterns-403-blue) ![hosting](https://img.shields.io/badge/hosting-GitHub%20Pages-black) ![build](https://img.shields.io/badge/build%20step-none-lightgrey)

---

## ✨ What it does

| | Feature |
|---|---|
| 🪶 | **403 fly patterns**, each with a photo |
| 🧵 | Track the materials you own |
| ✅ | See what you can tie **right now** |
| 🔜 | See what you're **one or two materials away** from tying |
| 📋 | Tying steps, hooks, thread and sizes |
| 🌊 | Live weather and river conditions |
| 🌙 | Light, dark and system themes, 4 accent colors |
| 🖨️ | Print-friendly guides |
| 💾 | One-click backup and restore |

---

## 🧠 How it works

The whole app is **one file**: `index.html`. No installs, no build, no server.

```
 📱 Your browser
      │
      ├── 📄 index.html ──────── the app + the fly catalog
      ├── 🖼️ fly-photos/ ──────── every fly photo (stored right here)
      └── 💾 your device ──────── your materials and settings
```

- **🏠 Hosting:** GitHub Pages. Push to `main` and the site updates in about a minute.
- **🔒 Your data stays with you.** Materials, notes and settings are saved in your own browser. Nothing is uploaded.
- **🌐 Only two outside connections:** weather and river data.

---

## 📸 Photos

Every photo lives in the `fly-photos/` folder, so they can't break when other websites change or disappear.

- 🗂️ About 400 photos, around 13 MB total
- 📐 Resized to a max of 900 pixels so the site stays fast
- 🙋 Photos you add inside the app are saved in **that browser only**

### ➕ Add or replace a photo

1. 🔗 In `index.html`, put the new image link in that fly's photo entry. Right-click the image online and choose *Copy image address*.
2. 🗑️ Replacing one? Delete the old file from `fly-photos/` first.
3. ▶️ Run the helper script:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Self-Host-Photos.ps1 -Html .\index.html
   ```
4. 👀 Open `index.new.html` and click around to check it.
5. 🔁 Rename `index.new.html` to `index.html`, then commit and push.

The script downloads each photo, shrinks it, saves it to `fly-photos/`, and links it in the page. It never touches your real `index.html`, and any photo that fails keeps its old link so nothing goes blank.

---

## 💾 Backups

Use **Backup** in the app to save a file named `fly-tracker-backup-DATE.json`. Use **Restore** to load it back.

It saves your materials, my flies, tied log, notes, theme and personal photos.

> ⚠️ Your data lives in your browser. Clearing browser data erases it, so back up now and then.

---

## 🌦️ Outside data

| Source | Used for |
|---|---|
| ☁️ Open-Meteo | Weather |
| 🌊 USGS Water Services | River flow and water temperature |

If either is down, the rest of the app still works.

---

## 📁 What's in this repo

```
📄 index.html              the app
🖼️ fly-photos/             all the fly photos
🛠️ Self-Host-Photos.ps1    photo helper script
📘 README.md               you are here
```

---

## 🧪 Try it locally

Double-click `index.html`. That's it. Keep the `fly-photos` folder next to it so the photos show up.

---

## 🙌 Credits

Built with the help of AI: **Claude** (Anthropic), **DeepSeek** and **Perplexity**. 🤖
