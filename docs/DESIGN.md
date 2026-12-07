# DocVault Design Specification

- **Source Project**: `DocVault Mobile UI Design` (Google Stitch Project `projects/3594247813102048648`)
- **Design System**: `DocVault — Design System` / `DocVault Warm Material 3` (`assets/canvas_node_node_2134068893432437346`, v1)
- **Target Form Factor**: Mobile Portrait (`390×844dp` Android baseline; container max-width `448px` / `max-w-md`)
- **Inspected Screens**:
  - **Vault Home** (`node_14284451762124182317`, `390×1427`)
  - **Upload Document Sheet** (`node_16181436076319557480`, `390×1019`)

---

## 1. Design Philosophy & All-Ages Accessibility

DocVault is an offline-first personal document vault built for effortless, stress-free access across all ages—from students managing certificates to older parents retrieving vehicle papers or insurance policies in a hurry.

- **Aesthetic**: **Warm Modern Minimalist / Soft Elevated UI** (Material 3-inspired). Pure white elevated surfaces sit cleanly over a warm ivory-gray canvas with `1px` hairline borders and soft diffused shadows. Harsh `2px` black outlines and hard offset drop shadows are strictly avoided.
- **48dp Minimum Touch Targets**: Every primary button, icon button, filter chip, copy control, pin/share action, and toggle row enforces a minimum height/size of `48px` (`min-h-12` / `w-12 h-12`) to prevent mis-taps.
- **Color + Icon Redundancy**: Categories and states never rely on color alone; each category pairs a soft pastel fill with a high-contrast foreground color and a recognizable `Material Symbols Outlined` icon.
- **Tabular Numerals**: Vehicle registration numbers, policy/certificate IDs, file sizes, date values, and expiry countdowns use `tabular-nums` (`font-variant-numeric: tabular-nums`) for clean alignment and rapid scanning.
- **Voice & Copy**:
  - Calm, direct, utility-first tone with zero marketing fluff.
  - Sentence case for document titles, form labels, and empty states; uppercase `label-sm` reserved strictly for micro section eyebrows (e.g., `PINNED`).
  - Specific, verb-first action labels (`+ Upload`, `Save Document`, `Copy`, `Replace`).

---

## 2. Color Tokens

### 2.1 Brand, Canvas & Surface Palette

| Token | Hex | Usage |
| :--- | :--- | :--- |
| `primary` | `#0F766E` | Deep Calm Teal — primary CTAs, active filter/type chips, active toggle track, focus rings, copy/star accents |
| `on-primary` | `#FFFFFF` | Text & icons on `primary` surfaces |
| `primary-soft` | `#CCFBF1` | Soft Teal — `Offline` status pill, active Pin icon button, `Pick PDF / Image` tile, viewer icon container |
| `on-primary-soft` | `#115E59` | Text & icons on `primary-soft` surfaces |
| `canvas` | `#F4F6F9` | Warm ivory-gray app canvas & full-screen viewer background |
| `on-canvas` | `#1E293B` | Default body text on `canvas` |
| `surface` | `#FFFFFF` | Pure white elevated cards, modal bottom sheet, top bar icon buttons, Copy buttons |
| `on-surface` | `#1E293B` | Deep charcoal primary headings & titles on `surface` |
| `surface-muted` | `#EEF2F6` | Muted containers, form inputs, inactive chips, ID copy strips, secondary icon buttons |
| `on-surface-muted` | `#475569` | Slate metadata, reference numbers, placeholders, inactive chip labels |
| `outline` | `#E2E8F0` | `1px` hairline borders, dividers, drag handle |
| `scrim` | `#0F172A` | Modal backdrop overlay (`rgba(15, 23, 42, 0.45)` / `bg-scrim/45`) |

### 2.2 Category Badge Tokens

