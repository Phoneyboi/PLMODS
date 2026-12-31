# PLMODS: PLM Open Data Standard

PLMODS is an open, vendor-neutral data model for managing and revision-controlling engineering data. It defines what a product record contains and the rules that keep that record trustworthy. PLM practitioners and software developers can build their own applications on it.

PLMODS is a specification, not a software product. The [tools](tools/README.md) in this repository are one example of how to use it.

**Current version:** [0.1.0](https://github.com/Phoneyboi/PLMODS/releases/tag/v0.1.0), approved December 28, 2026 and published as a pre-release. Section 12 of the standard lists its [open issues](standard/README.md#12-open-issues).

## Where to start

| If you want to | Read |
| --- | --- |
| Understand what PLMODS is and whether it fits your organization | [Executive summary](executive-summary/README.md) |
| See the model in use, from first save to a change after release | [Worked example: a hinge](standard/README.md#7-worked-example-a-hinge) |
| Look up a type or attribute | [Data dictionary](standard/README.md#4-data-dictionary) |
| Add your own types, or build a module | [Extension and module rules](standard/README.md#6-extension-and-module-rules) |
| Build a compliant system | [Compliance requirements](standard/README.md#10-compliance-requirements) |
| Try it in a PostgreSQL database, or create your own Item types | [Example SQL and Python tools](tools/README.md) |
| Read everything | [The full standard](standard/README.md) |

## How it works

PLMODS has a small base that every implementation shares, and modules that attach to it. The base covers items, revisions, files, bills of materials (BOMs), release, and history.

![Diagram of the PLMODS base model and how modules attach to it. An Item has Item Revisions, and each Item Revision has a Metadata Set, Datasets, and, for parts, a BOM. Optional modules attach to the base from outside.](executive-summary/images/plmods-base-and-modules.svg)

Functions such as change management, classification, and access control are left to modules. The standard defines how modules attach, but standards for the modules themselves do not exist yet.

## Files for developers

| File | What it is |
| --- | --- |
| [`core-types.json`](standard/core-types.json) | Machine-readable definitions of the standard's own types |
| [`export.schema.json`](standard/export.schema.json) | JSON Schema (2020-12) for the common export format |
| [`sample-export.json`](standard/sample-export.json) | A complete export of the hinge example |

To check an export against the schema, you can use any validator that supports JSON Schema 2020-12. For example, with Python, from the root of this repository:

```sh
pip install jsonschema
```

```python
import json
from jsonschema import Draft202012Validator

with open("standard/export.schema.json", encoding="utf-8") as f:
    schema = json.load(f)
with open("standard/sample-export.json", encoding="utf-8") as f:
    export = json.load(f)

Draft202012Validator(schema).validate(export)
print("The export matches the schema.")
```

The schema does not cover everything. A valid export must also pass the [checks in section 9.3](standard/README.md#93-checks-beyond-the-schema).

## Questions and feedback

Open an [issue](https://github.com/Phoneyboi/PLMODS/issues) to ask a question or report a problem with the standard.

## License

PLMODS is available under the [Apache License 2.0](LICENSE).
