# Kifiya brand guidelines (central hub)

Official reference: **[Kifiya Brand Hub](https://brand.kifiya.com/)** — logo assets, font downloads, and full policy.

This document is the **project-local** summary and maps rules to Flutter (`lib/theme/`, `lib/app/`).

---

## Logo

- **Full color** — default on **light** backgrounds.
- **On Peacock Green** — white mark on **primary** (`#02404F`) background.
- **On Orange** — white mark on **secondary** (`#EB7D23`) background.

### Usage

| Rule | Detail |
|------|--------|
| **Clear space** | Padding ≥ height of the **“K”** around the logo. |
| **Minimum size** | ≥ **80px** wide (print), **≥ 60px** wide (digital). |
| **Alignment** | Center or **left** in headers — **never** right-align. |

### Do

- Use adequate clear space; keep **aspect ratio**; use **approved** color variants only; place on **contrasting** backgrounds.

### Don’t

- Stretch or distort; change colors arbitrarily; place on busy / low-contrast backgrounds; add shadows, outlines, or effects.

**Assets:** download SVG / PNG / JPG from [brand.kifiya.com](https://brand.kifiya.com/) (Logo Assets section).

---

## Color palette

| Token | Hex | HSL | Role |
|-------|-----|-----|------|
| **Primary** (Peacock Green) | `#02404F` | 191° 96% 16% | Primary UI, teal surfaces, key actions |
| **Secondary** (Orange) | `#EB7D23` | 27° 82% 52% | Accents, highlights, secondary CTAs |
| **Dark** | `#0A1A1F` | 195° 50% 8% | Dark theme scaffold / depth |
| **Light** | `#F3F5F6` | 200° 10% 96% | Light theme scaffold, text on primary |

**Flutter:** `lib/theme/brand_colors.dart` — `BrandColors.primary`, `.secondary`, `.dark`, `.light`. Prefer **`Theme.of(context).colorScheme`** in widgets.

---

## Typography

| Role | Typeface | Use |
|------|-----------|-----|
| **Primary** | **Montserrat** | Body, captions, data labels, general UI text |
| **Secondary (display)** | **Raleway** | Headlines, section titles, navigation labels |

**Approved package:** [Montserrat](https://fonts.google.com/specimen/Montserrat) & [Raleway](https://fonts.google.com/specimen/Raleway) via `google_fonts` in app code. Official zip: [kifiya-brand-fonts.zip](https://brand.kifiya.com/fonts/kifiya-brand-fonts.zip) (from Brand Hub).

**Flutter:** `lib/theme/brand_typography.dart` + `AppTheme` — Raleway on `display*`, `headline*`, `title*`; Montserrat on `body*`, `label*`.

---

## Spacing (4px grid)

All spacing is a **multiple of 4px**.

| Rule | Value |
|------|--------|
| **Base unit** | **4px** |
| **Between major sections** | **48px–64px** |
| **Component inner padding** | **16px–24px** |
| **Between related elements** | **12px** |

**Flutter:** `lib/theme/brand_spacing.dart` — `BrandSpacing.u`, `.sm` (12), `.md` (16), `.lg` (24), `.sectionLo` (48), `.sectionHi` (64), etc.

---

## Flutter file map

| Concern | Location |
|---------|----------|
| Color tokens | `lib/theme/brand_colors.dart` |
| Spacing tokens | `lib/theme/brand_spacing.dart` |
| Montserrat / Raleway | `lib/theme/brand_typography.dart` |
| Light & dark `ThemeData` | `lib/theme/app_theme.dart` |
| System bars vs light/dark | `lib/app/system_ui_style.dart` |
| `ThemeMode.system` | `lib/app/app.dart` |

---

## Templates

Per [Brand Hub](https://brand.kifiya.com/): presentation / document / digital templates — **coming soon** on the site; add links here when published.