| Category | Background Token | Hex | Foreground Token | Hex | Material Icon |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Vehicle** | `cat-vehicle` | `#E0F2FE` | `on-cat-vehicle` | `#0369A1` | `directions_car` |
| **Insurance** | `cat-insurance` | `#DCFCE7` | `on-cat-insurance` | `#15803D` | `shield` |
| **Education** | `cat-education` | `#EDE9FE` | `on-cat-education` | `#5B21B6` | `school` |
| **IDs & Other** | `cat-id` | `#FEF3C7` | `on-cat-id` | `#B45309` | `badge` |

### 2.3 Semantic Status Tokens (Expiry Pills)

| Status | Background Token | Hex | Foreground Token | Hex | Example Label |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Valid** | `valid` | `#DCFCE7` | `on-valid` | `#166534` | `Valid · 210d left` |
| **Expiring Soon** | `warning` | `#FEF3C7` | `on-warning` | `#92400E` | `Expires in 14d` |
| **Expired** | `expired` | `#FEE2E2` | `on-expired` | `#991B1B` | `Expired` |

---

## 3. Typography

- **Font Family**: `"Plus Jakarta Sans", sans-serif` across all semantic font roles (`display`, `headline`, `title`, `body`, `label`), loading weights `400`, `500`, `600`, `700`, and `800`.
- **Iconography**: `Material Symbols Outlined` (`wght 100..700`, `FILL 0..1`). Filled state (`'FILL' 1`) is used on pinned `star` icons.

| Token | Font Size | Line Height | Letter Spacing | Weight | Primary Usage |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `display-lg` | `36px` | `42px` | `-0.5px` | `700` (Bold) | Large display numbers / hero headers |
| `display-lg-mobile` | `28px` | `34px` | `-0.4px` | `700` (Bold) | Mobile hero display |
| `headline-lg` | `24px` | `30px` | `-0.3px` | `700` (Bold) | App title (`DocVault`) |
| `headline-md` | `20px` | `26px` | `-0.2px` | `700` (Bold) | Sheet header (`Add Document`) |
| `title-lg` | `17px` | `24px` | `-0.1px` | `600` (SemiBold) | Document card titles, viewer header title |
| `title-md` | `15px` | `20px` | `0px` | `600` (SemiBold) | Pinned card titles, selected filename, toggle label, empty state heading |
| `body-md` | `14px` | `20px` | `0px` | `500` (Medium) | Search input, text inputs, reference numbers (`tabular-nums`) |
| `body-sm` | `12px` | `16px` | `0px` | `500` (Medium) | Subtitles, file size metadata (`tabular-nums`), helper & empty state copy |
| `label-lg` | `15px` | `20px` | `0px` | `600` (SemiBold) | Primary CTAs (`Save Document`, `+ Upload`) |
| `label-md` | `13px` | `18px` | `0.1px` | `600` (SemiBold) | Filter chips, form labels, Copy/Replace buttons, expiry status pills, toast |
| `label-sm` | `12px` | `16px` | `0.2px` | `600` (SemiBold) | `Offline` badge, category pill labels, `PINNED` uppercase eyebrow |

---

## 4. Spacing, Radii, Shadows & Motion

### 4.1 Spacing Scale (`4px` base step)

| Token | Value | Primary Usage |
| :--- | :--- | :--- |
| `xs` | `4px` | Icon-to-label gaps, tight vertical stacks, toggle track padding, chip group gaps |
| `sm` | `8px` | Grid gaps (`Pinned` 3-col, header actions, filter row), badge padding |
| `md` | `12px` | Card internal gaps, input padding, document list vertical gap, compact card padding |
| `lg` | `16px` | Standard card padding (`p-lg`), section gaps, bottom FAB offset |
| `xl` | `24px` | Horizontal CTA padding (`px-xl`), empty state / preview box padding |
| `2xl` | `32px` | Main content bottom clearance (`pb-2xl`), search input left icon offset (`pl-2xl`), toast bottom offset |
| `page-margin` | `16px` | Horizontal screen & sheet margins (`px-page-margin`) |

