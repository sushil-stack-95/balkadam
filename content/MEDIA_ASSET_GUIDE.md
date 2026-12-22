# Media Asset Guide (Illustrations & Audio Packs)

Is guide ko follow karke aap low budget mein clean, consistent aur Play Store–safe media assets bana sakte hain jo JSON v2 schema ke saath seedhe fit honge.

## 1. Visual Illustrations (`.webp`)
* **Recommended Style:** Cute, pastel, rounded Indian cartoon style (warm saffron, cream, peacock teal, soft outlines).
* **Size & Format:**
  * Resolution: `512 × 512 px` (cards) / `1024 × 1024 px` (hero/mythology banners).
  * Transparent background PNG banwayein → **WebP (quality 80–85)** convert karein (~35–60 KB each).
* **Where to Create:**
  1. Consistent AI prompt pack (single seed/style reference) + manual cleanup in Canva/Photoshop *(cultural accuracy & hands/symbols zaroor check karein!)*.
  2. Freelance Indian kids illustrator (Fiverr/Upwork/local art student) — **best quality & copyright clarity**.
* **Exact MVP File Names (`content/packs/` paths):**
  * `assets/mythology/bal_ganesha.webp`, `bal_krishna.webp`, `bal_hanuman.webp`
  * `assets/nature/fruits/mango.webp`, `apple.webp`, `banana.webp`, `orange.webp`, `grapes.webp`, `papaya.webp`, `watermelon.webp`, `guava.webp`, `pomegranate.webp`, `pineapple.webp`, `strawberry.webp`, `pear.webp`, `chikoo.webp`, `coconut.webp`, `lemon.webp`
  * `assets/nature/animals/cow.webp`, `elephant.webp`, `dog.webp`, `cat.webp`, `lion.webp`, `tiger.webp`, `monkey.webp`, `rabbit.webp`, `horse.webp`, `deer.webp`

### Batch Convert PNG → WebP (PowerShell / ffmpeg)
```powershell
Get-ChildItem *.png | ForEach-Object {
  ffmpeg -i $_.FullName -c:v libwebp -quality 82 "$($_.BaseName).webp"
}
```

## 2. Human Voice-Over Audio (`.opus`)
* **Tone:** Warm, soft, slow, friendly *Didi / Mummy / Dadi* storytelling voice (no harsh robotic TTS!).
* **MVP Count:** 28 items × 3 age tiers × 2 languages = **168 short clips** (~10–25 sec each for cards, 60–90 sec for 5–6 mythology stories).
* **Target Audio Spec:**
  * **Mono, 24–48 kHz, Opus `32–48 kbps`** (40–50% smaller than MP3!)
  * Loudness normalized to **`-16 LUFS`** so every clip sounds equally gentle on phones/tablets.
* **Convert WAV/MP3 → Normalized Opus:**
```powershell
Get-ChildItem *.wav | ForEach-Object {
  ffmpeg -i $_.FullName -ac 1 -af loudnorm=I=-16:TP=-1.5:LRA=11 -c:a libopus -b:a 36k "$($_.BaseName).opus"
}
```

## 3. SFX (Sound Effects)
Free CC0/licensed sources: Freesound.org / Pixabay Sound Effects (bubble pop, wooden xylophone notes `Sa–Ni`, gentle temple bell, bansuri loop, soft chime on habit star). *Always verify commercial-use license!*

## 4. Upload & Publish
1. Place packs in S3: `s3://<bucket>/packs/<pack_id>/<version>/...`
2. Run `node content/scripts/validate_and_build_manifest.mjs` to rebuild SHA-256 hashes.
3. Update `default_content_manifests` table in MySQL.
