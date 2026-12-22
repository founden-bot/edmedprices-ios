# EDmedPrices.com for iPhone

The iPhone app of [EDmedPrices.com](https://edmedprices.com): what US online clinics and pharmacies charge for ED medicines when you pay cash.

- **Compare**: sildenafil, tadalafil, daily tadalafil, vardenafil and avanafil by the price of a dose or a month, and combination products by their listed ingredients. Filter by state, FDA approval and whether the prescription is included.
- **Cost**: what a number of doses adds up to in a month and a year.
- **Saved**: prices you follow, and refill reminders that name no medicine.

Native SwiftUI, iOS 16 and later, no third-party code, no accounts, no tracking. It compares prices and gives no medical advice.

## Data

The app carries a copy of the site's prices (`Resources/Data/feed.json`) and refreshes it from the public feed, `https://edmedprices.com/api/v1/app`. Each price is read on the seller's own page and carries the day it was read.

## Build

`brew install xcodegen && swift scripts/make-icon.swift Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png && xcodegen generate`, then open `EDmedPrices.xcodeproj`. Every push builds an unsigned `.ipa` and the App Store screenshots on GitHub Actions.