### 4.2 Border Radii

| Token | Value | Usage |
| :--- | :--- | :--- |
| `sm` | `8px` | Pinned card category icon box (`32×32px`), selected file icon box (`40×40px`) |
| `DEFAULT` / `md` | `12px` | Text/search inputs, primary & icon buttons, Copy/Replace buttons, reference strips, expiry container, reminder buttons |
| `lg` | `16px` | Document cards (`card-action`), pinned cards (`card-interactive-2`), empty state, viewer cards |
| `xl` | `24px` | Modal bottom sheet top corners (`rounded-t-xl`) |
| `full` | `9999px` | Filter chips, category pills, status pills, `Offline` pill, `+ Upload` FAB, toggle switch & thumb, drag handle, toast |

### 4.3 Borders & Elevation Shadows

- **Hairline Border**: `1px solid #E2E8F0` (`border border-outline`) on cards, icon buttons, inputs, inactive chips, preview strips, and sheet top/side edges.
- **Shadows**:
  - `soft-shadow`: `0px 4px 16px rgba(15, 23, 42, 0.05)` — elevated cards, header icon buttons, search bar, active filter chips, primary submit button, toast.
  - `soft-shadow-fab`: `0px 8px 24px rgba(15, 118, 110, 0.24)` — floating `+ Upload` button.
  - `soft-shadow-sheet`: `0px -8px 32px rgba(15, 23, 42, 0.12)` — upward elevation for modal bottom sheet.

### 4.4 Motion & Micro-interactions

- **Design Tokens**:
  - `tactile-press`: `100ms`, delay `0ms`, `ease-out` (used on toggle track/thumb transitions).
  - `sheet-enter`: `240ms`, delay `0ms`, `cubic-bezier(0.2, 0, 0, 1)`.
  - `sheet-exit`: `180ms`, delay `0ms`, `cubic-bezier(0.3, 0, 1, 1)`.
- **Tactile Press Utility (`.soft-press`)**:
  - `transition: transform 120ms ease-out, background-color 120ms ease-out;`
  - `:active:not(:disabled) { transform: scale(0.98); }`
- **Focus Ring**: `focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary` (plus `ring-offset-2` on standalone primary/icon buttons).

---

## 5. Core Component Catalog

Canonical components defined in the Stitch Design System:

| Component | Variant ID | Anatomy & Key Specs |
| :--- | :--- | :--- |
| **Button** | `button-primary` | `min-h-12` (`48px`), `px-xl py-md`, `bg-primary text-on-primary`, `rounded-md`, `soft-shadow soft-press`, `label-lg`; disabled uses `opacity-50 cursor-not-allowed`. |
| **Button** | `button-icon` | `48×48px` (`w-12 h-12`), `bg-surface text-on-surface border border-outline`, `rounded-md`, `soft-shadow soft-press`, `22px` Material icon, required `aria-label`. |
| **Button** | `button-with-icon` | Floating pill CTA: `min-h-12 px-xl py-md bg-primary text-on-primary rounded-full soft-shadow-fab soft-press`, `20px` `add` icon + `label-lg` (`Upload`). |
| **Card** | `card-elevated` | Simple container: `bg-surface border border-outline rounded-lg p-lg soft-shadow`; header (`title-lg` + `body-sm`) and `body-md tabular-nums` reference. |
| **Card** | `card-action` | Primary document card: `bg-surface border border-outline rounded-lg p-lg soft-shadow flex flex-col gap-md`; includes category pill, `title-lg`, `48×48px` Pin & Share buttons, `surface-muted` reference strip with `48px`-tall `Copy` button, and optional semantic expiry pill footer. |
| **Card** | `card-interactive-2` | Compact pinned card: `role="button"`, `bg-surface border border-outline rounded-lg p-md soft-shadow soft-press`; top row (`32×32px` `rounded-sm` tinted category icon + `16px` filled `star` in `primary`) + `title-md` title (`leading-tight`). |
| **Chip** | `chip-action` / `chip-filter-active` | `min-h-12 px-lg py-sm rounded-full soft-press whitespace-nowrap`, `label-md`, `aria-pressed`. Active: `bg-primary text-on-primary soft-shadow`. Inactive: `bg-surface-muted text-on-surface-muted border border-outline`. |
| **Chip** | `chip-input` | Removable file chip: `pl-md pr-sm py-xs bg-surface-muted border border-outline rounded-full`, `label-md` filename + `w-8 h-8` `close` (`16px`) button. |
| **Chip** | `chip-with-icon` | Inline action chip (used as Copy control): `min-h-12 px-md py-sm bg-surface border border-outline rounded-md soft-press`, `16px` `primary` icon + `label-md`. |
| **Input Field** | `input-field-text` | Stacked `<label>` (`gap-xs`): `label-md` label + `<input>` (`min-h-12 px-md py-md bg-surface-muted border border-outline rounded-md body-md`, focus switches to `bg-surface` + `ring-2 ring-primary`). |
| **Input Field** | `input-field-icon` | Search input: `min-h-12 pl-2xl pr-md py-md`, left-anchored `20px` `search` icon at `left-md`, `sr-only` accessible label. |
| **Toggle** | `toggle-standard` / `toggle-label` | `role="switch"` + `aria-checked`. Track `56×32px` (`w-14 h-8 p-xs rounded-full`), thumb `24×24px` (`w-6 h-6 rounded-full`). `toggle-label` wraps `title-md` label + switch in a `min-h-12` flex row. |

---

## 6. Screen Specifications

### 6.1 Screen 1 — Vault Home (`390×1427`)

Layout wrapper: `min-h-screen max-w-md mx-auto bg-canvas flex flex-col`.

1. **Sticky Top Bar**
   - Container: `sticky top-0 z-20 bg-canvas/95 px-page-margin pt-lg pb-md flex items-center justify-between gap-md border-b border-outline`.
   - Left cluster (`gap-sm`):
     - App title: `DocVault` (`headline-lg`, `text-on-surface`, `tracking-tight`).
     - Offline indicator pill: `bg-primary-soft text-on-primary-soft rounded-full px-sm py-xs`, `cloud_off` (`14px`) + `Offline` (`label-sm`).
   - Right cluster (`gap-sm`):
     - **Lock Vault** (`button-icon`, `48×48px`, `lock` `22px`, `aria-label="Lock Vault"`).
     - **Backup & Restore `.zip`** (`button-icon`, `48×48px`, `folder_zip` `22px`, `aria-label="Backup and Restore .zip"`).

