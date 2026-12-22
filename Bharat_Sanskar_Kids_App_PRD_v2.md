# BalKadam — Kids Learning & Sanskar (1–6 Saal)
## Complete End-to-End Solution Document & PRD — v2.0

> **Document Version:** v2.0 (PM Review Integrated)  
> **Key Updates in v2.0:** Razorpay + UPI payment architecture (with Play Store India billing compliance), Hybrid Data Strategy (Registrations & Default Master Data in Server DB; Activity, Media Cache & Voice Studio on User Device Storage), corrected pricing & unit economics, realistic MVP → v2.0 roadmap, JSON v2 schema, Audio (Opus) budget, Survey of India map compliance, Science accuracy fix, DPDP Act 2023 + Google Play Families compliance, KPIs & GTM plan.

---

## 1. Executive Summary & Vision

Aajkal market mein 1 se 6 saal ke bachchon ke liye maujood apps mein teen main gaps hain:
1. **Cultural Context Gap:** Global kids apps (*Bimi Boo, Sago Mini, Khan Academy Kids*) high-quality hain, par Indian sanskar, festivals, mythology aur daily family habits par focus nahi karte.
2. **Passive Consumption:** Bahut saare Indian channels/apps (*ChuChu TV, YouTube Kids*, aur partially *Kutuki* ka video layer) heavy video-watching par rely karte hain—jisse **parent-child co-play** aur **real-world habit building** kam ho pata hai.
3. **Ad Fatigue & Auto-Debit Fear:** Free apps mein ads aur intrusive **'Lock' icons** hote hain, ya ₹500–₹1,000/month ke high-friction auto-renewing subscriptions.

**Hamara Vision:** Ek lightweight, **offline-first, local-storage-friendly, 100% ad-free** **"Digital Sanskar & Learning World"** banana jo Android Mobile, Tablet (aur Phase 2 mein iOS/iPad) par smooth chale aur:
* Interactive **procedural mini-games** de,
* **Indian culture, mythology, science (Solar System)** aur **nature care** (pediatrician-reviewed) sikhaye,
* **Rishte, vyavhar aur daily good habits (sanskar)** ki aadat dale,
* **Parent-first trust** banaye rakhe: Razorpay + UPI transparency, no surprise auto-debit, aur bachchon ka data **server ke bajaye user ke device par safe**.

### Positioning Clarity (Strategic Decision)
* **Core Niche (Launch):** Indian families jo **Bharatiya Sanskriti / Sanatan Sanskar, Hindi-English values, aur ad-free interactive play** chahte hain.
* **Future Expansion Option (v2.0+):** Pan-India & B2B preschool growth ke liye dedicated *Festivals & Moral Stories Pack* (inclusive cultural festivals—Diwali, Gurpurab, Eid, Christmas, Buddha Purnima, Mahavir Jayanti) alag module ke roop mein add kiya jayega.

---

## 2. Target Audience & Age-Adaptive UI (3-in-1 Model)

Parent app setup ke waqt **1 se 3 child profiles** add kar sakte hain. Har profile ke age zone ke hisaab se poora UI, fonts, audio navigation aur content auto-adjust hoga—aur **parent kisi bhi samay age zone manually override** kar sakte hain (taaki fast-learning 4-year-old ya late-blooming 3-year-old ko rigid boundary na roke):

| Zone Name | Age Group | Positioning | Focus Area | UI & Interaction Style |
| :--- | :--- | :--- | :--- | :--- |
| **Nanhe Kadam (Co-Play Mode)** | 1–2 Saal | **Parent + Baby Co-Play** *(Zero solo screen-time guilt)* | Sensory, Sound, Music & Cause-Effect | WHO/IAP guidelines ke respect mein soft audio-first play; bade tap buttons, calm pastel visuals, koi rule ya haar-jeet nahi. |
| **Little Explorer (Toddler Mode)** | 3–4 Saal | Independent Assisted Play | Recognition, Colors, Sorting & Motor Skills | **100% Audio + Icon navigation** (no reading required), drag-and-drop, shadow matching, 2-line Hindi/English poems. |
| **Junior Champ (Kids Mode)** | 5–6 Saal | Early Learning & Logic | Logic, Stories, Tracing, Phonics & Early GK | Short puzzles, generous-tolerance tracing, visual math, audio stories, morals, aur 3-question voice quizzes. |

> **Core Retention Advantage:** Ek single Family Pass (up to **3 sibling profiles**) bachche ke 1 se 6 saal tak bade hone ke saath badalta hai—Indian joint/nuclear families ke liye massive value.

---

## 3. Feature Matrix & Content Modules (With Phase Tags)

Har feature ko realistic shipping phase assign kiya gaya hai taaki launch delay na ho:
* **[MVP v1.0]** = First public launch (10–12 weeks)
* **[v1.5]** = Post-launch expansion (+6–8 weeks)
* **[v2.0]** = Scale & regional/expansion (+8–12 weeks)

