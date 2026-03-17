The technique used by large technical documentation teams is commonly called **single-source documentation** (sometimes *docs-as-code*). The idea is simple: **write the information once in Markdown and generate multiple document types from it automatically**.

For your Forge tools environment this would allow you to maintain **one canonical Markdown file** and produce:

* Policy documents
* Technical specifications
* User guides
* Quick reference sheets

without duplicating text.

Because you already plan to use **Obsidian** and **Pandoc**, the workflow fits naturally.

---

# Concept: Single-Source Documentation

Instead of maintaining separate documents:

```
QuoteBuilder Specification
QuoteBuilder User Guide
QuoteBuilder SOP
QuoteBuilder Quick Reference
```

You maintain **one master document**.

Example:

```
QuoteBuilder.md
```

Sections within the document are tagged by **document role**.

---

# Example Single-Source Markdown

```markdown
---
title: Quote Builder Tool
tool: Quote Builder
version: 1.0
classification: OFFICIAL
---

# Overview

Quote Builder converts selected HTML text into Forge quote blocks.

[policy]
This tool is approved for use in the Forge editorial workflow.

[spec]
The tool operates on selected HTML within Visual Studio Code.

[user]
Use this tool when converting quotations in Forge articles.

---

# Inputs

[spec]
The tool accepts highlighted HTML text.

[user]
Highlight the quotation before launching the tool.

---

# Output

[spec]
Output HTML structure:

<div class='forge-quote2'>
    ...
</div>

[user]
The tool replaces the selected text automatically.

---

# Troubleshooting

[user]
If nothing happens, ensure text is highlighted.

[spec]
The tool relies on the AHK function `GetSelectedText()`.

---

# Quick Reference

[quick]
1. Highlight quote
2. Run Quote Builder
3. Confirm output
```

This document contains **four different documentation types simultaneously**.

---

# Pandoc Filtering

During export, Pandoc can be instructed to **include only certain sections**.

Example exports:

### Specification

Include:

```
[spec]
```

### User Guide

Include:

```
[user]
```

### Policy Document

Include:

```
[policy]
```

### Quick Reference

Include:

```
[quick]
```

Everything else is excluded.

---

# Resulting Documents

From **one Markdown file** you generate:

```
QuoteBuilder_Specification.docx
QuoteBuilder_UserGuide.docx
QuoteBuilder_Policy.docx
QuoteBuilder_QuickRef.docx
```

---

# Why This Works Well for Forge

Your tool ecosystem will likely grow to:

* 15–30 tools
* each with 5–6 documentation artefacts

Without single-source documentation you could end up maintaining **150+ documents**.

With single-source:

* ~30 master documents
* automated output generation

---

# Obsidian Integration

Inside Obsidian the file behaves like a normal document.

The graph will link:

```
Quote Builder
   │
   ├── Tool Developer Handbook
   ├── Forge Formatting Rules
   └── HTML Styling Reference
```

Your knowledge map remains intact.

---

# Word Template Integration

Each exported document type uses a **different Word template**.

Example templates:

```
forge-policy-template.docx
forge-spec-template.docx
forge-userguide-template.docx
forge-quickref-template.docx
```

This allows:

* different title pages
* different formatting
* classification markings

---

# Example Automation Script

Your existing AHK tools could run something like:

```
ExportToolDocs.ahk
```

Workflow:

```
Select Markdown file
        ↓
Choose document type
        ↓
Run Pandoc
        ↓
Generate DOCX
```

---

# Additional Enhancement: Reusable Content Blocks

You can also reuse common text.

Example:

```
!include logging-standard.md
```

So the **logging policy** only exists in one place.

---

# Documentation Dependency Graph

The system eventually looks like this:

```
Tool Master Document
        │
        ├── Specification
        ├── User Guide
        ├── Policy
        └── Quick Reference
```

And each tool links to system documents:

```
Tool Spec
   │
   ├── GUI Design Specification
   ├── Integration Specification
   └── Logging Standard
```

Which Obsidian visualises nicely.

---

# Practical Benefit for Your Situation

Given your Forge tooling ecosystem includes:

* AHK utilities
* Pandoc pipelines
* HTML processors
* GUI tools

single-source documentation ensures:

* specifications and user instructions **never drift apart**
* changes propagate automatically
* the documentation graph remains manageable

---

# One Extra Trick That Makes This Even Better

There is an additional technique called **documentation inheritance**.

It allows tools to **automatically inherit sections from system documents**.

For example:

```
All tools inherit:

Logging Standard
Error Handling Policy
GUI Design Rules
```

So those sections never appear in tool documentation unless overridden.

This is extremely powerful in a system like yours.

---

If you like, I can also show you a **Forge-specific Markdown documentation template** designed specifically for:

* Obsidian graphing
* Pandoc export
* Defence-style DOCX documents

It will make the entire documentation ecosystem dramatically easier to manage.
