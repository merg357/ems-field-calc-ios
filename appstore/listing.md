# EMS Field Reference & Calc — App Store Connect listing pack (PREPARED, not submitted)

Copy mirrors the live Google Play listing for the same app (source:
`/home/hatch/workspace/google-play-apps/ems-field-calc/FILING-PACKET.md` §4 —
the v1.2 FREE + Pro filing copy, which supersedes the paid-model text in
`release/listing/listing-text.md`), with store wording adapted for the
App Store. The clinician / disclaimer lines are preserved verbatim.

## Identity
- **Name:** `EMS Field Reference & Calc` (26)
- **Subtitle:** `2025 AHA cards, timers & calc` (29)
- **Bundle ID:** com.mergifystudios.emsfieldcalc
- **SKU:** ems-field-calc-ios
- **Categories:** Medical / Education
- **Price:** Free app + one $0.99 non-consumable IAP `pro_unlock` (StoreKit product submitted with the version; paywall screenshot in the review pack). No subscriptions.
- **Age rating:** expected 4+ (questionnaire at submission; no objectionable content).

## Promotional text (170 chars)
The field reference, code timers and calculators a working medic uses — 2025 AHA cards, the 30-drug library, O2 countdown and peds doses. The clinical core is free.

## Description
**The field reference, code timers and calculators a working medic actually uses — built on the 2025 AHA Guidelines.**

EMS Field Calc is a clipboard replacement for on-shift use: the algorithm cards, the timers that keep a code on schedule, and the field math, in one offline app with glove-sized targets.

**Reference cards — 2025 AHA, cited to source:**
- **BLS** — CPR quality targets, AED, and the 2025 choking sequence (alternating back blows and thrusts)
- **ACLS** — cardiac arrest (VF/pVT and PEA/asystole), bradycardia, tachycardia with a pulse, post-ROSC care: algorithm steps, drug doses and intervals, cardioversion and defibrillation energies, the Hs & Ts
- **PALS** — arrest, bradycardia/tachycardia, and shock, with weight-based doses in mg *and* mL
- **ACS & STEMI** — 12-lead criteria, field actions, and a tap-through activation checklist
- **Stroke** — CPSS and LAMS scales, last-known-well discipline, alert checklist
- **Drug library** — 30 field drug cards: dose, route, maximum, and the notes that matter (ceilings, windows, "not routine in arrest" flags)
- **Normal vitals by age** and a **sepsis recognition** summary (qSOFA / SIRS)

**Timers & alerts that actually fire:**
- **Epinephrine cycle timer** — 3–5 minute repeating cycles with a dose counter; tap "Dose given" and it re-arms
- **CPR cycle timer** — 2-minute cycles with a 10-second rhythm-check window, plus a 100–120/min compression metronome
- **O2 countdown** (Pro) — cylinder duration to the safe residual, with LOW AIR and AT RESIDUAL alarms
- **Custom timers** (Pro) — one-shot reminders for medications and rechecks
Every alarm fires on screen, by vibration, and as a notification, with a system backup alarm scheduled in case the app is closed.

**Calculators that show their work:**
- **Pediatric weight-based doses** — enter the weight once: epinephrine (mg and mL), defibrillation and cardioversion joules, adenosine, amiodarone, fluids, D10, and more. Nothing is stored
- **O2 duration**, **IV drip rates**, **Parkland burn fluids**, **GCS**, **APGAR**, **MAP** — every formula printed with its result and cited to its standard source

**Free vs Pro:** Free forever — every calculator, all 13 reference cards, the full drug library, the epinephrine and CPR timers. **Pro is a one-time $0.99 unlock** (no subscription) that adds the O2 countdown, custom timers, favorites, and full-text search.

**Private by construction:** no account, no ads, no tracking, no internet permission. There is no field anywhere in the app for patient information — every input is a number or a preset choice, and nothing leaves the device.

**Education and reference only.** EMS Field Calc is not a medical device. It does not diagnose or treat, and it never replaces your assessment, your agency's protocols, or medical control. Verify every result before you act on it.

## Keywords (100 chars)
ems,paramedic,acls,pals,oxygen calculator,iv drip,parkland,gcs,apgar,drug reference,code timer

## URLs
- **Privacy Policy URL:** https://mergifystudios.com/emsfieldcalc/privacy.html
- **Support URL:** https://mergifystudios.com/ (fleet site; app page where published)

## App Privacy label
Data Not Collected — the app is fully on-device (localStorage only), no
accounts, no analytics, no network calls in the core. Declare "Data Not
Collected" at submission. (Local notifications never leave the device.)

## App Review Information
- **Sign-in required:** No.
- **Notes:** All free features are usable with no account and no payment; Pro
  features unlock via the one-time `pro_unlock` in-app purchase. See the
  app's BUILD-RECORD-IOS.md for the bridge surface and the iOS cuts applied
  to the core. Education and reference only — not a medical device; the app
  does arithmetic on user-entered numbers and presents published guideline
  content with citations; it makes no diagnosis, treatment, or
  dose-recommendation claim (the fleet's log-only / no-medical-advice /
  no-dose-recommendation discipline).
