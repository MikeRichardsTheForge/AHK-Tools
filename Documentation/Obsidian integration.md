# Documentation Architecture Using Obsidian

## 1. Role of Obsidian

Obsidian should be treated as the **working knowledge system**, not the official record.

It provides:

* graph visualisation of relationships
* backlinking between documents
* rapid editing
* version control compatibility
* structured documentation development

The official artefact becomes the **generated DOCX**.

---

# Documentation Lifecycle

## Stage 1 — Knowledge Development

Documents exist as **Markdown in an Obsidian vault**.

Characteristics:

* heavily interlinked
* iterative
* informal drafting allowed
* internal notes permitted

Example structure:

```
Forge Tools Vault
│
├─ Governance
│
├─ Architecture
│
├─ Tool Specifications
│
├─ Operations
│
├─ Reference
│
└─ Templates
```

---

## Stage 2 — Review Preparation

Once a document is ready for approval:

1. Metadata is added
2. Internal notes removed
3. Export pipeline run

---

## Stage 3 — Formal Artefact

Markdown is converted to:

* DOCX (for approval)
* PDF (optional)
* archived in Defence DMS

---

# Markdown Structure for Reliable Conversion

If Markdown is going to become **formal documentation**, the formatting must be disciplined.

Recommended conventions:

## Headings

```
# Title
## Section
### Subsection
```

Avoid skipping levels.

---

## Tables

Use standard Markdown tables only.

Example:

```
| Tool | Purpose |
|-----|-----|
| Quote Builder | Create Forge quote blocks |
```

---

## Images

Images should be referenced using relative paths.

```
![[architecture-diagram.png]]
```

These convert well via Pandoc.

---

## Internal Links

Obsidian links:

```
[[Tool Developer Handbook]]
```

For DOCX export they should convert to section references or plain text.

---

# Metadata for Formal Documents

Each Markdown document should contain front matter.

Example:

```yaml
---
title: Forge Tools Architecture Overview
version: 1.0
classification: OFFICIAL
owner: The Forge
author: Forge Development Team
date: 2026-03-14
---
```

Pandoc can convert this into a Word title page.

---

# Export Pipeline

The export system would look like this:

```
Obsidian Markdown
        ↓
Validation Script
        ↓
Pandoc
        ↓
DOCX Template
        ↓
Signed Document
```

Your existing automation tools (AHK + Pandoc) can manage this.

---

# Example Pandoc Command

Typical conversion:

```
pandoc input.md \
--reference-doc=forge-template.docx \
--from markdown \
--to docx \
--output output.docx
```

The **reference DOCX template** controls:

* margins
* fonts
* heading styles
* numbering
* cover pages

You already started designing this earlier.

---

# Recommended Additional Automation

Given your tool ecosystem, three small utilities would make this system robust.

### 1. Markdown Validation Tool

Checks:

* heading hierarchy
* broken links
* missing metadata
* invalid tables

---

### 2. Export Builder

GUI tool that:

* selects Markdown file
* selects template
* runs Pandoc
* outputs DOCX

---

### 3. Documentation Index Generator

Automatically generates:

* table of contents
* document catalogue

from the vault.

---

# Benefits of This System

## Graph-Based Knowledge

Obsidian graph view allows you to visualise:

```
Architecture
     │
Tool Developer Handbook
     │
Quote Builder Specification
     │
Quote Builder User Guide
```

This is extremely valuable for **complex tool ecosystems**.

---

## Reduced Word Editing

Word becomes:

* approval tool
* formatting container

not the authoring tool.

---

## Version Control Compatibility

Markdown works perfectly with Git.

You could later place the entire vault in:

* Git
* SharePoint
* internal repository

---

# Risk Considerations

There are a few issues to plan for.

### Link Translation

Obsidian links will not automatically convert cleanly to Word references.

You may need a preprocessing step.

---

### Diagram Handling

Diagrams created inside Obsidian plugins often export poorly.

Better approach:

* store diagrams as images
* store source diagrams separately.

---

### Classification Markings

Defence documents usually require:

```
OFFICIAL
```

in headers or footers.

This should be handled in the Word template.

---

# Suggested Documentation Vault Structure

```
Forge Tools Documentation
│
├─ 00 Governance
│
├─ 01 Architecture
│
├─ 02 System Design
│
├─ 03 Tool Specifications
│
├─ 04 Operations
│
├─ 05 Training
│
├─ 06 Reference
│
└─ Templates
```

---

# One Strategic Advantage

Using Obsidian for this project will allow you to create a **true documentation knowledge graph**.

Instead of isolated documents you get a map like:

```
Pandoc Pipeline
   │
   ├── DOCX Conversion SOP
   ├── HTML Cleanup Tools
   │       ├── Regex Reference
   │       └── Table Wrapper Tool
   └── Publishing Workflow
```

For long-lived systems like Forge tools this is **far more sustainable than traditional document folders**.


