# Design Direction - Muhi Library Mobile

**Product:** Muhi Library (`perpus_mobile`) - SMK Muhammadiyah 1 Yogyakarta  
**Dial:** `ENERGY 1 / RHYTHM 1 / MOTION 1` (calm, legible, academic utility)

## Palette & WCAG AA Tokens
- **Primary:** Deep Navy `#1A2A4A` (`onPrimary: #FFFFFF`, contrast `14.25:1`)
- **Accent:** Warm Amber `#D4A843` (`onAccent: #1A2A4A`, contrast `6.43:1`); for text links and icons on light surfaces (`#FFFFFF` / `#F8FAFC`), use `AppColors.accentText` (`#92680B`, contrast `>= 4.77:1`).
- **Background & Surfaces:** `#F8FAFC` canvas, `#FFFFFF` cards (`AppColors.surfaceContainerLowest`), `#E2E8F0` / `#CBD5E1` subtle hairline borders.
- **Text & Muted Tokens:** `#0F172A` (`onSurface`), `#475569` (`onSurfaceVariant`, `7.24:1`), `#64748B` (`textMuted`, `4.55:1` on `#F8FAFC`).
- **Semantic Status:** Success `#047857` (`5.48:1`), Warning `#B45309` (`5.02:1`), Danger `#DC2626` (`4.83:1`), Info `#2563EB` (`5.17:1`) with white text, or dark container text (`#064E3B`, `#78350F`, `#991B1B`, `#1E3A8A`) on light status containers.

## Texture & Motion
- `NoiseOverlay` is scoped exclusively to the Home hero card (`opacity: 0.03`) to add subtle warmth on dark navy without adding global layer overhead across standard list/form screens.
- `AppMotion` respects OS reduced-motion preferences (`mediaQuery.disableAnimations`).

## Layout & Accessibility
- **Phone (`< 600px`):** Bottom `NavigationBar` with 4 destinations (`Home`, `Catalog`, `Loans`, `Profile`).
- **Tablet / Wide (`>= 600px`):** Adaptive `NavigationRail` on the left edge alongside the main content pane.
- **Tap Targets & Keyboard:** Interactive controls maintain `>= 44x44` hit targets, `Semantics` labels, `SkipToContent`, and focusable `InkWell` surfaces.
