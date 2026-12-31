# PLM Open Data Standard: executive summary

December 28, 2026 · Hutch Helbig · [PDF version](plmods-executive-summary.pdf)

The PLM Open Data Standard (PLMODS) is an open, vendor-neutral data model for managing and revision-controlling engineering data. It defines what a product record contains and the rules that keep that record trustworthy. It is modular by design with a small, stable base that every implementation shares, and modules that add further functions as they are needed. It is a specification, not a software product, and anyone can build applications on it.

## Why it exists

Every engineering organization needs one dependable record of what a product is made of, which files define it, and what changed. PLMODS responds to three problems with how that record is usually kept:

- **Closed systems.** Existing product lifecycle management (PLM) data models are typically closed, expensive, and hard to configure and customize.
- **Data that does not explain itself.** Field names alone rarely tell a person or an AI agent what a value means.
- **Difficult integration.** Connecting a PLM system to other software is harder than it should be. CAD is a clear example: today’s programs and new ones now being developed face the same barrier. An open, documented model gives every tool a common target.

## How it works

PLMODS has two parts; (1) a base that every implementation shares, and (2) modules that attach to it. The base covers the essential functions of product data management (PDM) which are items, revisions, files, bills of materials (BOMs), release, and history.

![Diagram of the PLMODS base model and how modules attach to it. An Item has Item Revisions, and each Item Revision has a Metadata Set, Datasets, and, for parts, a BOM. Optional modules, such as change management, classification, access control, and materials management, attach to the base from outside.](images/plmods-base-and-modules.svg)

Six principles shape the model:

1. **Identity is separate from content.** An item says what something is. Its revisions and versions say what it contained at each point.
2. **Released means fixed.** Once a revision is released, its content never changes. Any correction needs a new revision.
3. **The base stays small.** Custom data and added functions go in defined extension points, so every implementation shares the same base.
4. **Every definition explains itself.** Each type and attribute carries a plain-language description that people and AI agents can read.
5. **Every action has an owner.** Each change traces to a user, or to an AI agent and the user responsible for it.
6. **No vendor is favored.** The model names no required tool, database, or supplier.

A compliant system must also export and import its data in a common JSON format. Each export includes the definitions of any custom types it uses, so the data keeps its meaning when it leaves the system.

## Modular by design

Modularity lets PLMODS grow without its base becoming large or hard to change. The base handles what nearly every engineering organization needs. Further functions are left to modules, such as change management, classification, access control, or materials management.

The standard sets the rules that every module must follow:

- **The base is never altered.** A module adds its own types and links them to base objects. It cannot add to, remove, or redefine anything in the base.
- **Released data stays released.** A module can refer to a released revision without changing it.
- **Behavior is stated up front.** Each module says what happens to its data when a revision is released and when a new one is created.
- **Modules can be removed.** The base data stays complete and valid without them.

For an organization, this means starting with the base and adding only the functions it needs. For developers, it means a module can be built against a stable, documented foundation.

Organizations can also tailor the base without a module. They can define their own kinds of parts and documents, with their own attributes, while other PLMODS systems can still recognize them as parts and documents.

The base and the rules for attaching modules come first, so that modules have something dependable to build on. Standards for the modules themselves do not exist yet. Developing them is one of the next tasks for the PLMODS group.

## What it means for you

| Reader | What PLMODS offers | What it asks of you |
| --- | --- | --- |
| Business leaders | Product data in an open, documented form that is not tied to one vendor, and the freedom to add functions as the business needs them | A decision to build or commission software on the standard, and someone to own that work |
| PLM practitioners | Familiar concepts with precise rules for revision, release, BOMs, baselines, and where-used | A focus on the needs of the business you are working with, regardless of its PLM solution |
| Software developers | A defined object model, machine-readable definitions, a JSON format, and clear rules for building modules, with no storage design imposed | Support for every mandatory requirement, so the base works the same way everywhere. Beyond that, tailor the system to the business with custom types, attributes, and modules |

## Is it a good fit?

PLMODS fits organizations that want to own their product data model and have the means to build on it. It is a weaker fit for organizations that need “traditional” PLM. A software firm can build a finished PLM system on PLMODS, but like every PLM or PDM system, it will need some configuration.

| Likely a good fit if you | Likely a poor fit if you |
| --- | --- |
| Want to build PDM or PLM applications, or add to your own | Want a traditional PLM suite from an established vendor |
| Need control of parts, documents, CAD files, BOMs, and releases | Need change management, classification, access control, or materials management before the standards for those modules are ready |
| Want AI agents to read or edit engineering data accountably | Need parallel branches of a design that are later merged |
| Want to start small and add functions as modules over time | Often revise parts in ways that are not interchangeable and need to keep the same number |