### A. Core Coding-Based Mini-Games (Lightweight & Procedural)
Canvas, math aur JSON logic se bane 60fps games (bina heavy 3D assets ke):
* **1–2 Saal (Co-Play Mode):**
  * **[MVP]** *Magic Bubble & Pop:* Touch `(x, y)` par soft bubbles aur pitch-shifted pop sound.
  * **[MVP]** *Musical Xylophone:* Colored bars par gentle musical notes.
  * **[v1.5]** *Touch Trail & Glow Pad* + *Balloon Catch / Tap*.
* **3–4 Saal (Toddler Mode):**
  * **[MVP]** *Shape & Shadow Matcher:* Drag-and-drop collision detection ke saath snap-in animation.
  * **[v1.5]** *Color & Size Sorting*, *Procedural Connect-the-Dots*, *Pattern Completion (`Red → Blue → Red → [ ? ]`)*.
* **5–6 Saal (Kids Mode):**
  * **[MVP]** *Dynamic Memory Match:* Fisher-Yates shuffle (`2x2`, `2x3`, `3x4`).
  * **[MVP]** *Infinite Visual Math & Counting* (Balance Scale added in v1.5).
  * **[v1.5]** *Number (`0–9`), Shape & English (`A–Z`) Tracing* (generous snap tolerance).
  * **[v2.0]** *Devanagari Swar (`अ–अः`) & Vyanjan Tracing* (tablet-optimized canvas first, kyunki matras & curves chhote phones par tough hote hain).
  * **[v1.5]** *Grid-Based Mini Maze (`5x5` / `6x6`)* & *Spot the Difference* (procedural 3 differences).

### B. Indian Mythology & Bhakti Library
Har profile (*Bal Ganesha, Bal Krishna, Bal Hanuman, Shri Ram, Maa Saraswati, Bhagwan Shiv*) ke liye unified card:
* **[MVP v1.0]:** 3 core profiles (*Bal Ganesha, Bal Krishna, Bal Hanuman*)
* **[v1.5]:** *Shri Ram, Maa Saraswati, Bhagwan Shiv* + 3 special games (*Diya Glow Pad, Rangoli Dots, Bal Hanuman Sanjeevani Maze*)

| Age Group | Content Format | Interactive Activity |
| :--- | :--- | :--- |
| **1–2 Saal** | Cute Bal illustration + Naam (human VO) + signature sound (bansuri, damru, ghanti). | Co-Play Tap-to-Listen & Smile animation. |
| **3–4 Saal** | Pehchan & Khasiyat (2-line poem) + favorite symbols. | Symbol Match (*Ganesha ↔ Modak, Krishna ↔ Mor Pankh*). |
| **5–6 Saal** | 1–2 min audio story + **Moral (Kya Seekha?)** + Hindi/English 4-line poems. | 3-Question Voice Quiz + Sticker Reward (saved on device). |

### C. Saurmandal (Solar System) & Science **[v1.5]**
> **Accuracy Fix (v2.0):** Purane draft ka *"9 grah (+ Moon)"* hata diya gaya hai. Modern astronomy ko clean aur factually accurate rakha jayega.
* **Interactive Solar System (Astronomy):** **Sun (star)**, **8 Planets** (*Mercury se Neptune*), aur **Earth ka Moon (natural satellite)** orbits mein ghoomte hue. Tap karne par zoom, color, Hindi/English naam aur audio fact.
* **Separate Cultural Note:** Chhota optional *"Did You Know?"* card (sirf 5–6 saal ke liye) jo Indian *Navagraha* tradition ko astronomy se alag samjhaye taaki zero confusion rahe.
* **Earth Rotation (Din-Raat ka Khel):** Simple drag/slider se **Suraj (Day)** aur **Chaand-Taare (Night)** samjhna.

### D. Hamare Mahaan Naayak (Indian History Heroes) **[v2.0]**
* **Personalities:** *Dr. A.P.J. Abdul Kalam, Swami Vivekananda, Mahatma Gandhi, Subhash Chandra Bose, Rani Lakshmibai, Bhagat Singh, Chandrashekhar Azad* etc.
* **Editorial Guideline:** Freedom fighters (*Bhagat Singh, Azad, Lakshmibai*) ki kahaniyan **age-appropriate editorial review** ke saath—courage, honesty, curiosity aur desh-bhakti par focus, graphic violence ke bina.

### E. Bharat Darshan & Map Coloring **[v2.0]**
> **Legal Compliance Requirement (v2.0):** Sirf **official Survey of India–compliant vector boundary SVG** (all **28 States + 8 Union Territories**, accurate J&K, Ladakh & Arunachal Pradesh boundaries) use kiya jayega. Kisi random open-source SVG ko strictly avoid kiya jayega.
* **Interaction:** Tap-to-fill state coloring → voice-over mein State/UT ka naam aur 1 cultural fact (food, dance, festival, monument).

### F. Nature Encyclopedia (Pediatrician-Reviewed Visual Library)
Crisp WebP illustration + **Hindi/English** name + tier-specific Opus audio + *fayde & safe care*:
* **[MVP v1.0]:** **25 core items** (15 Fruits + 10 Animals)
* **[v1.5]:** **75+ items** (expand to Veggies & Birds)
* **[v2.0]:** **100–130+ items** + regional language voice packs

