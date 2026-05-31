# Jellyfin — User Manual

How to use Jellyfin day-to-day. See [README](README.md) for access URLs and [MAINTENANCE](MAINTENANCE.md) for ops.

**On this page:** [Watch on the iPhone](#watch-on-the-iphone) · [Watch on the Philips TV](#watch-on-the-philips-tv) · [Add a new movie](#add-a-new-movie) · [Add a TV show](#add-a-tv-show) · [Cast from iPhone to TV (no Jellyfin TV app needed)](#cast-from-iphone-to-tv-no-jellyfin-tv-app-needed) · [Tips](#tips)

---

## Watch on the iPhone

1. App Store → install **Jellyfin** → open
2. Add server: `http://192.168.68.57:8096` (at home) or `https://jellyfin.stoat-perch.ts.net` (anywhere)
3. Log in with the admin user
4. Browse → pick a movie → play

## Watch on the Philips TV

The TV has the Jellyfin app installed already.

1. Open Jellyfin on the TV
2. Add server: `http://192.168.68.57:8096` (recommended — fastest at home)
3. Log in with the admin user

### Quick Connect (no remote-typing the password every time)

1. On computer/phone: Jellyfin Dashboard → Quick Connect → enable
2. On TV: open Jellyfin → at login screen → **Quick Connect** → shows 6-digit code
3. On your phone's Jellyfin app: profile icon (top right) → **Quick Connect** → type the code → done

---

## Add a new movie

1. Drop the file into:
   ```
   /Volumes/Seeni's HDD/jellyfin/media/movies/<Clean Name (Year)>/<file.mkv>
   ```
   Use clean folder names — `Ne Zha (2019)` not `Ne.Zha.2019.UHD.BluRay.2160p..HDR.DTS-HD.MA.5.1.HEVC-DDR[EtHD]`. Jellyfin parses title/year more reliably.

2. **Clean macOS metadata** (critical — causes scan failures otherwise):
   ```bash
   find "/Volumes/Seeni's HDD/jellyfin/media" -name "._*" -type f -delete
   find "/Volumes/Seeni's HDD/jellyfin/media" -name ".DS_Store" -type f -delete
   ```

3. Force a scan: Jellyfin web UI → Dashboard → Scheduled Tasks → **Scan Media Library** → ▶

After ~30 seconds, the movie appears with poster/metadata auto-fetched.

## Add a TV show

Same as movies but use the `tvshows/` folder:
```
/Volumes/Seeni's HDD/jellyfin/media/tvshows/<Show Name>/Season 01/<Show Name S01E01.mkv>
```

## Cast from iPhone to TV (no Jellyfin TV app needed)

1. iPhone → Jellyfin app → play movie
2. Swipe down → Control Center → **Screen Mirroring** → pick the Philips
3. Or use the **Cast** icon in the Jellyfin player

Useful when the TV doesn't have Tailscale and you don't want to type a URL.

## Tips

- **Subtitles**: Jellyfin auto-loads `.srt` files next to the video. Multi-language: name them `Movie.en.srt`, `Movie.fr.srt`.
- **Bookmarks**: pause + resume works per-user. Each family member should have their own Jellyfin account.
- **Skip intro**: needs the Intro Skipper plugin (Dashboard → Plugins → Catalog).
- **Hardware acceleration for 4K**: Dashboard → Playback → Transcoding → enable VAAPI if your Mac has Intel/AMD GPU. (M-series Macs use VideoToolbox.)