2. **Main Content Area** (`flex-1 px-page-margin pt-lg pb-2xl flex flex-col gap-lg`)
   - **Search Bar**: `input-field-icon` on `bg-surface` with `soft-shadow`, placeholder `"Search RC, PUC, insurance, certificates, or ID no..."`. Filters cards live by document title, category/type, and reference number.
   - **Pinned Quick-Access Strip**:
     - Header: `PINNED` uppercase `label-sm` (`text-on-surface-muted tracking-wider`).
     - 3-column equal-height grid (`grid-cols-3 gap-sm items-stretch`) of `card-interactive-2` tiles (e.g., `Driving Licence`, `KL-11 Bike RC`, `Health Insurance`). Tapping opens the full-screen preview overlay.
   - **Category Filter Chips**:
     - Horizontal scroll strip (`flex items-center gap-sm overflow-x-auto no-scrollbar pb-xs`) with `min-h-12` pills: `All` (default active), `Vehicle`, `Insurance`, `Education`, `IDs & Other`.
   - **Document Card List** (`flex flex-col gap-md pb-xl`):
     - Vertical stack of `card-action` cards (`cursor-pointer`).
     - **Header**: Left column has category badge pill (`px-sm py-xs rounded-full`, `15px` category icon + `label-sm` subcategory like `Health Insurance`, `Pollution (PUC)`, `School Certificate`, `Vehicle Insurance`, `Driving Licence`) stacked above `title-lg` title. Right column (`data-no-preview="true"`) holds `48×48px` **Pin** (`star`, `bg-primary-soft text-primary` with `'FILL' 1` when pinned; `bg-surface-muted text-on-surface-muted` when unpinned) and **Share** (`share`, `bg-surface-muted text-on-surface-muted`) buttons.
     - **Reference Strip** (`data-no-preview="true"`): `bg-surface-muted px-md py-xs rounded-md flex items-center justify-between gap-sm` containing `body-md tabular-nums` ID/policy/vehicle number and `48px`-tall `Copy` button (`content_copy` `16px` `text-primary` + `label-md`).
     - **Status Footer** (optional — omitted for non-expiring items such as `Class 12 Marks Card`): Semantic pill (`px-md py-xs rounded-full label-md tabular-nums`) styled with `valid`, `warning`, or `expired` tokens.
   - **Empty Search State**:
     - Shown when search + category filter yield zero cards: `bg-surface border border-outline rounded-lg p-xl text-center soft-shadow` with `No matching documents` (`title-md`) and `Try another keyword or clear the category filter.` (`body-sm`).

3. **Floating Action Button (`+ Upload`)**
   - Fixed bottom-right (`fixed bottom-lg right-lg z-30`), `button-with-icon` pill (`min-h-12 px-xl py-md bg-primary text-on-primary rounded-full soft-shadow-fab soft-press`), `add` (`20px`) + `Upload` (`label-lg`). Opens **Upload Document Sheet**.

4. **Full-Screen Document Preview / Viewer Overlay** (`#doc-viewer-overlay`)
   - Fixed full viewport (`fixed inset-0 z-50 bg-canvas flex flex-col max-w-md mx-auto`).
   - **Header** (`px-page-margin py-md bg-surface border-b border-outline flex items-center justify-between gap-sm`): `48×48px` Back button (`arrow_back` `22px`), truncated `title-lg` document title + `body-sm` document type, and `48×48px` Share button (`share` `22px`).
   - **Body** (`p-page-margin flex flex-col gap-lg overflow-y-auto`):
     - Reference summary card (`bg-surface border border-outline rounded-lg p-lg soft-shadow`): `Reference No.` (`label-md`) + optional semantic status pill, followed by `surface-muted` row with `title-md tabular-nums` reference number and `48px`-tall `Copy` button.
     - Offline document canvas (`flex-1 min-h-80 bg-surface border border-outline rounded-lg p-xl soft-shadow flex flex-col items-center justify-center gap-md text-center`): `64×64px` (`w-16 h-16`) `bg-primary-soft rounded-lg` icon box (`description` `32px` `text-primary`), `Offline Document Ready` (`title-md`), and pinch-to-zoom/share guidance (`body-sm`).

5. **Action Toast**
   - Fixed bottom center (`fixed bottom-2xl left-1/2 -translate-x-1/2 z-50 px-lg py-sm bg-on-surface text-surface rounded-full soft-shadow`), `label-md` message, auto-dismissed after `1800ms`.

---

### 6.2 Screen 2 — Upload Document Sheet (`390×1019`)

Layout wrapper: `min-h-screen max-w-md mx-auto bg-canvas flex flex-col overflow-hidden`.

1. **Background Context & Scrim**
   - Dimmed, non-interactive (`aria-hidden="true" pointer-events-none select-none`) Vault Home preview behind a fixed `bg-scrim/45` (`z-10`) backdrop.

