To support a sustainable tool ecosystem for **The Forge production environment**, it helps to structure documentation into **clear tiers**. Each tier serves a different audience: decision-makers, developers, maintainers, and everyday users. Because your toolset includes **AutoHotkey tools, Pandoc pipelines, HTML processing scripts, and GUI utilities**, the documentation must support both **technical maintenance** and **non-technical users in APS/Defence roles**.

Below is a **complete documentation framework** suitable for a mature internal software ecosystem.

---

# Forge Tools – Master Documentation Framework

## 1. Governance and System-Level Documentation

These documents describe **why the toolset exists and how it is governed**. They rarely change but provide critical institutional memory.

### 1.1 Forge Tools Charter

Defines the purpose and scope of the tool ecosystem.

Contents:

* Mission of the Forge Tools ecosystem
* Supported workflows (DOCX → HTML → Forge formatting)
* Relationship to The Forge platform (GovCMS / Drupal)
* Scope boundaries (editorial tooling only)
* Stakeholders and ownership
* Version governance policy

---

### 1.2 Forge Tools Architecture Overview

High-level system description.

Contents:

* System architecture diagram
* Tool categories
* Data flow through the pipeline
* Interaction between tools
* Dependencies (Pandoc, AutoHotkey, VS Code, Stream Deck)

Example architecture layers:

| Layer            | Function              |
| ---------------- | --------------------- |
| Authoring Layer  | Word / Markdown       |
| Conversion Layer | Pandoc                |
| Processing Layer | Regex / HTML tools    |
| Interface Layer  | AHK GUI tools         |
| Automation Layer | Stream Deck launchers |
| Output Layer     | Forge-ready HTML      |

---

### 1.3 Forge Tools Roadmap

Defines future direction.

Contents:

* Planned tools
* Known capability gaps
* Deprecation plan
* Version milestones

---

### 1.4 Risk and Sustainability Register

Essential for long-term maintenance.

Contents:

* Technical risks
* Dependency risks
* Maintainability issues
* Personnel knowledge risks
* Mitigation strategies

---

# 2. System Specification Documents

These define **how the tools are designed**.

### 2.1 Forge Tools Design Specification

Master specification covering the whole ecosystem.

Contents:

* System design philosophy
* UI design standards
* Logging standards
* File naming conventions
* Error handling standards
* Data safety policies

This document becomes the **technical constitution of the project**.

---

### 2.2 GUI Design Specification

You already started this.

Contents:

* Window layout grid
* Icon placement
* Button standards
* Typography rules
* Colour palette
* Background image placement
* Responsive scaling rules

---

### 2.3 Tool Developer Handbook

For anyone building future tools.

Contents:

* Required file structure
* Launcher standards
* Logging framework
* Error handling requirements
* GUI implementation rules
* AHK coding standards
* Naming conventions

---

### 2.4 Integration Specification

Describes how tools interact with each other.

Contents:

* Tool chaining rules
* File hand-off formats
* Environment variables
* Command-line interface rules
* Launch protocols

---

# 3. Tool-Level Documentation

Every individual tool requires a **standard documentation bundle**.

## 3.1 Tool Specification

Defines the purpose and functionality of a specific tool.

Contents:

* Tool name
* Description
* Problem it solves
* Inputs
* Outputs
* Dependencies
* Operating environment

Example:

| Field        | Description                                   |
| ------------ | --------------------------------------------- |
| Tool Name    | Quote Builder                                 |
| Function     | Convert selected HTML into Forge quote format |
| Input        | HTML text selection                           |
| Output       | Styled quote HTML                             |
| Dependencies | AutoHotkey v2                                 |

---

## 3.2 Functional Specification

Defines **how the tool behaves**.

Contents:

* Functional requirements
* User workflow
* GUI behaviour
* Edge cases
* Error conditions
* Logging behaviour

---

## 3.3 User Guide

Written for non-technical staff.

Contents:

* What the tool does
* When to use it
* Step-by-step instructions
* Screenshots
* Troubleshooting

---

## 3.4 Quick Reference Guide

One-page operational cheat sheet.

Contents:

* Purpose
* Typical use
* Key steps
* Common errors

This is the **document people will actually use most often**.

---

## 3.5 ReadMe File

Placed with the tool.

Contents:

* Tool description
* Installation instructions
* Required dependencies
* Known issues
* Version history

---

## 3.6 Change Log

Tracks version updates.

Contents:

* Version number
* Date
* Changes
* Bug fixes
* Compatibility notes

---

# 4. Operational Documentation

These documents describe **how the tools are used within the Forge workflow**.

---

## 4.1 Standard Operating Procedures (SOP)

These describe **specific workflows**.

Example SOPs:

| SOP                          | Purpose                        |
| ---------------------------- | ------------------------------ |
| DOCX Conversion SOP          | Convert Word documents to HTML |
| HTML Cleanup SOP             | Apply regex cleanup            |
| Table Processing SOP         | Apply Forge table styling      |
| Quote Formatting SOP         | Convert quotations             |
| Accessibility Compliance SOP | Verify WCAG compliance         |

Each SOP includes:

* Purpose
* Scope
* Required tools
* Step-by-step workflow
* Expected output
* Validation checks

---

## 4.2 Production Workflow Guide

Describes the **entire publishing pipeline**.

Example workflow:

1. Author submits DOCX
2. Convert using Pandoc
3. Run HTML cleanup tools
4. Apply Forge styling tools
5. Validate accessibility
6. Upload to Drupal

This document ensures **workflow continuity if staff change**.

---

## 4.3 Troubleshooting Guide

Helps diagnose failures.

Examples:

| Problem                  | Cause               | Solution       |
| ------------------------ | ------------------- | -------------- |
| Pandoc missing           | Not installed       | Install Pandoc |
| Regex tool corrupts HTML | Incorrect selection | Restore backup |

---

# 5. Maintenance Documentation

Critical for long-term sustainability.

---

## 5.1 System Maintenance Guide

Contents:

* Updating dependencies
* Updating Pandoc
* Updating AHK runtime
* Tool testing procedures

---

## 5.2 Backup and Recovery Procedures

Contents:

* Backup location
* Version storage
* Recovery steps
* Emergency rollback procedures

---

## 5.3 Decommissioning Guide

When tools become obsolete.

Contents:

* Deprecation process
* Replacement tools
* Archive procedures

---

# 6. Training Documentation

For onboarding staff.

---

## 6.1 Forge Tools Training Manual

Contents:

* Overview of ecosystem
* Core tools
* Typical workflow
* Best practices

---

## 6.2 Instructor Guide

For internal training sessions.

Contents:

* Teaching sequence
* Demonstrations
* Exercises

---

## 6.3 Practical Exercises

Example exercises:

* Convert DOCX to Forge HTML
* Fix broken tables
* Format block quotes

---

# 7. Reference Documentation

Fast reference material.

---

## 7.1 Regex Reference for Forge

Common patterns used in tools.

Examples:

* URL wrapping
* Header cleanup
* Footnote fixes

---

## 7.2 Forge HTML Styling Reference

Lists Forge-specific classes.

Example:

| Element | Required Class                  |
| ------- | ------------------------------- |
| Tables  | `forge-table`                   |
| Quotes  | `forge-quote1` / `forge-quote2` |

---

## 7.3 Tool Catalogue

Complete list of tools.

Example:

| Tool           | Function                  |
| -------------- | ------------------------- |
| Quote Builder  | Creates Forge quotes      |
| Table Wrapper  | Wraps HTML tables         |
| Header Cleaner | Removes Pandoc attributes |

---

# 8. Project Archive Documentation

Captures historical knowledge.

---

## 8.1 Lessons Learned

Document mistakes and improvements.

---

## 8.2 Design Rationale

Explains *why decisions were made*.

Example:

* Why AutoHotkey was chosen
* Why Pandoc pipeline was adopted

---

# Recommended Documentation Structure

```
Forge Tools Documentation
│
├── 01_Governance
│
├── 02_System_Architecture
│
├── 03_Design_Specifications
│
├── 04_Tool_Specifications
│
│   ├── Quote Builder
│   ├── Table Wrapper
│   └── Header Cleaner
│
├── 05_Operations
│
├── 06_Training
│
├── 07_Reference
│
└── 08_Archive
```

---

# Minimum Documentation Required Per Tool

At a minimum, each tool should have:

1. Tool Specification
2. Functional Specification
3. User Guide
4. Quick Reference
5. ReadMe
6. Change Log

---

✅ **Total documentation types in the ecosystem:**
**~22 documents**

This may seem large, but most tools will reuse templates.

---

If you want, I can also produce a **Forge Tools Documentation Map** showing **exactly which documents live at system level vs tool level**, which will prevent duplication and make the system maintainable long-term.