| Category | v2.0 Target | 1–2 Saal | 3–4 Saal | 5–6 Saal |
| :--- | :--- | :--- | :--- | :--- |
| **Fal (Fruits)** | 25–30 | Image + Naam | Rang & Taste | **Benefits** (vitamins/energy) + **Care/Allergy note** (wash well, moderation) |
| **Sabzi (Vegetables)** | 25–30 | Image + Naam | Above / Below Ground | **Benefits** (eyes/bones) + **Care** (wash & cook properly) |
| **Janwar (Animals)** | 30–40 | Image + Real Sound | Pet vs. Wild | Habitat/Food + **Safety** (distance & kindness) |
| **Pakshi (Birds)** | 20–25 | Image + Chirp Sound | Flying vs. Water | Traits + **Nature Care** (water bowl in summer) |

> **Content Quality Rule (v2.0):** Unverified folk medical claims (e.g., *"mango causes stomach heat"*) ke bajaye **evidence-based nutrition, hygiene, choking & common allergen awareness** (reviewed by a pediatrician/nutritionist) use hoga.

### G. Ghar ki Cheezein: Safe vs. Unsafe **[v1.5]**
Interactive room scenes (Kitchen, Living Room, Bathroom):
* **Safe (Green Tick):** Fruits, milk, toothbrush, books.
* **Careful (Soft Alert):** Gas stove, switchboard, knife, hot iron, long mobile use (*"Ye sirf badon ke saath!"*).
* **Visual Guideline:** Parents (Mother & Father dono) ko kitchen, cleaning aur caregiving mein equally show kiya jayega.

### H. Rishte, Vyavhar & Daily Sanskar Tasks **[MVP v1.0]**
* **Rishton ki Duniya:** Cute animations for **Pair Chhuna (Pranam), Namaste, Hug, Handshake** + respectful greetings.
* **Daily Habit Tracker (Morning-to-Night):** Default master list Server DB se sync hogi; **parent custom habits add/edit kar sakte hain (saved on device)**.
  * Subah uthkar pranam / greeting
  * Brush karna & haath dhona
  * Magic Words (*Thank You, Sorry, Please*)
  * Khilone sametna
  * Raat ko sone se pehle *"Good Night"*
* **Anti-Star-Farming Fix (v2.0):** Har task ka **"Done"** button **Parent Approval Gate (soft hold / simple parent PIN)** ke peeche hoga taaki bachche khud tap karke fake Golden Stars collect na kar sakein.

### I. Parent-First & Retention Features
1. **[MVP]** **"Chhotu Ko Neend Aa Gayi" Screen-Time Lock:** 15/20/30 min timer → character yawn karke bye bole aur screen smoothly dim ho jaye.
2. **[MVP]** **Outcome-Based Parent Dashboard:** Sirf screen-time guilt nahi, balki **learning milestones + 1 actionable offline prompt** (*"Is hafte Aarav ne 6 fruits seekhe aur 4/5 din Brush kiya! Offline tip: Kitchen mein 2 peele phal dhoondhne ko kahein."*). **100% locally computed from device DB.**
3. **[MVP]** **Low-Light Eye-Protection Mode** + volume safety cap.
4. **[v1.5]** **Shanti Corner (Shlok & Mantra):** Slow tempo (*Gayatri Mantra, Twameva Mata, Shubham Karoti*) + 1-line simple meaning + animated diya.
5. **[v1.5]** **Screen-Off Bedtime Audio Mode:** Android foreground media service + battery-optimization guide (Xiaomi/Vivo/Oppo/Realme safe playback).
6. **[v1.5]** **Dadi-Nani Voice Studio (100% On-Device Storage!):** Family members apni aawaz mein 1–2 min lori/kahani record karke **sirf user ke phone storage** mein save karenge—zero cloud cost & zero privacy/DPDP cloud audio risk. *(Behind Parental Gate; clear notice ki app uninstall karne par local recordings delete hongi + optional manual local export.)*
7. **[v1.5]** **Printable PDF Worksheets:** Start with 5 free sample PDFs in MVP → 50+ PDFs in v1.5 (behind Parental Gate).

---

## 4. Hybrid Architecture: Server DB vs. User Device Storage

> **Core Architecture Rule:** **Server DB = Minimal & Lean** (Sirf User Registration, Payments/Razorpay, Entitlements, aur Default Master Catalog). **Device Storage = Everything Else** (Game progress, Habit logs, Streaks, Stars, Stickers, Voice Studio audio, Cached WebP/Opus media packs, aur Offline Dashboard analytics).