2. **Modal Bottom Sheet Container**
   - `role="dialog" aria-modal="true" aria-labelledby="sheet-title"`
   - `relative z-20 mt-auto bg-surface border-t border-x border-outline rounded-t-xl soft-shadow-sheet flex flex-col`
   - **Drag Handle**: Centered `40×4px` (`w-10 h-1`) `bg-outline rounded-full` inside `pt-sm pb-xs`.

3. **Sheet Header**
   - `px-page-margin py-md flex items-center justify-between border-b border-outline`
   - Left: `Add Document` (`headline-md`, `text-on-surface`).
   - Right: `48×48px` Close `button-icon` (`close` `22px`, `aria-label="Close"`).

4. **Sheet Form Body** (`px-page-margin py-lg flex flex-col gap-lg`)
   - **Source Picker Row & Selected File Preview**:
     - Two equal-height (`grid-cols-2 gap-md items-stretch`) `min-h-12` (`p-md rounded-md soft-press`) action tiles:
       - `Pick PDF / Image`: `bg-primary-soft text-on-primary-soft border border-outline`, `upload_file` (`24px`) + `label-md`.
       - `Take Photo`: `bg-surface-muted text-on-surface border border-outline`, `photo_camera` (`24px`) + `label-md`.
     - **Compact Selected File Preview Strip**: `px-md py-sm bg-surface-muted border border-outline rounded-md flex items-center justify-between gap-sm`:
       - Left: `40×40px` (`w-10 h-10`) `bg-surface border border-outline rounded-sm` icon tile (`picture_as_pdf` `20px` `text-primary`) + truncated filename (`title-md`) + metadata (`body-sm tabular-nums`, e.g., `1.2 MB · Ready offline`).
       - Right: `48px`-tall `Replace` button (`min-h-12 px-md py-xs bg-surface text-on-surface border border-outline rounded-md soft-press`, `label-md`).
   - **Document Type & Title**:
     - `Document Type` (`label-md`) above a wrapped chip row (`flex flex-wrap gap-sm`) of `min-h-12 px-md py-xs rounded-full` chips:
       - `RC` (auto-suggests `"Bike RC"`)
       - `Pollution (PUC)` (auto-suggests `"Honda Activa PUC"`)
       - `Driving Licence` (auto-suggests `"Driving Licence"`)
       - `Vehicle Insurance` (auto-suggests `"Vehicle Insurance Policy"`)
       - `Health Insurance` (auto-suggests `"Star Health Family Policy"`)
       - `School Certificate` (auto-suggests `"Class 12 Marks Card"`)
       - `Other` (auto-suggests `"Personal Document"`)
     - `Document Name` (`input-field-text`, `min-h-12`, placeholder `"Enter document name"`).
   - **Optional Expiry Date Section** (`px-md py-sm bg-surface-muted border border-outline rounded-md flex flex-col gap-md`):
     - `toggle-label` header (`min-h-12`): `Set Expiry Date` (`title-md`) + `56×32px` switch (`bg-surface border-outline` when OFF, `bg-primary` when ON).
     - **Expanded Expiry Details** (revealed when ON, `pt-sm border-t border-outline flex flex-col gap-md`):
       - `Expiry Date`: native date input (`min-h-12 px-md py-sm bg-surface border border-outline rounded-md body-md tabular-nums`).
       - `Reminder Timing`: 2-column grid (`grid-cols-2 gap-sm`) of `min-h-12` buttons (`Remind 15 days before`, `Remind 30 days before`), active in `bg-primary text-on-primary`, inactive in `bg-surface text-on-surface border-outline`.
   - **Optional Reference / ID Number Field**:
     - `input-field-text` labeled `Policy / Vehicle / Certificate No. (Optional)`, placeholder `"e.g., KL-11-AB-1234 or Policy ID"`, formatted with `tabular-nums`.
   - **Primary Footer CTA**:
     - Full-width `Save Document` (`button-primary`, `w-full min-h-12 px-xl py-md bg-primary text-on-primary rounded-md soft-shadow soft-press`, `label-lg`).
