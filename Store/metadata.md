# Store metadata

| Field | Value |
|---|---|
| Store name | Rainroom Mixer |
| Package / bundle id | com.benahmetcelik.rainroommixer |
| iOS cross-promo scheme | webkedi-rainroommixer |
| Category (Play) | Music & Audio (alt: Lifestyle) |
| Category (App Store) | Health & Fitness |
| Target age (Play) | Everyone; follows Families rules (non-personalized ads, parental gate before external links); not a kids-directed app |
| Content rating | Everyone / PEGI 3 / Apple 4+ (no violence, no chat, no gambling, no location) |
| Contains ads | Yes (non-personalized only; interstitial at timer end / long-session return only, capped 10 min / 3 per day, none in first 2 sessions, none with screen off; opt-in rewarded "Try Pro tonight") |
| In-app purchases | `rrm_remove_ads` (non-consumable $2.99), `rrm_pro` (non-consumable $4.99, includes remove ads), `rrm_tip_small` (consumable $0.99, no benefit) |
| Data collected | None by the app. AdMob (non-personalized) as declared in Data safety; mixes stay on device |
| Permissions | INTERNET, WAKE_LOCK, FOREGROUND_SERVICE + MEDIA_PLAYBACK (background audio), POST_NOTIFICATIONS (playback notification); AD_ID removed |
| iOS | UIBackgroundModes audio; no ATT prompt; ITSAppUsesNonExemptEncryption=false |
| Privacy policy URL | https://benahmetcelik.github.io/webkedi-privacy/ |
| Screenshots | Store/screenshots/{en,tr}/ (portrait), delivered by the asset-artist stage |
| AdMob ids | empty in GameBuild.json (Google test ids in the build), wired by release-manager; tools/build_release.sh injects them |
| Locales | en, tr, ar (Store/listing_ar.md; app UI en+tr; Fabrika adds the high-eCPM store locales from en) |