```mermaid
flowchart TD
    subgraph Cloud["Cloud Backend (Lean & Low Cost)"]
        API["NestJS API Server"]
        DB["MySQL Server DB (Auth, Orders, Entitlements, Default Catalog)"]
        CDN["AWS S3 + CloudFront (Versioned WebP + Opus Packs)"]
        RZP["Razorpay + UPI Gateway (Webhooks & Verification)"]
        API --> DB
        API <--> RZP
    end

    subgraph Device["User's Device (Offline-First & Private)"]
        APP["Flutter App (Mobile + Tablet + iOS Phase 2)"]
        LDB["Local SQLite / Drift DB (Habit Logs, Stars, Game Progress, Milestones)"]
        FS["App-Private File Storage (Cached Packs + Local Voice Studio + PDFs)"]
        TOK["Signed Offline Entitlement Token"]
        APP --> LDB
        APP --> FS
        APP --> TOK
    end

    APP -->|"Registration, Razorpay Sync & Manifest Check"| API
    APP -->|"On-Demand Pack Download (Resume Support)"| CDN
```

### A. Exact Data Placement Matrix

| Data Type | Where It Lives | Why? |
| :--- | :--- | :--- |
| **Parent Registration & Auth** (`phone/email`, OTP ref, DPDP consent timestamp & policy version) | **Server DB (MySQL)** | Account recovery, purchase restore, legal consent audit. |
| **Minimal Child Profiles** (nickname/avatar, age zone, manual override, preferred language — max 3) | **Server DB (MySQL)** | Syncs profiles across parent's phone & tablet (no DOB/full name/photo required!). |
| **Razorpay Orders, Payments & Invoices** (`order_id`, `payment_id`, signature status, UPI method, refund) | **Server DB (MySQL)** | Financial reconciliation, tax/GST audit, fraud prevention. |
| **Entitlements & Trial State** (Plan, expiry, trial start, active packs, gift code redeemed) | **Server DB (MySQL)** + cached **Signed Token on Device** | Cross-device restore + zero-abuse trial check + works completely offline. |
| **Gift Codes** (cryptographic single-use codes) | **Server DB (MySQL)** | Prevents double-redemption and brute-force guessing. |
| **Main Default Data / Master Catalog** (Default habits template, pack manifests, JSON v2 pointers, `schema_version`, SHA-256 hashes, pricing config) | **Server DB (MySQL)** → cached to **Device** | App updates content/packs without Play Store release. |
| **Daily Habit Logs, Custom Habits, Streaks & Golden Stars** | **User Device Storage (SQLite/Drift)** | Zero server bloat, instant offline writes, child activity stays private. |
| **Game Scores, Quizzes, Stickers & Unlock Badges** | **User Device Storage (SQLite/Drift)** | 100% offline, ultra-fast 60fps updates, zero API latency. |
| **Weekly Parent Dashboard Metrics & Offline Tips** | **User Device Storage (Computed locally)** | Zero behavioral analytics sent to cloud (DPDP safe!). |
| **Dadi-Nani Voice Studio Recordings** | **User Device Storage (Encrypted/App-Private)** | Zero S3 cost forever; children/family voice stays strictly on phone. |
| **Downloaded WebP Images, Opus Audio, SVG Maps & Tracing Paths** | **CDN (S3/CloudFront)** → cached in **Device Storage** | Small initial APK; once downloaded, 100% offline forever. |
| **App Preferences** (Timer, warm filter, volume cap, parent PIN) | **User Device Storage** | Instant startup without internet. |

> **Important Trade-Off & Parent Transparency:** Kyunki habit streaks, custom habits, stickers aur Voice Studio recordings **device storage** par rehte hain, phone change ya app uninstall karne par ye local data erase ho sakta hai.
> * **Entitlements (Paid Pass, Orders, Profiles)** phone change par OTP login se **turant restore** ho jayenge.
> * App Settings mein clear note + **optional manual encrypted local backup/export** (v1.5, Parental Gate protected) diya jayega.

### B. Recommended Tech Stack
* **Frontend:** **Flutter** (Single codebase: Android Mobile + Tablet in v1.0; **iOS/iPad** in v2.0).
* **Local DB:** **Drift (SQLite)** — relational, fast, migration-safe on-device DB.
* **Backend API:** **Node.js (NestJS)** *(Note for Lean MVP: Optionally use Supabase/PostgreSQL + Edge Functions if solo dev wants lower DevOps overhead until 10k+ users).*
* **Server DB:** **MySQL 8** (Tables: `users`, `child_profiles`, `orders`, `payments`, `entitlements`, `gift_codes`, `default_content_manifests`, `default_habits_master`, `app_config`).
* **Media Hosting & CDN:** **AWS S3 + CloudFront** (versioned immutable packs with cache headers).
* **Payments:** **Razorpay** (UPI Intent, UPI QR, UPI Collect, optional UPI AutoPay, Cards, Netbanking).

### C. Asset, Audio & App Size Budget (Corrected v2.0)
* **Base App Shell (APK/AAB):** ~25–35 MB (Flutter engine + procedural games + MVP core UI).
* **Illustrations (WebP):** 200+ illustrations (~40–60 KB each) = **~10–12 MB**.
* **Audio Budget (Opus 32–48 kbps mono instead of MP3!):** MP3 se ~40–50% chhota aur crisp voice quality:
  * MVP Core Audio Pack (Hindi OR English): **~15–22 MB**
  * Full v2.0 Audio Library (100+ items × 3 tiers + stories + shlokas, per language): **~45–75 MB**
