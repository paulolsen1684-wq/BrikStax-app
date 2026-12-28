# App Store Connect: 2.5.0 page checklist

Work through this in App Store Connect > BrikStax. Text to paste is in
`LISTING.md`; images are in `app_store/`. Answers marked "check" are drafts
from the website's privacy policy and the app's code, not confirmed facts:
you are the one who answers Apple, so change them if they are wrong.

## 1. Version page (App Store tab > iOS App > 2.5.0)

| Field | Value |
|---|---|
| Promotional text | `LISTING.md` > Promotional text |
| Description | `LISTING.md` > Description |
| Keywords | `LISTING.md` > Keywords |
| Support URL | `https://brikstax.pages.dev` |
| Marketing URL | `https://brikstax.pages.dev` (optional) |
| What's New | bottom of `IOS_RELEASE_GUIDE.md` |
| Copyright | `2026 Paul Olsen` (check how you want it to read) |
| Build | build 12 (2.5.0), once it has finished processing |
| Version release | Manually release this version (so iOS waits for Android) |

### Screenshots
- iPhone 6.9" display: the 7 files in `app_store/iphone_6.9/`, in order 1-7.
- iPad 13" display: the 4 files in `app_store/ipad_13/`.
- Compare them with the iPhone build first: they were taken on Android.
- Checked 2026-12-27 (2.5.1): the page asks for the 6.3" set as "medium display", and has a
  separate "Face ID (large display)" set that takes `iphone_6.5/`. Update both, plus iPad.

## 2. App Information (left menu)

| Field | Value |
|---|---|
| Name | `LISTING.md` > App name |
| Subtitle | `LISTING.md` > Subtitle |
| Category | Lifestyle (check: or Utilities / Entertainment) |
| Content rights | Says it shows third-party content: set images and data come from Rebrickable, prices from eBay sales (check) |

## 3. App Privacy (left menu), draft answers (check)

From `cloudflare-site/privacy.html`:

| Data type | Collected? | Linked to the user? | Tracking? | Purpose |
|---|---|---|---|---|
| Identifiers > Device ID (random id made on first launch) | Yes | No | No | App Functionality (community, barcode votes) |
| User Content > Photos (Community posts, removed after 6 days) | Yes | No | No | App Functionality |
| Diagnostics > Crash Data, Performance Data (Sentry) | Yes | No | No | App Functionality |
| Contact info, location, purchases, browsing | No | | | |

Privacy Policy URL: `https://brikstax.pages.dev/privacy`

## 4. Age rating

Answer the questionnaire honestly. Points that apply: user-generated content
(the Community feed) and links to shopping sites (affiliate links). No
gambling with money: Briks and the reward rolls are free and can't be bought.

## 5. App Review information

- Sign-in required: No (the app has no accounts).
- Notes: "No account needed. Collection data stays on the device. Add a set by
  number (e.g. 75192) or scan a barcode. The Community feed shows user photos;
  each one is approved by me before it appears, and is deleted after 6 days." (check: the privacy page says photos are approved, and CLAUDE.md mentions trusted users, so confirm every post really is reviewed by you)
- Note: the app has no Report or Block button for Community posts. Apple's
  guideline 1.2 on user-generated content may ask for one (check).
- Contact: your name, phone and email.

## 6. Submit

Add for Review > Submit to App Review. With manual release chosen, approval
does not publish it; press Release when Android is ready.
