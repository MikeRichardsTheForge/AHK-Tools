
# The Forge

# GUI Design Specification for AutoHotkey Tools

Version: 1.0
Applies to: All Forge AutoHotkey tools

---

# 1. Purpose

This document defines the **graphical interface design standard** for all Forge AutoHotkey tools.

The goal is to ensure that every tool in the Forge ecosystem:

* Looks visually consistent
* Is immediately recognisable as a Forge tool
* Is easy for non-technical staff to operate
* Can be maintained by future developers

All tools must follow this specification.

---

# 2. Visual Asset Architecture

Each GUI uses **three independent graphical assets**.

These assets must never be merged into a single image.

| Asset              | Format          | Purpose                   |
| ------------------ | --------------- | ------------------------- |
| Background artwork | JPG             | Full interface background |
| Forge logo         | Transparent PNG | Branding element          |
| Tool icon          | Transparent PNG | Tool identification       |

Layer structure:

```
Background JPG
      ↓
Forge Logo PNG
      ↓
Tool Icon PNG
      ↓
Title Text
      ↓
Controls
      ↓
Footer Buttons
```

---

# 3. Background Artwork

The GUI background must be a **single JPG image**.

Requirements:

* File format: `.jpg`
* Used as the base layer of the interface

### Scaling Rules

The image may be scaled to fit the window.

However:

**The aspect ratio must never change.**

Permitted behaviour:

```
Scale proportionally
```

Forbidden behaviour:

```
Horizontal stretching
Vertical stretching
Distortion
```

---

# 4. Forge Logo

The Forge logo must be a **transparent PNG file**.

### Logo Position

The logo must be placed:

```
15 px from the left edge
50 px from the bottom edge
```

### Logo Protection Zone

A protection zone must exist around the logo.

Rules:

* No controls may overlap the logo
* No controls may appear within **15 px to the right of the logo**
* This reserved area protects branding visibility

---

# 5. Footer Button Area

The footer occupies the space **to the right of the logo protection zone**.

Footer buttons must be arranged:

```
Right → Left
```

Example layout:

```
[ Close ]   [ Open Folder ]   [ Open Log ]   [ Run Tool ]
```

Buttons must never encroach into the logo protection zone.

---

# 6. Tool Icon

Each Forge tool must include a **unique icon**.

### Format

```
Transparent PNG
```

### Position

The icon must be placed:

```
15 px below the title bar
95 px from the right edge of the window
```

The icon must remain fully visible and must not overlap controls.

---

# 7. Tool Title

Each GUI must display the tool name prominently.

### Typography

Font:

```
Montserrat Bold
```

Size:

```
39 pt
```

### Position

The title must be positioned:

```
15 px below the title bar
15 px from the left edge
```

The title must not overlap the icon.

---

# 8. Standard GUI Footer

Every Forge GUI must implement the standard footer.

```
Status: Ready

[ Run Tool ]   [ Open Log ]   [ Open Folder ]   [ Close ]
```

### Button Behaviour

| Button      | Behaviour               |
| ----------- | ----------------------- |
| Run Tool    | Executes operation      |
| Open Log    | Opens diagnostic log    |
| Open Folder | Opens working directory |
| Close       | Closes the GUI          |

### Log Button State

| Condition         | Open Log |
| ----------------- | -------- |
| Normal execution  | Disabled |
| Error log written | Enabled  |

---

# 9. Layout Regions

Every interface contains four layout zones.

```
Header Region
Content Region
Footer Region
Branding Region
```

### Header Region

Contains:

* Tool title
* Tool icon

### Content Region

Contains:

* User controls
* Input fields
* Results displays

### Footer Region

Contains:

* Standard button bar

### Branding Region

Contains:

* Forge logo

Controls must never overlap the branding region.

---

# 10. Forge GUI Grid System

All GUIs must follow a **fixed grid layout**.

### Grid Unit

```
1 grid unit = 15 px
```

All layout spacing should align to multiples of this unit.

Examples:

```
15 px
30 px
45 px
60 px
```

---

# 11. Spacing Rules

### Between Related Controls

```
15 px
```

### Between Control Groups

```
30 px
```

Example structure:

```
Group title
↓ 15 px
Control
↓ 15 px
Control
↓ 30 px
Next group
```

---

# 12. Horizontal Alignment

Controls must align to the grid.

Rules:

* Left edges of control groups must align
* Input fields should align vertically
* Buttons should align with other buttons

Avoid arbitrary pixel placement.

---

# 13. Safe Content Region

Controls must remain within the central content region.

Controls must not overlap:

* Tool title
* Tool icon
* Forge logo

This preserves visual clarity and branding.

---

# 14. Window Scaling

If the window size changes:

* Background image must scale proportionally
* Icon and logo placement must remain anchored relative to window edges

Background distortion is never permitted.

---

# 15. Asset Storage

All visual assets must be stored centrally.

Example structure:

```
ForgeTools
│
├─ Assets
│
├─ Background
│   ForgeBackground.jpg
│
├─ Branding
│   ForgeLogo.png
│
└─ Icons
    QuoteBuilder.png
    TableWrapper.png
    PandocConvert.png
```

Tools must reference these files rather than embedding assets in scripts.

---

# 16. Visual Identity Principle

A Forge tool must be immediately recognisable through:

* Background artwork
* Forge logo placement
* Title typography
* Icon placement
* Standard footer layout

All tools must visually appear as part of **one unified Forge software suite**.

Tools that deviate from this layout are considered **non-compliant with the Forge GUI standard**.