* **Pack Manager UX:** Parents download only the language & module packs they want, with **pause/resume support** for flaky 3G/4G networks, visible MB size, SHA-256 verification, and **"Free Up Space / Clear Pack"** button.

---

## 5. Responsive UI & Offline Reliability Rules

* **Mobile Portrait:** 2 columns per row, generous card spacing, minimum **56×56 dp** touch targets.
* **Tablet Landscape:** 4–5 columns + **Split-View** detail pages (list left, card + audio + benefits right).
* **Localization & Script Readiness:** All UI strings externalized (`i18n` keys Day 1) so Marathi, Tamil, Telugu, Gujarati, Bengali, Kannada packs add easily in v2.0. Clarify **Parent UI = English/Hinglish**, **Kids Learning = Hindi (Devanagari) + English**.
* **Budget Phone Optimization:** Test on 2–3 GB RAM Android phones; lazy-load images per active screen; handle background-audio battery killers gracefully.

---

## 6. Reusable JSON Content Schema (v2 — Tier-Specific Audio & Versioning)

> **Fix (v2.0):** Purane schema mein sirf ek `audio` object tha. v2 mein `audio` har age tier (`1_2`, `3_4`, `5_6`) ke andar hai + `schema_version`, `updated_at`, `content_hash`, aur **separate schemas** games/tracing ke liye (e.g., `game_config_schema`, `tracing_svg_schema`, `room_hotspot_schema`).

```json
{
  "schema_version": 2,
  "id": "fruit_mango",
  "category": "fruits",
  "pack_id": "gyan_nature",
  "updated_at": "2026-12-22T00:00:00Z",
  "content_hash": "sha256:9f86d081884c7d65...",
  "image": "nature/fruits/mango.webp",
  "name": { "hi": "आम", "en": "Mango" },
  "age_content": {
    "1_2": {
      "tagline": { "hi": "मीठा फल", "en": "Sweet Fruit" },
      "audio": {
        "hi": "audio/v1/fruits/mango_1_2_hi.opus",
        "en": "audio/v1/fruits/mango_1_2_en.opus"
      }
    },
    "3_4": {
      "color": { "hi": "पीला", "en": "Yellow" },
      "taste": { "hi": "मीठा", "en": "Sweet" },
      "audio": {
        "hi": "audio/v1/fruits/mango_3_4_hi.opus",
        "en": "audio/v1/fruits/mango_3_4_en.opus"
      }
    },
    "5_6": {
      "benefits": {
        "hi": "विटामिन A और प्राकृतिक ऊर्जा देता है।",
        "en": "Rich in Vitamin A and natural energy."
      },
      "care": {
        "hi": "अच्छे से धोकर खाएं; संतुलित मात्रा में खाना पेट के लिए अच्छा है।",
        "en": "Wash well before eating; enjoy in moderation."
      },
      "audio": {
        "hi": "audio/v1/fruits/mango_5_6_hi.opus",
        "en": "audio/v1/fruits/mango_5_6_en.opus"
      }
    }
  }
}
```

*Validation Pipeline:* Har JSON update deploy se pehle automated schema validator + broken-link check pass karega taaki bad JSON kabhi user device app crash na kare.

---

## 7. Payments (Razorpay + UPI), Trial & Pricing Plan

### A. Supported Razorpay Payment Options (UPI-First)
Parents ko **Parental Gate pass karne ke baad** frictionless checkout milega:
* **UPI Intent (Mobile Recommended):** One-tap *Google Pay, PhonePe, Paytm, BHIM* app switch.
* **UPI QR Code (Tablet Best!):** Tablet screen par QR dikhe → parent apne phone se scan karke pay karein.
* **UPI ID / Collect:** Manual VPA entry fallback.
* **Cards / Netbanking:** Secondary fallback.
* **Auto-Debit Choice (Trust Feature!):** Annual Pass par default **One-Time UPI Pay (No Auto-Renew)** select hoga; optional **UPI AutoPay** sirf parent ke explicit toggle karne par on hoga (with 1-tap cancel instructions).

> [!WARNING]
> **Critical Google Play Store Policy Check (India):**  
> Agar app **Google Play Store** par digital content unlock karne ke liye **Razorpay** use karta hai, toh Google Play standard policy ke under aap silently Play Billing bypass nahi kar sakte. Aapko ye 2 compliant paths follow karne honge:
> 1. **In-App Razorpay via Google Play Alternative Billing / User Choice Billing (India):** Google ke official Alternative Billing program mein enroll karein, approved transaction reporting integrate karein, aur model mein **~11% Play service fee** factor in karein (15% standard se ~4% kam).
> 2. **External Web Checkout / Direct Website Store (`pay.yourapp.com`):** Gift Box & Web Annual Pass promotions website/WhatsApp/email ke through (0% Play fee; sirf GST + Razorpay fee). App ke andar Play-compliant UI rakhein. *(Note: iOS App Store par in-app external Razorpay allowed nahi hota without Apple regional entitlements—v2.0 mein separate review zaroori.)*

