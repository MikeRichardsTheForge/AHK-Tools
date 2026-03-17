A **documentation map** is essentially a **dependency and hierarchy model** showing:

1. **Which documents exist**
2. **Where they live**
3. **What they apply to**
4. **What they depend on**

For the Forge tools ecosystem this prevents duplication and ensures that **tool documentation remains lightweight**, while **system rules live in one place**.

The model below assumes:

* Multiple tools (AHK utilities, Pandoc wrappers, HTML processors)
* A shared architecture
* A shared GUI standard
* A shared logging framework
* A shared workflow pipeline

---

# Forge Tools Documentation Map

## Documentation Layers

The documentation ecosystem is divided into **four levels**.

| Level   | Scope                     | Purpose                       |
| ------- | ------------------------- | ----------------------------- |
| Level 1 | Governance                | Why the system exists         |
| Level 2 | System Design             | How the ecosystem works       |
| Level 3 | Tool Documentation        | How individual tools function |
| Level 4 | Operational Documentation | How staff use the tools       |

---

# Level 1 — Governance Documents

These documents apply to **the entire Forge tool ecosystem**.

They are rarely changed.

## Forge Tools Charter

Defines:

* Purpose of the toolset
* Scope boundaries
* Ownership
* Governance model
* Sustainability principles

Used by:

* Management
* Future maintainers
* Project documentation

---

## Forge Tools Roadmap

Defines future direction.

Includes:

* Planned tools
* Planned improvements
* Deprecation planning

---

## Risk and Sustainability Register

Tracks:

* Technical risk
* Dependency risk
* Knowledge risk
* Maintenance risk

---

# Level 2 — System Design Documentation

These documents define **rules that apply to every tool**.

This prevents repeating the same information in every tool specification.

---

## Forge Tools Architecture Overview

Defines the ecosystem architecture.

Example data flow:

```
DOCX
 ↓
Pandoc Conversion
 ↓
HTML Cleanup Tools
 ↓
Forge Formatting Tools
 ↓
Validation Tools
 ↓
Drupal Publishing
```

Contents:

* System diagram
* Tool categories
* Data pipeline
* Dependencies

---

## Forge Tools Design Specification

Defines core technical rules.

Includes:

* File structure
* Naming conventions
* Logging standards
* Error handling
* Configuration rules
* Output standards

---

## GUI Design Specification

Defines the standard layout for all GUI tools.

Includes:

* Grid system
* Title placement
* Icon placement
* Button alignment
* Colour palette
* Window dimensions

All tools reference this document.

---

## Tool Developer Handbook

Explains how to build new tools.

Includes:

* AHK coding conventions
* Launcher system
* Logging framework
* File structure
* GUI requirements
* Testing procedures

Audience:

* Future developers
* Maintainers

---

## Integration Specification

Defines how tools interact.

Includes:

* File hand-off rules
* Input/output formats
* Command line parameters
* Automation standards

---

# Level 3 — Tool Documentation

Each **individual tool** has its own documentation package.

This documentation is **lightweight** because system rules are already defined in Level 2.

---

## Tool Documentation Package

Each tool receives the following documents.

### Tool Specification

Purpose and behaviour.

Contents:

* Tool name
* Purpose
* Problem solved
* Inputs
* Outputs
* Dependencies

---

### Functional Specification

Defines detailed behaviour.

Includes:

* GUI behaviour
* Input handling
* Output behaviour
* Error handling
* Edge cases

---

### User Guide

Written for non-technical users.

Includes:

* When to use the tool
* Step-by-step instructions
* Screenshots
* Expected output

---

### Quick Reference Guide

Single page guide.

Includes:

* Purpose
* Typical workflow
* Common errors

---

### ReadMe

Distributed with the tool.

Includes:

* Installation
* Dependencies
* Version history
* Known issues

---

### Change Log

Tracks version changes.

---

# Level 4 — Operational Documentation

These documents describe **how tools are used in the Forge production workflow**.

---

## Forge Production Workflow

Describes the full editorial pipeline.

Example:

```
Author DOCX
 ↓
Pandoc Conversion
 ↓
HTML Cleanup Tools
 ↓
Forge Formatting Tools
 ↓
Accessibility Validation
 ↓
Upload to Drupal
```

---

## Standard Operating Procedures

Each SOP describes a **specific operation**.

Examples:

| SOP                 | Purpose                    |
| ------------------- | -------------------------- |
| DOCX Conversion     | Convert Word files to HTML |
| HTML Cleanup        | Apply regex cleanup        |
| Quote Formatting    | Create Forge quotes        |
| Table Formatting    | Apply Forge table styling  |
| Accessibility Check | WCAG validation            |

---

## Troubleshooting Guide

Provides solutions to common failures.

Example:

| Problem                  | Cause               | Fix            |
| ------------------------ | ------------------- | -------------- |
| Pandoc fails             | Path incorrect      | Update config  |
| Regex tool corrupts HTML | Incorrect selection | Restore backup |

---

# Level 5 — Reference Documentation

These documents support **technical work**.

---

## Regex Reference

Lists patterns used in Forge tools.

Examples:

* URL detection
* Footnote fixes
* Header cleanup

---

## Forge HTML Styling Reference

Lists Forge classes.

Example:

| Element | Class        |
| ------- | ------------ |
| Tables  | forge-table  |
| Quotes  | forge-quote1 |
| Quotes  | forge-quote2 |

---

## Tool Catalogue

Complete list of tools.

Example:

| Tool           | Function                 |
| -------------- | ------------------------ |
| Quote Builder  | Create Forge quotes      |
| Table Wrapper  | Wrap tables              |
| Header Cleaner | Remove Pandoc attributes |

---

# Documentation Hierarchy Diagram

```
Forge Tools Documentation
│
├─ Governance
│  ├─ Forge Tools Charter
│  ├─ Roadmap
│  └─ Risk Register
│
├─ System Design
│  ├─ Architecture Overview
│  ├─ Design Specification
│  ├─ GUI Design Specification
│  ├─ Tool Developer Handbook
│  └─ Integration Specification
│
├─ Tool Documentation
│  ├─ Tool Specification
│  ├─ Functional Specification
│  ├─ User Guide
│  ├─ Quick Reference
│  ├─ ReadMe
│  └─ Change Log
│
├─ Operations
│  ├─ Production Workflow
│  ├─ SOPs
│  └─ Troubleshooting Guide
│
└─ Reference
   ├─ Regex Reference
   ├─ HTML Styling Reference
   └─ Tool Catalogue
```

---

# How This Prevents Documentation Sprawl

Without this structure, every tool ends up repeating:

* GUI rules
* logging rules
* architecture
* coding standards

By centralising them:

* **Tool documentation becomes small**
* **Maintenance becomes manageable**
* **Future developers can onboard quickly**

---

✅ In practice this gives you roughly:

| Documentation Type    | Count |
| --------------------- | ----- |
| System documents      | 8     |
| Operational documents | 5     |
| Reference documents   | 3     |
| Per-tool documents    | 6     |

For **10 tools**, total documentation ≈ **76 documents**, but most are **templates reused repeatedly**.

---

If you want, the next step I would recommend is building the **Forge Tools Documentation Tree** that shows **exactly where each document should live in the repository**, which will make this system much easier to maintain.
