# Changelog

## [0.2.9] - 2027-01-02

### Fixed

- The search bar in History no longer loses focus or closes the keyboard when
  typing the first character.

### Changed

- App version bumped to `0.2.9+11`.

## [0.2.8] - 2027-01-02

### Added

- The **About UangKu** menu now checks for the latest release on GitHub,
  displays release notes, and opens the APK matching the device architecture.

### Changed

- When the Vehicles module is enabled in Settings, the Vehicles menu moves to
  the bottom tab bar. The **More** tab label is renamed to **Settings**.
- History search now covers all periods instead of only the selected month. The
  period selector is hidden while search is active.
- Vehicle type, fuel type, and vehicle expense type labels are now translated
  when English is selected.
- App version bumped to `0.2.8+10`.

## [0.2.7] - 2027-01-01

### Added

- Tank level after refueling on the fuel transaction form now uses liters based
  on the vehicle's tank capacity, with a synchronized slider and manual number
  input. Liter values are converted to percentages for storage and remain
  compatible with the API.
- Vehicle expense history displays the tank level in liters when tank capacity
  is available, or as a percentage if not set.

### Changed

- Vehicle tank capacity must be set before recording fuel tank levels in liters;
  the form shows a hint if capacity is not filled in yet.
- New transactions are saved locally without triggering automatic sync. Changes
  are sent on the next sync, such as via the sync button, pull-to-refresh, or
  scheduled sync.
- Sync follows changes from UangKu web 0.8.1–0.8.2.
- App version bumped to `0.2.7+9`.

## [0.2.6] - 2026-12-15

### Added

- Quick transaction amounts can now be managed per account, up to 12 amounts.
  Defaults for new accounts: `25.000`, `50.000`, `100.000`, and `250.000`.
- Calculator button on transaction and budget amount inputs. The calculator
  supports `+`, `−`, `×`, `÷`, decimals, and negative signs.
- Quick amounts appear as buttons on the new and edit transaction forms.

### Changed

- Mobile settings sync follows `quickAmounts` from UangKu web 0.7.x. Quick
  amount changes from the web are pulled to the device.
- App version bumped to `0.2.6+8`.

### Fixed

- The **This month's budget** card and category budget progress on the Summary
  screen are now hidden when the Budget module is disabled.

## [0.2.5] - 2026-12-12

### Changed

- The **Logout** menu was moved from the Settings page to the **More** tab,
  right below **About UangKu**. The logout confirmation dialog is preserved.
- App version bumped to `0.2.5+7`.

## [0.2.4] - 2026-12-12

### Added

- **Category emoji** picker alongside basic icons, including previously saved
  custom emojis. Emojis are rendered locally without external services.
- **Average consumption** and **last consumption** vehicle summaries in
  L/100km, using tank level when available with full-to-full fallback.
- **Oil change maintenance reminders** based on kilometer and month intervals.

### Changed

- New account defaults follow web 0.6.1: floating add-transaction button on the
  right, budget module disabled, transaction time disabled, vehicles disabled,
  fiscal period starting on day 1, and Indonesian language.
- Default theme for new devices is now **Catppuccin Mocha**; already saved
  themes are preserved.
- App version bumped to `0.2.4+6`.

## [0.2.3] - 2026-12-12

### Added

- **Try demo account** button on the login screen. The app creates a new demo
  account on the server, logs in directly, and fetches sample data without
  needing a username or password.
- Demo account indicator on the More and Settings pages, including notice that
  demo data is automatically reset after 24 hours.

### Changed

- App version bumped to `0.2.3+5`.

## [0.2.2] - 2026-12-11

### Added

- **Indonesian/English** language switcher; UI labels, dialogs, validations,
  buttons, and date formats follow the selected language.
- **Budget** feature toggle; the Budget menu is hidden from navigation when
  disabled.
- **Vehicles** feature toggle in Settings.
- Vehicles module: list, add, edit, delete, vehicle details,
  expense/fuel/odometer summaries, and category-to-vehicle linking.
- Vehicle fields on the transaction form: expense type, odometer, fuel liters,
  and tank level.
- Sync support for vehicles, category-vehicle links, and vehicle fields on
  transactions.
- Vehicle labels in history and recent transactions.

### Changed

- Settings sync now sends `budgetEnabled`, `vehicleEnabled`, and `language`.
- Local database schema upgraded to version 2 with vehicle column migrations.
- App version bumped to `0.2.2+4`.

## [0.2.1] - 2026-12-11

### Added

- **Catppuccin** Mocha theme with Lavender accent on the Settings page.
- **Daily** sync schedule in addition to on-open, hourly, and weekly.

### Changed

- App version bumped to `0.2.1+3`.

## [0.2.0] - 2026-12-11

### Added

- Transaction time input setting; the time field is hidden on new transactions
  when disabled.
- Add-transaction button position setting: header, left, or right.
- Feature settings and button position are synced with the UangKu API.

### Changed

- Logout is only available on the Settings page with a Yes/No dialog.
- APK builds now use `--split-per-abi` for arm32 and arm64 only.
- App version bumped to `0.2.0+2`.

### Fixed

- Snapshot sync now reads `transactionTimeEnabled` and `addButtonPosition` from
  the server.

## [0.1.0] - 2026-12-09

### Added

- Offline-first Android app for tracking income, expenses, budgets, and
  categories.
- Automatic sync on app open, hourly, or weekly.
- Account login and registration via the UangKu API.
- 6/12-month charts, expense breakdown, and overspending warnings.
- CSV export/import, light/dark themes, and fiscal period settings (days 1–31).

### Changed

- Android package name changed to `app.arifnurrohim.uangku`.
- App icon uses the Material `account_balance_wallet` icon with an adaptive
  icon.

### Fixed

- Termux builds use a project copy in `$HOME` and override `aapt2` only in the
  Termux environment.
- Release signing configuration is read from environment variables and not
  stored in the repository.