### B. Security Flow (Razorpay Verification)
1. Client requests `/api/orders/create` (server sets amount from DB `app_config` — never trust client price!).
2. Parent completes UPI/Card payment on Razorpay Checkout.
3. **Server-side HMAC signature verification** (`razorpay_order_id + "|" + razorpay_payment_id`).
4. **Razorpay Webhooks** (`payment.captured`, `payment.failed`, `refund.processed`, `subscription.cancelled`) handle flaky internet & update `entitlements` reliably.
5. Client refreshes **Signed Offline Entitlement Token** (cached securely on device).
6. Auto-generate **GST Tax Invoice** PDF downloadable from Parent Corner.

### C. Trial Model: "No-Card 7-Day Full Access Preview"
> **Upgrade (v2.0):** Purana 48-hour wall-clock trial busy working parents ke liye bahut chhota tha.
* **7 Days Free Preview** (ya **5 active play sessions**, whichever comes first in config test).
* **No Card / No UPI Mandate required** at install.
* **Anti-Abuse:** Trial start timestamp Server DB mein `user_id` / parent login ke saath bind hota hai (reinstall reset rukta hai).
* **Gentle Expiry Message:** *"Aapka 7-day free preview poora hua! Poori duniya unlock karne ke liye Mummy-Papa ko bulayein."* (Zero dark patterns, zero popup spam on child screens.)

### D. Structured "Good / Better / Best" Pricing Ladder (All prices incl. 18% GST)

> **Update (v2.0.1):** Removed conflicting `₹299` Individual Pack from the main paywall to eliminate decision fatigue. A single **₹199 Module Pack** *(Mythology OR Nature)* is reserved **only** as a quiet post-trial downsell if a parent skips all 3 main plans.

| Tier | Plan Name | Billing Type | Price (incl. GST) | Effective Cost | Profiles | What's Included |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Free** | **Starter** | Free Forever | **₹0** | ₹0 | 1 Kid | Daily Sanskar Tracker (3 core habits), 2 mini-games, 1 full God story, 6 Nature cards, Bedtime timer. Zero ads. |
| **Good** | **3-Month Trial Pass** | One-Time UPI *(No Auto-Debit)* | **₹149** | ~₹50 / mo | 1 Kid | Full app access + Dadi-Nani Voice Studio *(on-device)* for 90 days (no PDFs). Low-risk trust tier. |
| **Better** ⭐ | **Annual Family Pass** *(Most Popular)* | Yearly *(One-Time UPI default; optional AutoPay)* | **₹399 / yr** *(Launch: ₹299/yr)* | ~₹33 / mo *(Launch: ₹25)* | **Up to 3 Kids** | **All-in-One Active Access:** Beats `4 × ₹149 = ₹596` (**save 33%**), 50+ Printable PDFs, Voice Studio, all updates while active. |
| **Best** | **Founding Lifetime** *(Best Value)* | One-Time UPI / Cards | **₹999** *(7-Day Offer: ₹799)* | ~₹166 / yr *(over 6 yrs)* | **Up to 3 Kids** | **Forever Access:** Breaks even in **2.5 yrs** (**2 yrs** at ₹799). Includes all future modules, regional languages & grandfathered price protection. |

#### Upgrade Credit Rules (Zero Buyer's Remorse)
* **3-Month → Annual** within 30 days: Pay only the difference (**₹250** regular / **₹150** launch).
* **Annual → Lifetime** within 60 days: Full **Annual paid amount credited** (pay **₹600** for ₹999 Lifetime, or **₹400** if Early-Bird eligible).

### E. Net Unit Economics per Sale (After 18% GST, Play & Razorpay Fees)

| Plan & Price (incl. 18% GST) | GST (18% incl.) | Pre-GST Value | **Net via Direct Web / External UPI** *(~0–2% PG)* | **Net via Play Store Alt Billing** *(~11% Play + ~0–2% PG)* |
| :--- | :--- | :--- | :--- | :--- |
| **3-Month Pass — ₹149** | ₹22.73 | ₹126.27 | **~₹123 – ₹126** | **~₹109 – ₹112** |
| **Annual Launch — ₹299** | ₹45.61 | ₹253.39 | **~₹246 – ₹253 / yr** | **~₹218 – ₹225 / yr** |
| **Annual Regular — ₹399** | ₹60.86 | ₹338.14 | **~₹329 – ₹338 / yr** | **~₹292 – ₹301 / yr** |
| **Lifetime Early-Bird — ₹799** | ₹121.88 | ₹677.12 | **~₹658 – ₹677** | **~₹584 – ₹603** |
| **Lifetime Regular — ₹999** | ₹152.39 | ₹846.61 | **~₹823 – ₹847** | **~₹730 – ₹753** |

*(Verify exact Razorpay UPI platform fee/plan & Google Play India Alternative Billing service fee percentage at launch, as regulations/rates can update.)*

### F. Price-Hike Ladder & Grandfathering Policy (New Users Only)
* **Phase 1 (MVP v1.0 — First 1,000 families):** Annual **₹299** | Lifetime **₹799**
* **Phase 2 (v1.5 — Solar System, Tracing, Voice Studio):** Annual **₹399** | Lifetime **₹999**
* **Phase 3 (v2.0 — India Map, Heroes, Regional Languages, iOS):** Annual **₹499** | Lifetime **₹1,299**
* **Grandfathering Promise:** Existing Lifetime buyers stay locked forever—zero extra charges ever.

### G. Paywall UX Rule
* Show **max 3 paid cards** (3-Month | **Annual ⭐** | Lifetime), pre-select **Annual Family Pass**, display monthly breakdown (`~₹33/mo`), and surface green trust pill: **“One-Time UPI • No Auto-Debit”**.

---

## 8. Compliance, Safety & Privacy (Google Play Families + India DPDP Act 2023)

1. **Strong Parental Gate (Mandatory):**
   * *Fix (v2.0):* Weak `"Hold 3s"` ya `"8 + 6 = ?"` hata kar **randomized two-digit math (`27 + 16 = ?`)**, **word-based number entry (`"type forty-two"`)**, ya **parent-set 4-digit PIN**.
   * Placed before: Checkout/Razorpay, Settings, Profile Edit, External Links, PDF Export/Share, Voice Studio Recording, Gift Box web info, and Habit *"Done"* approvals (soft gate).
2. **India DPDP Act 2023 (Section 9 — Children's Data):**
   * **Verifiable Parental Consent** recorded at signup (`consent_version`, `consent_timestamp` stored in Server DB).
   * **Zero tracking, zero behavioral profiling, zero targeted ads** for children.
   * **Data Minimization:** Child profile stores only nickname/avatar/age-zone (no full name, photo, school, GPS, or contacts).
   * **On-Device Voice & Activity:** Voice Studio recordings and habit logs stay local on device.
3. **Account & Data Deletion (Mandatory Play Store Policy):**
   * **In-app** *"Delete Account & All Server Data"* option behind Parental Gate **plus a public web deletion URL** (wipes `users`, `child_profiles`, unlinks device cache; financial invoices retained strictly per Indian tax law).
4. **Permissions & SDK Audit:**
   * `RECORD_AUDIO` requested **only when parent opens Voice Studio** (just-in-time, behind Parental Gate; clearly labeled optional).
   * No Advertising ID (`AD_ID`) permission in manifest.
   * Crash/analytics SDKs configured in **strict child-safe / anonymized mode** (zero PII/device fingerprinting).
5. **Child-Safe Navigation:** Soft back-button exit confirmation; zero external social-media popups on kid screens.

---

## 9. "Gift a BalKadam Box" (External Web Store — Physical + Digital)

> **Policy Fix (v2.0):** Play Store policy compliance ke liye Gift Box checkout **app ke andar Razorpay se nahi**, balki **external website / WhatsApp Store (`gift.yourapp.com`)** par chalega. App mein receiver ke liye sirf *"Redeem Gift Code"* screen (behind Parental Gate) hogi.

### A. Box Contents (Consistent with Section 7 Plans!)
1. **Digital Gift Card (QR + Scratch Code):** **1-Year Annual Family Pass** (matches Section 7 plan cleanly—no orphan entitlement!). Option to upgrade to Lifetime later.
2. **Daily Sanskar Magnetic Chart:** Fridge/wall chart with reusable star/smile magnets.
3. **Flashcards Deck (30–40 laminated cards):** Gods, Heroes, Planets & Nature care facts.
4. **Sticker Book & Coloring Sheets.**
5. **1 Wooden/Board Family Game:** India Map Puzzle (Survey of India–compliant!) or Memory Match deck.

### B. Realistic Unit Economics (Per Box — **Prepaid UPI Only** to Avoid COD RTO!)

| Line Item | Launch Price: **₹1,299** | Regular Price: **₹1,499** |
| :--- | :--- | :--- |
| Printing & Packaging (300–500 bulk) | ₹280 – ₹420 | ₹280 – ₹420 |
| Shipping (Shiprocket / Delhivery) | ₹80 – ₹130 | ₹80 – ₹130 |
| Blended GST (12–18% est. — confirm HSN with CA) | ₹139 – ₹198 | ₹160 – ₹228 |
| Razorpay PG Fee (0–2% + GST) | ₹0 – ₹31 | ₹0 – ₹35 |
| Fulfillment, Damage & Returns Reserve | ₹60 – ₹100 | ₹60 – ₹100 |
| **Estimated Net Margin** | **~₹420 – ₹740** | **~₹586 – ₹919** |

### C. Zero-Risk Validation & Security
* **Pre-order Waitlist First:** Bulk print se pehle external landing page par 50–100 pre-order demand test karein.
* **Secure Gift Codes:** Cryptographically random 12-char alphanumeric codes, rate-limited API redemption, single-use binding in `gift_codes` table.

---

## 10. Success Metrics (KPIs) & Go-To-Market (GTM)

### North Star Metric
**Weekly Active Learning Families (WALF):** Wo families jinhone ek hafte mein kam se kam **3 sessions complete** kiye ya **3+ Daily Sanskar habits approve** kiye.

### Core KPI Targets (First 90 Days Post-Launch)
* **Day 1 / Day 7 / Day 30 Retention:** `> 45%` / `> 22%` / `> 12%`
* **7-Day Trial-to-Paid Conversion:** `5% – 8%`
* **UPI Checkout Success Rate:** `> 90%`
* **Offline Pack Download Completion:** `> 92%`
* **Crash-Free Sessions:** `> 99.5%`
* **Average Rating (Play Store):** `≥ 4.5 ★`

### Low-CAC Organic GTM Channels (Phase 1)
1. **Instagram Reels / YouTube Shorts:** Real toddlers practicing *Pranam, Namaste, Bal Hanuman story quizzes* & magnetic chart moments.
2. **Mommy & Parenting Micro-Influencers** (Tier 1 & Tier 2 Hindi-belt cities) via gifting codes instead of expensive fixed sponsorships.
3. **WhatsApp Referral Hook:** *"Invite a family — both get 15 extra days Free"* (zero spam, Parent Corner only).
4. **Local Preschool Pilots:** Free teacher demos in 5–10 neighborhood play-schools for feedback & word-of-mouth.

---

## 11. Realistic Phased Development & Launch Roadmap

| Phase | Est. Duration | Scope & Key Deliverables |
| :--- | :--- | :--- |
| **MVP (v1.0) — Foundation + Core Loop** | **10–12 Weeks** | • Flutter responsive shell (Mobile + Tablet) + Drift/SQLite local DB<br>• Minimal Server DB (Auth, 3 Child Profiles, DPDP consent, Razorpay + UPI, Entitlements, Manifests, Account Deletion)<br>• Strong Parental Gate + 7-Day Preview<br>• **5 core mini-games** (Bubble, Xylophone, Shape Match, Memory Match, Visual Math)<br>• **3 Mythology profiles** (Ganesha, Krishna, Hanuman) + **25 Nature cards** (pediatrician-reviewed)<br>• Daily Sanskar Tracker (gated approval) + Bedtime Timer + Outcome Parent Dashboard<br>• Warm human Hindi + English Opus audio packs + Play Families Audit & Launch |
| **v1.5 — Depth & Parent Magic** | **+6–8 Weeks** | • Remaining Mythology (Ram, Saraswati, Shiv) + 3 special games + Shanti Corner<br>• **Solar System (Sun + 8 planets + Moon)** & Earth Rotation<br>• Expand Nature to 75+ items + Safe/Unsafe Room scenes<br>• Tracing (`0–9`, shapes, `A–Z`) + Maze + Spot the Difference + Balance Scale<br>• **Local-only Dadi-Nani Voice Studio** + Bedtime Screen-Off foreground audio + 25–50 PDFs |
| **v2.0 — Scale, Regions & Platforms** | **+8–12 Weeks** | • **Survey of India–compliant India Map Coloring** (28 States + 8 UTs)<br>• History Heroes (editorial-reviewed) + Devanagari Tracing (tablet-first)<br>• **iOS / iPad Launch** (Apple Kids Category compliant)<br>• Regional languages (Marathi, Tamil, Telugu, Gujarati) + Inclusive Festivals Pack<br>• External Website **Gift Box Pilot (50–100 boxes)** |
| **Future Expansion (Post 10k Paid Families)** | **Year 2+** | • Screen-free Offline Audio Story Box (~₹2,500–₹3,999)<br>• Preschool / Play-School Classroom B2B License (₹3,000–₹5,000/yr per classroom) |

---

## 12. Quality, Production & Pre-Launch Checklist

1. **Human Voice-Over Pipeline:** Soft, warm, expressive Hindi & English VO (budget realistically for **800–1,200+ clips** across v1.0–v2.0), normalized to **`-16 LUFS`**, exported as **Opus 32–48 kbps mono**.
2. **Unified Art Direction:** All illustrations in one cohesive cute, pastel, rounded cartoon style (verify zero AI artifacts or cultural inaccuracies).
3. **Editorial & Pediatric Sign-off:** All *fayde/care*, safety warnings, mythology stories, and history scripts reviewed before recording.
4. **Content Validation Script:** Automated JSON v2 schema + audio/image existence + SHA-256 manifest builder before publishing to S3/CloudFront.
5. **Real-Device QA Matrix:** Budget 2–3 GB RAM Android phones, Xiaomi/Vivo/Oppo/Realme (background audio check), 10-inch Android tablets, and flaky-network/airplane-mode testing.
6. **Legal Sign-off:** Survey of India map verification, Google Play Alternative Billing enrollment (India), DPDP consent & privacy policy, GST HSN codes with CA (digital pass vs. physical gift box), and public account-deletion web page.
