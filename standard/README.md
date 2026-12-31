# PLM Open Data Standard, version 0.1

**Status:** Approved, December 28, 2026.

The PLM Open Data Standard is an open, vendor-neutral data model for managing and revision-controlling engineering data within an organization. PLM practitioners and software developers can build their own applications on it.

The document has 12 sections and an appendix, spread across eight tabs. Each tab’s name gives the sections it contains.

# 1. Purpose, scope, principles, and glossary

## 1.1 Purpose

Engineering organizations need one dependable record of what a product is made of, which files define it, and what changed. The standard provides that record in a form that anyone can implement. It responds to three problems:

- Existing PLM data models are typically closed, expensive, and hard to configure, customize, and integrate.
- They rarely explain their own data well enough for an AI agent to interpret it.
- CAD produced by AI and by code is growing, and it needs the same control as any other engineering data.

## 1.2 Scope

The standard covers the base functions of product data management (PDM).

| In scope | Out of scope |
| --- | --- |
| Items, parts, and documents | Change management, classification, and other PLM functions |
| Metadata Sets, Datasets, and files | Access control: rules about who can see or do what |
| Revisions and versions | Converting an object from one type to another |
| BOMs and assembly structure | Migrating existing data when a type definition changes |
| Baselines and relationships | Data owned by other systems, such as cost in ERP |
| Lifecycle states, check-out, and check-in | Branching and merging |
| Users, groups, and audit history | Database tables and other storage design |

Future modules can add the functions that are out of scope. Section 6 defines how they attach. It is in the “Sections 5–6: Rules and extensions” tab.

## 1.3 Design principles

1. **Identity is separate from content.** An Item says what something is. Its revisions and versions say what it contained at each point.
2. **Released means fixed.** Once a revision is released, its content never changes.
3. **The core stays small.** Custom data goes in Metadata Sets and derived types, so every implementation shares the same core.
4. **Every definition explains itself.** Each type and attribute carries a plain-language description for people and AI agents.
5. **Every action has an owner.** Each change can be traced to a user, or to an AI agent and the user responsible for it.
6. **The model does not favor a vendor.** It names no required tool, database, or supplier.

## 1.4 Glossary

| Term | Meaning |
| --- | --- |
| Item | Something the organization manages by number, such as a part or a document |
| Item Revision | One formal issue of an Item, such as A, B, or C |
| Metadata Set | The attribute values that describe one Item Revision |
| Dataset | A managed set of files that are versioned together |
| Source Dataset | Files that people or code edit directly, such as native CAD files |
| Derived Dataset | Files generated from a source, such as a PDF or a STEP file |
| BOM | Bill of materials: the list of components in an assembly |
| BOM Line | One component and its quantity in a BOM |
| Version | The content of a Metadata Set, Dataset, or BOM as it was at one save |
| Release | The step that approves an Item Revision and locks its content |
| Release Record | The list of exact versions that were released |
| Baseline | A permanent record of an assembly and the revision used at every position |
| Relationship | A typed link from one object to another |
| Type | A definition of a kind of object, including its attributes |
| Derived type | A type that inherits everything from a parent type and adds to it |
| Abstract type | A type that exists only for other types to inherit from |
| Item family | An Item type together with its matching Revision and Metadata Set types |
| Module | An extension that adds a function, such as change management |
| Selection rule | The rule that picks a child revision when a structure is viewed |
| Lifecycle state | The status of an Item Revision, such as In work or Released |

# 2. Object hierarchy

Every type inherits from one root, Object. An indented type inherits from the type above it.

```
Object                      (abstract)
├─ Item                     (abstract) the thing being managed
│  ├─ Part
│  └─ Document
├─ Item Revision            (abstract) a formal issue: A, B, C
│  ├─ Part Revision
│  └─ Document Revision
├─ Versioned Object         (abstract) content that gains versions
│  ├─ Metadata Set          (abstract)
│  │  └─ Item Metadata Set  (abstract)
│  │     ├─ Part Metadata Set
│  │     └─ Document Metadata Set
│  ├─ Dataset               a managed set of files
│  └─ BOM                   the component list of a Part Revision
├─ Version                  (abstract) the content at one save
│  ├─ Metadata Set Version  holds the attribute values
│  ├─ Dataset Version       holds the files
│  └─ BOM Version           holds the BOM Lines
├─ File                     one stored file
├─ Relationship             (abstract)
│  ├─ Has Metadata Set      Item Revision → Item Metadata Set
│  ├─ Has Dataset           Item Revision → Dataset
│  ├─ Has BOM               Part Revision → BOM
│  ├─ BOM Line              BOM Version → child Part
│  ├─ Describes             Document Revision → Part
│  └─ Dataset Reference     Dataset Version → Dataset Version
├─ Release Record           the exact versions that were released
├─ Baseline                 a permanent record of an assembly
├─ Baseline Entry           one position in a Baseline
├─ Actor                    (abstract) whoever performs an action
│  ├─ User
│  └─ AI Agent
├─ Group                    a set of users
├─ Audit Event              who did what, to what, and when
└─ Definition               (abstract) a rule that describes the data
   ├─ Type Definition
   ├─ Attribute Definition
   ├─ Dataset Type
   └─ Lifecycle State
```

## 2.1 Item families

Each Item type has a matching Revision type and Metadata Set type. Deriving a new Item type creates all three. The highlighted boxes show Mechanical Part, which an organization could derive from Part.

![Parallel Item, Revision, and Metadata Set families](images/item-type-families.png)

*Parallel Item, Revision, and Metadata Set families*

Arrows mean "inherits from". Derived Revision types add no attributes, because custom attributes belong only on Metadata Sets. They still give people and AI agents a precise type name, and they are where an organization states which Datasets are allowed.

## 2.2 Two kinds of link

- **Ownership:** One object is a permanent part of another. For example, a revision belongs to one Item, and a version belongs to one Dataset. The child holds a reference attribute that names its owner.
- **Relationship:** Two objects are connected by a typed Relationship object, which can carry its own attributes. For example, a BOM Line connects an assembly's BOM to a child Part.

# 3. Conceptual data model

These diagrams use crow's foot notation. Each one covers a single topic and shows only the main attributes. Section 4 has the complete list.

| Line ending | Meaning |
| --- | --- |
| Two bars | Exactly one |
| Circle and bar | Zero or one |
| Bar and crow's foot | One or more |
| Circle and crow's foot | Zero or more |

The Mermaid source for every diagram is in the appendix.

## 3.1 Items, revisions, and their content

An Item holds identity. Each Item Revision has one Metadata Set, any number of Datasets, and, for parts, at most one BOM.

![Items, revisions, and their content](images/items-and-revisions.png)

*Items, revisions, and their content*

## 3.2 Versions and files

Every save adds a version. A Dataset Reference records which file versions depend on other file versions, such as a drawing on its model.

![Versions and files](images/versions-and-files.png)

*Versions and files*

## 3.3 Assembly structure

A BOM Line points to the child Part, not to a revision of it. The same link read in reverse answers the question "where is this part used?"

![Assembly structure](images/assembly-structure.png)

*Assembly structure*

## 3.4 Documents that apply to parts

A Document has its own number and can describe any number of parts. A single part's own drawing is a Dataset instead, as shown in 3.1.

![Documents that apply to parts](images/documents.png)

*Documents that apply to parts*

## 3.5 Release and Baselines

A Release Record fixes the content of one revision. A Baseline records which revision was used at every position in an assembly. An entry for an unreleased revision also names exact versions, which the diagram leaves out for clarity.

![Release and Baselines](images/release-and-baselines.png)

*Release and Baselines*

## 3.6 People, agents, and audit history

Every action creates an Audit Event. An AI agent always has a responsible user.

![People, agents, and audit history](images/people-and-audit.png)

*People, agents, and audit history*

## 3.7 Definitions

Type Definitions describe the data, including which Dataset types a revision type allows.

![Definitions](images/definitions.png)

*Definitions*

# 4. Data dictionary

## 4.1 How to read this section

Each entry gives a type's description, attributes, rules, and an example. An attribute listed under a parent type also applies to every type that inherits from it, so it is not repeated.

"Conditional" means that the attribute is required only in the situation its description gives.

Most examples come from the worked example in section 7. To keep them short, they leave out four attributes that every exported object has: the type version, the creator, the creation time, and the core type.

| Data type | Meaning |
| --- | --- |
| string | A short piece of text on one line |
| text | Text of any length |
| integer | A whole number |
| decimal | A number that can have a fraction |
| boolean | True or false |
| date | A calendar date, such as 2026-10-05 |
| dateTime | A date and time with a time zone, such as 2026-10-05T14:30:00Z |
| reference | The ID of another object of the stated type |

The standard also uses "map of values", "dataset rule", and "any" in a few of its own types. Organizations do not use these for custom attributes.

## 4.2 Items and revisions

### Object

The root of every type. It gives each object its identity and records who created it and when.

**Name:** `Object`. **Inherits from:** nothing. **Abstract:** never created directly.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| id | string | Yes | One | Permanent identifier, assigned by the system. It carries no meaning. |
| type | string | Yes | One | Name of the object's type. It never changes after creation. |
| typeVersion | string | Yes | One | Version of the type definition that applied when the object was created. |
| createdBy | reference to Actor | Yes | One | The user or AI agent that created the object. |
| createdAt | dateTime | Yes | One | When the object was created, in RFC 3339 form with a time zone. |

**Rules**

- An ID is unique within the organization, across all object types. Sequential numbers are acceptable.
- An ID is never reused, even after its object is deleted.
- The first User in a new system is its own creator.

### Item

Something the organization manages and identifies by number, such as a part or a document. It holds what stays the same across all of its revisions.

**Name:** `Item`. **Inherits from:** Object. **Abstract:** never created directly.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| number | string | Yes | One | The human-readable part or document number, unique across all Items in the organization. |
| name | string | Yes | One | Short name that people use to recognize the Item. |

**Rules**

- Every Item has at least one Item Revision.
- The number and name can be corrected until the first revision is released. After that they are fixed.
- Custom attributes are never added to an Item. They go on its Metadata Set.

### Part

A physical or logical thing that a product is built from. An assembly is a Part whose revision has a BOM.

**Name:** `Part`. **Inherits from:** Item.

It adds no attributes to those it inherits.

**Rules**

- There is no separate Assembly type. Adding a BOM is what makes a Part Revision an assembly.

**Example**

```json
{
  "id": "1023",
  "type": "ex:MechanicalPart",
  "number": "100101",
  "name": "Hinge Leaf"
}
```

### Document

A managed document with its own number and revisions, such as a test procedure that applies to many parts.

**Name:** `Document`. **Inherits from:** Item.

It adds no attributes to those it inherits.

**Rules**

- The engineering drawing of a single part is not a Document. It is a Dataset on the Part Revision and shares the part's number.

**Example**

```json
{
  "id": "2001",
  "type": "Document",
  "number": "TP-0042",
  "name": "Hinge Cycle Test Procedure"
}
```

### Item Revision

One formal issue of an Item, such as revision A or B. It is what gets released.

**Name:** `ItemRevision`. **Inherits from:** Object. **Abstract:** never created directly.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| item | reference to Item | Yes | One | The Item this revision belongs to. |
| revisionLabel | string | Yes | One | The label people see. Each organization chooses its own scheme. |
| revisionSequence | integer | Yes | One | Position in the revision order: 1, 2, 3. Rules use this number and never the label. |
| lifecycleState | reference to Lifecycle State | Yes | One | The current state. It is the only attribute that can change after release. |
| releasedBy | reference to Actor | Conditional | At most one | Who released the revision. Required once it is released. |
| releasedAt | dateTime | Conditional | At most one | When the revision was released. Required once it is released. |
| createdFrom | reference to Item Revision | No | At most one | The revision whose content was copied to start this one, by a new revision or a save-as. Empty for new work. |

**Rules**

- The label and the sequence are each unique within the Item.
- An Item has at most one revision in a Working state at a time.
- A new revision matches the form, fit, and function of the previous one. Otherwise, a new Item is required.

### Part Revision

One formal issue of a Part.

**Name:** `PartRevision`. **Inherits from:** Item Revision.

It adds no attributes to those it inherits.

**Rules**

- It can have one BOM. Other revision types cannot.

**Example**

```json
{
  "id": "1091",
  "type": "ex:MechanicalPartRevision",
  "item": "1034",
  "revisionLabel": "B",
  "revisionSequence": 2,
  "lifecycleState": "1011",
  "createdFrom": "1035",
  "releasedBy": "1001",
  "releasedAt": "2026-11-04T09:00:00Z"
}
```

### Document Revision

One formal issue of a Document.

**Name:** `DocumentRevision`. **Inherits from:** Item Revision.

It adds no attributes to those it inherits.

**Example**

```json
{
  "id": "2002",
  "type": "DocumentRevision",
  "item": "2001",
  "revisionLabel": "A",
  "revisionSequence": 1,
  "lifecycleState": "1009"
}
```

## 4.3 Versioned content

### Versioned Object

Content that gains a new version each time it is saved. It is the lasting object, and its Versions hold the content.

**Name:** `VersionedObject`. **Inherits from:** Object. **Abstract:** never created directly.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| checkedOutBy | reference to Actor | No | At most one | Who has reserved the object for editing. Empty when it is checked in. |
| checkedOutAt | dateTime | No | At most one | When it was checked out. Empty when it is checked in. |
| copiedFromVersion | reference to Version | No | At most one | The exact version this object was copied from, when a new revision or a save-as created it. |

**Rules**

- It has at least one Version, and its versions are numbered in one straight sequence. There are no branches or merges.
- It belongs to exactly one Item Revision, unless a module defines it.
- Once that Item Revision is released, it accepts no check-out and no new version.

### Metadata Set

A versioned set of attribute values. It is where custom attributes live.

**Name:** `MetadataSet`. **Inherits from:** Versioned Object. **Abstract:** never created directly.

It adds no attributes to those it inherits.

**Rules**

- The attributes are declared on the Metadata Set type. The values are held by its Versions.
- It holds engineering data only. Data owned by another system, such as cost in ERP, does not belong here.

### Item Metadata Set

The primary Metadata Set of an Item Revision. Every Item type's Metadata Set inherits from it.

**Name:** `ItemMetadataSet`. **Inherits from:** Metadata Set. **Abstract:** never created directly.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| description | text | No | At most one | What the item is and what it is for, in plain language. Recommended for every item. |

**Rules**

- Every Item Revision has exactly one.

### Part Metadata Set

The primary Metadata Set of a Part Revision.

**Name:** `PartMetadataSet`. **Inherits from:** Item Metadata Set.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| defaultUnit | string | Yes | One | The unit in which the part is normally counted or measured. Applications offer it when a BOM line is added. |

**Rules**

- Changing the default unit has no effect on existing BOM lines, because each line states its own unit.

**Example**

```json
{
  "id": "1092",
  "type": "ex:MechanicalPartMetadataSet",
  "copiedFromVersion": "1077"
}
```

### Document Metadata Set

The primary Metadata Set of a Document Revision.

**Name:** `DocumentMetadataSet`. **Inherits from:** Item Metadata Set.

It adds no attributes to those it inherits.

**Example**

```json
{
  "id": "2003",
  "type": "DocumentMetadataSet"
}
```

### Dataset

A managed set of files, such as a CAD model or a drawing. Its files are versioned together as a unit.

**Name:** `Dataset`. **Inherits from:** Versioned Object.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| name | string | Yes | One | Short name that says what the files are. |
| datasetType | reference to Dataset Type | Yes | One | The kind of file, which also identifies the application that opens it. |
| role | string | Yes | One | Source files are edited directly. Derived files are generated from a source, such as a PDF made from a drawing. One of: source, derived. |

**Rules**

- Only source Datasets are copied to a new revision.
- A Dataset has no custom attributes. Descriptive data belongs on the Metadata Set.

**Example**

```json
{
  "id": "1040",
  "type": "Dataset",
  "name": "Hinge pin model",
  "datasetType": "1015",
  "role": "source"
}
```

### BOM

The list of components in an assembly.

**Name:** `BOM`. **Inherits from:** Versioned Object.

It adds no attributes to those it inherits.

**Rules**

- It exists only when the Part Revision has components.
- A Part Revision has at most one BOM.

**Example**

```json
{
  "id": "1070",
  "type": "BOM"
}
```

### Version

The content of a Versioned Object as it was at one save. It is never edited.

**Name:** `Version`. **Inherits from:** Object. **Abstract:** never created directly.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| versionedObject | reference to Versioned Object | Yes | One | The object this version belongs to. |
| versionNumber | integer | Yes | One | 1 for the first save, then one higher for each later save. |
| comment | text | No | At most one | Why the change was made. |

**Rules**

- Every save to the system creates a Version.
- A Version named in a Release Record or a Baseline Entry is never deleted.

### Metadata Set Version

The attribute values of a Metadata Set at one save.

**Name:** `MetadataSetVersion`. **Inherits from:** Version.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| valuesTypeVersion | string | Yes | One | Version of the Metadata Set's type definition that these values follow. |
| values | map of values | Yes | One | One value for each attribute that has one, using the attribute names from the Metadata Set type. |

**Rules**

- Each version holds the complete set of values, not only the ones that changed.
- A later change to the type definition never alters an existing version.

**Example**

```json
{
  "id": "1107",
  "type": "MetadataSetVersion",
  "versionedObject": "1092",
  "versionNumber": 2,
  "comment": "mass: 0.081 to 0.018 kg. Two digits were swapped.",
  "values": {
    "description": "Pin that joins the two hinge leaves.",
    "defaultUnit": "each",
    "material": "Stainless steel 304",
    "mass": 0.018
  },
  "valuesTypeVersion": "1.0"
}
```

### Dataset Version

The files of a Dataset at one save.

**Name:** `DatasetVersion`. **Inherits from:** Version.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| files | reference to File | Yes | One or more | The files in this version. There is at least one. |
| applicationVersion | string | No | At most one | The version of the application that saved the files. Recommended for CAD and code. |

**Rules**

- Files that did not change can be shared with the previous version.

**Example**

```json
{
  "id": "1043",
  "type": "DatasetVersion",
  "versionedObject": "1040",
  "versionNumber": 1,
  "files": [
    "1042"
  ],
  "applicationVersion": "ExampleCAD 2026"
}
```

### BOM Version

The BOM as it was at one save. Its content is the set of BOM Lines that start from it.

**Name:** `BOMVersion`. **Inherits from:** Version.

It adds no attributes to those it inherits.

**Rules**

- It has at least one BOM Line.

**Example**

```json
{
  "id": "1072",
  "type": "BOMVersion",
  "versionedObject": "1070",
  "versionNumber": 1
}
```

### File

One stored file. Its content never changes.

**Name:** `File`. **Inherits from:** Object.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| fileName | string | Yes | One | The file name with its extension. |
| sizeBytes | integer | Yes | One | Size of the file in bytes. |
| checksum | string | Yes | One | SHA-256 fingerprint of the content, in lowercase hexadecimal. It shows whether a file has been altered. |

**Rules**

- A changed file is a new File object.

**Example**

```json
{
  "id": "1031",
  "type": "File",
  "fileName": "100101.xprt",
  "sizeBytes": 52180,
  "checksum": "7db4668c281e…"
}
```

## 4.4 Relationships

### Relationship

A typed link from one object, the source, to another, the target.

**Name:** `Relationship`. **Inherits from:** Object. **Abstract:** never created directly.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| source | reference to Object | Yes | One | The object the link starts from. The link belongs to this object. |
| target | reference to Object | Yes | One | The object the link points to. |
| values | map of values | No | At most one | Values of any attributes that a derived relationship type adds. |

**Rules**

- When the source is locked by a release, its outgoing links are locked too. Incoming links are still allowed.
- Organizations can derive relationship types and give them attributes.

### Has Metadata Set

Connects an Item Revision to its primary Metadata Set.

**Name:** `HasMetadataSet`. **Inherits from:** Relationship.

**Links:** Item Revision (source) to Item Metadata Set (target). Each Item Revision has exactly one Item Metadata Set through it, and each Item Metadata Set is linked from exactly one Item Revision.

It adds no attributes to those it inherits.

**Example**

```json
{
  "id": "1026",
  "type": "HasMetadataSet",
  "source": "1024",
  "target": "1025"
}
```

### Has Dataset

Connects an Item Revision to a Dataset that belongs to it.

**Name:** `HasDataset`. **Inherits from:** Relationship.

**Links:** Item Revision (source) to Dataset (target). Each Item Revision has any number of Datasets through it, and each Dataset is linked from exactly one Item Revision.

It adds no attributes to those it inherits.

**Rules**

- An organization can derive more specific types from it, such as Has Drawing.

**Example**

```json
{
  "id": "1030",
  "type": "HasDataset",
  "source": "1024",
  "target": "1029"
}
```

### Has BOM

Connects a Part Revision to its BOM.

**Name:** `HasBOM`. **Inherits from:** Relationship.

**Links:** Part Revision (source) to BOM (target). Each Part Revision has at most one BOM through it, and each BOM is linked from exactly one Part Revision.

It adds no attributes to those it inherits.

**Example**

```json
{
  "id": "1071",
  "type": "HasBOM",
  "source": "1058",
  "target": "1070"
}
```

### BOM Line

States that an assembly uses a quantity of a child Part.

**Name:** `BOMLine`. **Inherits from:** Relationship.

**Links:** BOM Version (source) to Part (target). Each BOM Version has one or more Parts through it, and each Part is linked from any number of BOM Versions.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| lineKey | string | Yes | One | Identifies the same line across BOM versions and revisions, so that two BOMs can be compared. |
| findNumber | string | Yes | One | The item number shown on the drawing and in the parts list. |
| quantity | decimal | Yes | One | How many or how much of the child is used. Greater than zero. |
| unit | string | Yes | One | The unit of the quantity. |

**Rules**

- It points to the child Part and never to a specific revision of it.
- The lineKey and the findNumber are each unique within a BOM Version.
- A Part never contains itself, at any level.

**Example**

```json
{
  "id": "1074",
  "type": "BOMLine",
  "source": "1072",
  "target": "1034",
  "lineKey": "L2",
  "findNumber": "20",
  "quantity": 1,
  "unit": "each"
}
```

### Describes

States that a Document applies to a Part.

**Name:** `Describes`. **Inherits from:** Relationship.

**Links:** Document Revision (source) to Part (target). Each Document Revision has any number of Parts through it, and each Part is linked from any number of Document Revisions.

It adds no attributes to those it inherits.

**Rules**

- It points to the Part and not to one revision, so either side can be revised without breaking the link.

**Example**

```json
{
  "id": "2010",
  "type": "Describes",
  "source": "2002",
  "target": "1057"
}
```

### Dataset Reference

States that the files in one Dataset Version depend on the files in another.

**Name:** `DatasetReference`. **Inherits from:** Relationship.

**Links:** Dataset Version (source) to Dataset Version (target). Each Dataset Version has any number of Dataset Versions through it, and each Dataset Version is linked from any number of Dataset Versions.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| purpose | string | Yes | One | Why the link exists. An assembly model uses a part model, a drawing documents a model, and a PDF is generated from a drawing. One of: uses, documents, generatedFrom. |

**Rules**

- It records the exact version in use when the source version was saved.
- A derived Dataset Version has at least one reference with the purpose generatedFrom.

**Example**

```json
{
  "id": "1049",
  "type": "DatasetReference",
  "source": "1048",
  "target": "1043",
  "purpose": "documents"
}
```

## 4.5 Release and baselines

### Release Record

The exact content that was released for one Item Revision.

**Name:** `ReleaseRecord`. **Inherits from:** Object.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| itemRevision | reference to Item Revision | Yes | One | The revision that was released. |
| metadataSetVersion | reference to Metadata Set Version | Yes | One | The released version of the Metadata Set. |
| datasetVersions | reference to Dataset Version | No | Any number | The released version of each Dataset. |
| bomVersion | reference to BOM Version | Conditional | At most one | The released version of the BOM. Required when the revision has a BOM. |

**Rules**

- Each released Item Revision has exactly one.
- It names the latest version of each object at the moment of release, and it is never edited.
- An assembly cannot be released until every child Part in its BOM has a released revision.

**Example**

```json
{
  "id": "1084",
  "type": "ReleaseRecord",
  "itemRevision": "1058",
  "metadataSetVersion": "1061",
  "datasetVersions": [
    "1066"
  ],
  "bomVersion": "1072"
}
```

### Baseline

A permanent record of an assembly at a point in time.

**Name:** `Baseline`. **Inherits from:** Object.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| name | string | Yes | One | Name that says what the Baseline is for. |
| description | text | No | At most one | Why the Baseline was made. |
| itemRevision | reference to Item Revision | Yes | One | The top-level revision the Baseline describes. |
| selectionRule | string | Yes | One | The rule that selected each child revision. One of: latestReleased, latest. |

**Rules**

- It is never edited after it is created.
- It cannot be created while any BOM line has no matching child revision.
- An Item Revision can have any number of Baselines. They are not copied to a new revision.

**Example**

```json
{
  "id": "1086",
  "type": "Baseline",
  "name": "Hinge first production",
  "description": "Configuration sent to manufacturing.",
  "itemRevision": "1058",
  "selectionRule": "latestReleased"
}
```

### Baseline Entry

One position in the structure that a Baseline records.

**Name:** `BaselineEntry`. **Inherits from:** Object.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| baseline | reference to Baseline | Yes | One | The Baseline this entry belongs to. |
| parentEntry | reference to Baseline Entry | No | At most one | The entry one level up. Empty only for the top-level entry. |
| bomLine | reference to BOM Line | No | At most one | The BOM line this entry records. Empty only for the top-level entry. |
| itemRevision | reference to Item Revision | Yes | One | The exact revision used at this position. |
| metadataSetVersion | reference to Metadata Set Version | Conditional | At most one | Exact Metadata Set version. Required when the revision was not released. |
| datasetVersions | reference to Dataset Version | Conditional | Any number | Exact Dataset versions. Required when the revision was not released and has Datasets. |
| bomVersion | reference to BOM Version | Conditional | At most one | Exact BOM version. Required when the revision was not released and has a BOM. |

**Rules**

- There is one entry for the top-level revision and one for every BOM line at every level.
- A released revision needs no version details here, because its content can no longer change. Its Release Record identifies that content.

**Example**

```json
{
  "id": "1089",
  "type": "BaselineEntry",
  "baseline": "1086",
  "parentEntry": "1087",
  "bomLine": "1074",
  "itemRevision": "1035"
}
```

The entry above is for a released revision. An entry for an unreleased revision also names exact versions:

```json
{
  "id": "2020",
  "type": "BaselineEntry",
  "baseline": "2019",
  "parentEntry": "2021",
  "bomLine": "2022",
  "itemRevision": "2023",
  "metadataSetVersion": "2024",
  "datasetVersions": [
    "2025",
    "2026"
  ]
}
```

## 4.6 People and history

### Actor

Whoever performs an action: a person or an AI agent.

**Name:** `Actor`. **Inherits from:** Object. **Abstract:** never created directly.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| name | string | Yes | One | Display name. |
| active | boolean | Yes | One | Whether the actor can still perform actions. Actors are deactivated and never deleted, so that history stays readable. |

### User

A person who uses the system.

**Name:** `User`. **Inherits from:** Actor.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| loginName | string | Yes | One | The name the person signs in with, unique within the organization. |

**Example**

```json
{
  "id": "1001",
  "type": "User",
  "name": "Maria Ortiz",
  "active": true,
  "loginName": "mortiz"
}
```

### AI Agent

A software agent that acts in the system.

**Name:** `AIAgent`. **Inherits from:** Actor.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| responsibleUser | reference to User | Yes | One | The person accountable for what the agent does. |
| softwareVersion | string | Yes | One | The agent software or model and its version, as known to the organization. |

**Rules**

- When its software version changes, the change is recorded in the audit history.

**Example**

```json
{
  "id": "1005",
  "type": "AIAgent",
  "name": "Metadata assistant",
  "active": true,
  "responsibleUser": "1001",
  "softwareVersion": "metadata-assistant 1.4"
}
```

### Group

A named set of users, such as a department or a project team.

**Name:** `Group`. **Inherits from:** Object.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| name | string | Yes | One | Name of the group, unique within the organization. |
| description | text | Yes | One | What the group is for. |
| members | reference to User | No | Any number | The users in the group. |

**Rules**

- The base records who is in a group. What a group is permitted to do belongs to the access control module.

**Example**

```json
{
  "id": "1007",
  "type": "Group",
  "name": "Mechanical Engineering",
  "description": "Designs and releases mechanical parts.",
  "members": [
    "1001",
    "1003"
  ]
}
```

### Audit Event

A permanent record of one action. The inherited createdBy and createdAt say who performed it and when.

**Name:** `AuditEvent`. **Inherits from:** Object.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| action | string | Yes | One | What was done. One of: create, change, checkOut, save, checkIn, revise, saveAs, stateChange, release, baseline, link, unlink, delete. |
| subject | string | Yes | One | ID of the object that was acted on. The object may since have been deleted. |
| responsibleUser | reference to User | Conditional | At most one | The person accountable for the action. Required when an AI agent performed it. |
| details | text | No | At most one | What changed, including old and new values where that applies. |

**Rules**

- It is never edited or deleted.

**Example**

```json
{
  "id": "1078",
  "type": "AuditEvent",
  "action": "save",
  "subject": "1036",
  "responsibleUser": "1001",
  "details": "Version 2 saved. material: Steel to Stainless steel 304."
}
```

## 4.7 Definitions

### Definition

A rule that describes the data itself. It is what lets people and AI agents interpret everything else.

**Name:** `Definition`. **Inherits from:** Object. **Abstract:** never created directly.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| name | string | Yes | One | Unique machine-readable name. Names from outside the standard start with a prefix. |
| label | string | Yes | One | The name shown to people. |
| description | text | Yes | One | Plain-language meaning. It cannot be empty. |
| definitionVersion | string | Yes | One | Version of this definition. It goes up with every change. |

### Type Definition

Describes one object or relationship type.

**Name:** `TypeDefinition`. **Inherits from:** Definition.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| inheritsFrom | string | No | At most one | Name of the parent type. Empty only for Object. |
| abstract | boolean | Yes | One | Whether the type exists only for others to inherit from. |
| attributes | reference to Attribute Definition | No | Any number | The attributes this type adds to those it inherits. |
| allowedDatasets | dataset rule | No | Any number | For a revision type: which Dataset types it accepts, through which relationship, and how many. Without it, any Dataset is accepted. |
| sourceType | string | No | At most one | For a relationship type: the type it starts from. |
| targetType | string | No | At most one | For a relationship type: the type it points to. |
| targetsPerSource | string | No | At most one | For a relationship type: how many targets one source can have. |
| sourcesPerTarget | string | No | At most one | For a relationship type: how many sources one target can have. |

**Rules**

- A type has exactly one parent.
- A derived type cannot remove or redefine anything it inherits.

**Example:** see section 8.1.

### Attribute Definition

Describes one attribute of a type. In JSON, it is written inside its Type Definition.

**Name:** `AttributeDefinition`. **Inherits from:** Definition.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| dataType | string | Yes | One | The kind of value. Section 4.1 lists the choices. |
| required | boolean | Yes | One | Whether a value must be present. |
| multiple | boolean | Yes | One | Whether the attribute holds a list of values. |
| unit | string | Conditional | At most one | Unit of a numeric value. Required when the number has a unit. |
| allowedValues | string | No | Any number | The permitted values, when they are limited. |
| example | any | No | At most one | A realistic sample value. Recommended. |

**Rules**

- The label is optional when an attribute is written inside a Type Definition. Its version is that of the Type Definition.

**Example:** see section 8.1.

### Dataset Type

Describes one kind of Dataset, such as a CAD part model or a PDF.

**Name:** `DatasetType`. **Inherits from:** Definition.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| application | string | Yes | One | The application that opens these files. The organization chooses it. |
| fileExtensions | string | Yes | One or more | The file extensions this type accepts. |
| defaultRole | string | Yes | One | The role a new Dataset of this type receives unless the user chooses otherwise. One of: source, derived. |

**Example**

```json
{
  "id": "1015",
  "type": "DatasetType",
  "name": "ex:CADPartModel",
  "label": "CAD part model",
  "description": "A 3D model of one part.",
  "definitionVersion": "1.0",
  "application": "ExampleCAD",
  "fileExtensions": [
    ".xprt"
  ],
  "defaultRole": "source"
}
```

### Lifecycle State

A state an Item Revision can be in. The organization names it, and its category gives it a standard meaning.

**Name:** `LifecycleState`. **Inherits from:** Definition.

| Attribute | Data type | Required | How many | Description |
| --- | --- | --- | --- | --- |
| category | string | Yes | One | The standard meaning of the state. One of: Working, Released, Obsolete. |

**Rules**

- Each organization defines at least one state for each category.

**Example**

```json
{
  "id": "1009",
  "type": "LifecycleState",
  "name": "ex:InWork",
  "label": "In work",
  "description": "The revision is being designed and can change.",
  "definitionVersion": "1.0",
  "category": "Working"
}
```

# 5. Revision, version, release, Baseline, and lifecycle rules

This section explains how the model behaves. Section 10 is the binding list of requirements.

## 5.1 Revisions and versions

|  | Revision | Version |
| --- | --- | --- |
| Applies to | Items | Metadata Sets, Datasets, and BOMs |
| Marks | A formal issue, for use outside the design team | One save during the work |
| Shown as | A, B, C, or the organization's own scheme | 1, 2, 3 |
| Created by | A deliberate decision | Every save to the system |
| After release | Never changes | No new versions are possible |

## 5.2 Check-out, save, and check-in

1. **Check out:** A user or agent reserves a Metadata Set, Dataset, or BOM. Nobody else can change it while it is reserved.
2. **Save:** Each save to the system creates a new version. Files saved only on a user's own computer do not count until they are saved to the system.
3. **Check in:** The reservation ends. Checking in does not create a version, because every save already did.

Versions form one straight sequence. To return to earlier content, save it again as a new version. There are no branches or merges.

## 5.3 Lifecycle states

Each organization names its own states and assigns each one to a standard category. For example, "In work" and "In review" could both be Working.

| Category | Meaning | Can move to |
| --- | --- | --- |
| Working | The revision is being prepared and can change | Working, Released, Obsolete |
| Released | The revision is approved and locked | Released, Obsolete |
| Obsolete | The revision must not be used in new work | Obsolete |

A move between two states in the same category is allowed, such as from "In work" to "In review". A Released revision never returns to Working.

## 5.4 Release

When an Item Revision is released, all of the following happen as one step:

1. The system confirms that none of the revision's content is checked out. For an assembly, it also confirms that every child Part in the BOM has a released revision. If either check fails, the release stops.
2. It creates a Release Record that names the latest version of the Metadata Set, each Dataset, and the BOM.
3. It moves the revision to a Released state and records who released it and when.
4. It locks the revision. Its content accepts no check-out and no new version, and links going out from it cannot be added or removed.

Only the lifecycle state can change after that. Any other change, even a typo fix, needs a new revision. To make something different, use a save-as.

The Item's number and name become fixed when its first revision is released, because they appear on every revision. Spelling mistakes must be caught before then.

## 5.5 Creating a new revision

A new revision starts from the latest released revision. It must match the previous revision's form, fit, and function. If it does not, create a new Item with its own number.

| Content of the previous revision | What the new revision gets |
| --- | --- |
| Metadata Set | Its own copy, starting at version 1 |
| Source Datasets, such as .sldprt and .slddrw files | Their own copies, including the files, starting at version 1 |
| Derived Datasets, such as STEP and PDF files | Nothing. They are generated again from the new source files |
| BOM | Its own copy, starting at version 1, with the same line keys |
| Baselines | Nothing. They stay with the previous revision |

Each copy records the exact version it came from. When a drawing and its model are both copied, the new drawing refers to the new model. References to files outside the revision stay as they were.

An organization can store identical files once, as long as each revision behaves as if it had its own copy.

## 5.6 Save-as

A save-as starts a different Item from an existing revision. It creates a new Item with its own number and a first revision, and copies content by the same rules as section 5.5. The new revision records which revision it came from.

## 5.7 Viewing a structure

A BOM Line names a child Part. A selection rule then picks the revision to show.

| Rule | What it selects |
| --- | --- |
| Latest released (default) | The revision with the highest sequence number whose state is Released |
| Latest | The revision with the highest sequence number whose state is not Obsolete |

If no revision matches, the view reports the gap. It never substitutes another revision.

This means that a released assembly can show a newer child revision without any change to the assembly itself. The form, fit, and function rule is what makes this safe.

## 5.8 Where-used

For any Part, an implementation can list the assembly revisions whose BOM includes it, at one level or at all levels up. A future change management module needs this to find what a change affects.

## 5.9 Baselines

A Baseline answers the question "exactly what was in this assembly at that time?"

1. The user chooses a top-level Item Revision and a selection rule.
2. The system walks the structure and creates one entry for each BOM Line at every level. Each entry names the exact Item Revision used.
3. For a revision that was already released, the revision alone is enough, because its content cannot change.
4. For a revision that was not released, the entry also names the exact versions of its Metadata Set, Datasets, and BOM.

A Baseline is never edited. If any BOM Line has no matching revision, the Baseline cannot be created. Each organization decides when to create one.

A Baseline is not the same as effectivity. Effectivity is a planning rule that says when a revision applies, such as “use pin revision B from serial number 501”. A Baseline is a record of the result, such as “the first production run used pin revision A”. Effectivity is left to a future module.

## 5.10 Deletion

An object can be deleted only when nothing else depends on it. Released revisions, Release Records, Baselines, Audit Events, and any version they name are never deleted. Older working versions that nothing names may be removed.

# 6. Extension and module rules

## 6.1 Deriving a type

1. A type has exactly one parent.
2. A derived type keeps everything it inherits. It can add attributes, but it cannot remove or redefine inherited ones.
3. Its name starts with a prefix chosen by the organization or module, such as `ex:MechanicalPart`. Names without a prefix belong to the standard.
4. It has a description, and so does each attribute it adds.
5. Each change to a definition raises its version number.

Organizations can derive Item families and relationship types. A new family can come from Item, Part, Document, or another derived type. Datasets, BOMs, and Versions are not derived. A new kind of file is a new Dataset Type entry.

## 6.2 Worked example: the Mechanical Part family

An organization wants to record material and mass for its mechanical parts. It derives Mechanical Part from Part, and the matching Revision and Metadata Set types are created with it.

| New type | Inherits from | What it adds |
| --- | --- | --- |
| Mechanical Part | Part | Nothing. Custom attributes do not go on Items |
| Mechanical Part Revision | Part Revision | The Dataset types it allows |
| Mechanical Part Metadata Set | Part Metadata Set | Material and mass |

The Mechanical Part Metadata Set then has four attributes:

| Attribute | Data type | Required | Comes from |
| --- | --- | --- | --- |
| description | text | No | Item Metadata Set |
| defaultUnit | string | Yes | Part Metadata Set |
| material | string | No | Mechanical Part Metadata Set |
| mass | decimal, in kg | No | Mechanical Part Metadata Set |

The organization also states which Datasets a Mechanical Part Revision accepts, and through which relationship:

| Dataset type | Relationship | How many |
| --- | --- | --- |
| CAD part model | Has Dataset | 0 or 1 |
| CAD assembly model | Has Dataset | 0 or 1 |
| CAD drawing | Has Drawing, derived from Has Dataset | Any number |
| PDF | Has Dataset | Any number |

When a user creates a Mechanical Part, the system creates the Item, its first Revision, and that Revision's Metadata Set together.

## 6.3 A second example: Material Specification

Some needs that look like new features are only a new Item family. An organization that manages material specifications could derive Material Specification from Part, then define:

- **Attributes** on its Metadata Set, such as material grade and minimum yield strength.
- **Allowed Datasets**, such as one source document and its PDF.
- **A relationship**, such as Made From, that links a Mechanical Part Revision to the Material Specification.

The choice of parent matters. A type derived from Part can appear on a BOM and has a default unit, which suits raw material that is stocked and consumed. If the specification will never be a BOM component, deriving it from Document is a closer fit. The standard allows both.

## 6.4 Changing a type definition

New attributes apply from that point forward. Existing versions are never altered, and released revisions stay as they were. The next save of a Metadata Set in a Working revision uses the current definition, including any new required attributes.

## 6.5 How modules attach

A module adds a function that is out of scope for the base, such as change management. It follows these rules:

1. It defines its own types, with its own prefix, derived from Object, Versioned Object, Version, Metadata Set, or Relationship.
2. Its links start at the module's object and point to the base object. This lets it refer to a released revision without changing it.
3. It never adds, removes, or redefines anything on the base types, including the primary Metadata Set.
4. It can add its own Metadata Sets, linked by its own relationship type.
5. For each of its types, it states what happens when a base revision is released, and when a new revision is created.
6. The base data stays complete and valid if the module is removed.

# 7. Worked example: a hinge

This example follows a small assembly from first save to a change after release. The organization, people, application, and numbers are invented. Every ID matches the sample export described in section 9.

## 7.1 The parts

| Number | Name | Content |
| --- | --- | --- |
| 100100 | Hinge Assembly | CAD assembly model, and a BOM with two lines |
| 100101 | Hinge Leaf | CAD part model |
| 100102 | Hinge Pin | CAD part model, drawing, and a PDF of the drawing |

All three are Mechanical Parts, from the family in section 6.2. The pin's model, drawing, and PDF all sit under the same Part Revision and share the number 100102.

| BOM line of 100100 | Find number | Child Part | Quantity |
| --- | --- | --- | --- |
| L1 | 10 | 100101 Hinge Leaf | 2 each |
| L2 | 20 | 100102 Hinge Pin | 1 each |

## 7.2 What happens

| Step | Date (2026) | Event | Result |
| --- | --- | --- | --- |
| 1 | Oct 5 and 6 | Sam creates the three parts, with their files and the BOM | Each part has a revision A in the In work state. All content is at version 1 |
| 2 | Oct 7 | An AI agent changes the pin's material from Steel to Stainless steel 304 | The pin's Metadata Set gets version 2. Its files stay at version 1, and the revision is still A |
| 3 | Oct 12 | Maria releases the leaf, the pin, and the assembly | Three Release Records are created. The pin's record names version 2 of the Metadata Set |
| 4 | Oct 13 | Maria creates the Baseline "Hinge first production" | It has three entries, one each for assembly A, leaf A, and pin A |
| 5 | Nov 2 | Sam finds that the pin's mass is wrong: 0.081 kg instead of 0.018 kg. Revision A is locked, so Sam creates revision B | Revision B gets copies of the Metadata Set, model, and drawing, but not the PDF |
| 6 | Nov 2 | Sam corrects the mass and the drawing, and generates a new PDF | The Metadata Set and drawing in revision B are at version 2, and the new PDF is at version 1 |
| 7 | Nov 4 | Maria releases pin revision B | The latest released pin is now B |

In step 2, the audit history names the AI agent as the actor and Maria as the responsible user.

The change in step 5 is allowed as a new revision, because the pin's form, fit, and function are the same. If the pin's diameter had changed, it would have needed a new part number.

## 7.3 How the live BOM and the Baseline differ

| Position | Live structure, before Nov 4 | Live structure, after Nov 4 | Baseline |
| --- | --- | --- | --- |
| 100100 Hinge Assembly | A | A | A |
| 100101 Hinge Leaf | A | A | A |
| 100102 Hinge Pin | A | **B** | **A** |

- **The live structure moved to pin B.** The BOM line points to the Part, and the latest released rule now selects B. The assembly is still at revision A, and nobody edited its BOM.
- **The Baseline still says pin A.** It recorded that exact revision on October 13, and it can never change.

Both answers are correct. The live structure shows what to build now, and the Baseline shows what the first production run was built from.

## 7.4 What each pin revision contains

| Content | Revision A, released | Revision B, released |
| --- | --- | --- |
| Metadata Set | Version 2: mass 0.081 kg | Version 2: mass 0.018 kg |
| Model | Version 1 | Version 1, the same file as in A |
| Drawing | Version 1 | Version 2, corrected |
| PDF | Version 1 | Version 1, generated from the corrected drawing |

Version numbers start again at 1 in each revision, because each revision has its own copies. Each copy records the version it came from.

# 8. AI context

An AI agent often fails on engineering data because field names alone do not say what a value means. The standard gives an agent three things: definitions it can read, one combined view of each revision, and a clear record of what it did.

## 8.1 Sample type definition

This is the machine-readable definition of the Mechanical Part Metadata Set from section 6.2.

```json
{
  "name": "ex:MechanicalPartMetadataSet",
  "label": "Mechanical Part Metadata Set",
  "inheritsFrom": "PartMetadataSet",
  "abstract": false,
  "definitionVersion": "1.0",
  "description": "The engineering attributes of a Mechanical Part Revision.",
  "attributes": [
    {
      "name": "material",
      "dataType": "string",
      "required": false,
      "multiple": false,
      "description": "The material the part is made from, as stated on the drawing. Leave it empty for an assembly, because each component has its own material.",
      "example": "Stainless steel 304"
    },
    {
      "name": "mass",
      "dataType": "decimal",
      "required": false,
      "multiple": false,
      "description": "Mass of one finished part, or of the complete assembly, calculated from the CAD model.",
      "example": 0.018,
      "unit": "kg"
    }
  ]
}
```

Each definition has a version number, so an agent can tell which meaning applied when a value was saved. The two inherited attributes, `description` and `defaultUnit`, are defined on the parent types.

## 8.2 The resolved view

The resolved view presents an Item Revision and its data as one record. A reader does not need to follow relationships or look up definitions separately. This is the view of pin revision B.

```json
{
  "view": "resolved",
  "selectionRule": "latestReleased",
  "item": {
    "id": "1034",
    "type": "ex:MechanicalPart",
    "number": "100102",
    "name": "Hinge Pin"
  },
  "revision": {
    "id": "1091",
    "label": "B",
    "sequence": 2,
    "state": "Released",
    "stateCategory": "Released",
    "releasedBy": "Maria Ortiz",
    "releasedAt": "2026-11-04T09:00:00Z"
  },
  "metadataVersion": 2,
  "metadata": [
    {
      "name": "description",
      "value": "Pin that joins the two hinge leaves.",
      "definedBy": "ItemMetadataSet",
      "description": "What the item is and what it is for, in plain language. Recommended for every item."
    },
    {
      "name": "defaultUnit",
      "value": "each",
      "definedBy": "PartMetadataSet",
      "description": "The unit in which the part is normally counted or measured. Applications offer it when a BOM line is added."
    },
    {
      "name": "material",
      "value": "Stainless steel 304",
      "definedBy": "ex:MechanicalPartMetadataSet",
      "description": "The material the part is made from, as stated on the drawing. Leave it empty for an assembly, because each component has its own material."
    },
    {
      "name": "mass",
      "value": 0.018,
      "unit": "kg",
      "definedBy": "ex:MechanicalPartMetadataSet",
      "description": "Mass of one finished part, or of the complete assembly, calculated from the CAD model."
    }
  ],
  "datasets": [
    {
      "name": "Hinge pin model",
      "kind": "CAD part model",
      "role": "source",
      "version": 1,
      "files": [
        "100102.xprt"
      ]
    },
    {
      "name": "Hinge pin drawing",
      "kind": "CAD drawing",
      "role": "source",
      "version": 2,
      "files": [
        "100102.xdrw"
      ]
    },
    {
      "name": "Hinge pin drawing PDF",
      "kind": "PDF",
      "role": "derived",
      "version": 1,
      "files": [
        "100102.pdf"
      ]
    }
  ],
  "bom": null,
  "usedIn": [
    {
      "number": "100100",
      "revision": "A",
      "quantity": 1,
      "unit": "each"
    }
  ]
}
```

The view is calculated when it is requested and is never stored as separate data. For an assembly, `bom` lists each line with the child revision that the selection rule picked.

## 8.3 How an agent uses them

Suppose a user asks: "What does the pin in the hinge weigh, and is that number reliable?"

1. The agent opens the structure of 100100 and follows line L2 to part 100102.
2. It requests the resolved view. The latest released rule selects revision B.
3. It finds `mass` with the value 0.018 and the unit kg. The description says that this is the mass of one finished part, calculated from the CAD model.
4. It checks the audit history and finds that Sam Lee corrected the value from 0.081 on November 2.
5. It answers: "The pin weighs 0.018 kg. That is the released value in revision B. Revision A lists 0.081 kg, which was a typing error."

Without the definition, the agent would have to guess the unit, and whether the value covers one pin or all the pins in the assembly.

If the agent edits data, it works under its own AI Agent record. Its changes follow the same rules as anyone else's, and the audit history names both the agent and its responsible user. Whether it is permitted to make a change is a question for the access control module.

# 9. Common export format

## 9.1 Format choice

JSON is the required format. XML is an optional second format, and it carries the same information.

| Point of comparison | JSON | XML |
| --- | --- | --- |
| Fit with web APIs and AI tools | Used directly by most of them | Usually needs conversion |
| Match with program data structures | Direct | Needs mapping rules, such as attribute or element |
| Structure checks | JSON Schema | XML Schema |
| Checking that references point to real objects | [Not covered by its validation](https://groups.google.com/g/json-schema/c/4jRkjP_EY9k), so section 9.3 defines the checks | [Built in](https://www.oreilly.com/library/view/xml-schema-complete/0672323745/0672323745_ch13lev1sec5.html) |
| Size and readability | Shorter | Longer, because of closing tags |
| Status of the schema language | [Version 2020-12](https://json-schema.org/specification) is current | Long established |

The deciding factor is the audience. Developers and AI agents already work in JSON, and the one real gap can be closed with written checks.

## 9.2 Layout of an export

An export is one JSON file, with the managed files beside it in a folder named `files`. Each managed file is named by its checksum, so identical files are included only once.

| Field | Meaning |
| --- | --- |
| format, formatVersion | Identify the export format and its version |
| organization | The organization that the IDs and numbers belong to |
| exportedAt, exportedBy | When the export was made, and by whom |
| scope | Plain-language statement of what is and is not included |
| typeDefinitions | Every derived type that the data uses |
| objects | All objects in one list, in any order |

Three conventions apply to the objects:

- **`type` and `coreType`:** `type` is the exact type, such as `ex:MechanicalPart`. `coreType` is the nearest type in the standard, such as `Part`. A reader that has never seen the derived type can still treat the object as a Part.
- **`values`:** Every custom attribute sits inside `values`, never beside the standard attributes.
- **Empty attributes** are left out.

IDs are unique only within an organization. A system that imports data from another organization uses the organization name together with the ID, or assigns new IDs.

## 9.3 Checks beyond the schema

A valid export also passes these checks:

1. Every ID appears once, and every reference points to an object of the right type in the export.
2. Every `coreType` is the nearest standard parent of its `type`.
3. Every value in a Metadata Set Version matches an attribute definition, and every required value is present.
4. The number of links matches the limits in each relationship's definition.
5. Every released revision has a Release Record, and its content has no later versions.
6. Every Baseline has one entry for each BOM Line at every level.

## 9.4 Sample export

The full export of the worked example has 123 objects. These excerpts show the BOM line for the pin, the pin's entry in the Baseline, and pin revision B.

```json
[
  {
    "id": "1074",
    "type": "BOMLine",
    "coreType": "BOMLine",
    "typeVersion": "0.1",
    "createdBy": "1003",
    "createdAt": "2026-10-06T09:00:00Z",
    "source": "1072",
    "target": "1034",
    "lineKey": "L2",
    "findNumber": "20",
    "quantity": 1,
    "unit": "each"
  },
  {
    "id": "1089",
    "type": "BaselineEntry",
    "coreType": "BaselineEntry",
    "typeVersion": "0.1",
    "createdBy": "1001",
    "createdAt": "2026-10-13T09:00:00Z",
    "baseline": "1086",
    "parentEntry": "1087",
    "bomLine": "1074",
    "itemRevision": "1035"
  },
  {
    "id": "1091",
    "type": "ex:MechanicalPartRevision",
    "coreType": "PartRevision",
    "typeVersion": "1.0",
    "createdBy": "1003",
    "createdAt": "2026-11-02T13:00:00Z",
    "item": "1034",
    "revisionLabel": "B",
    "revisionSequence": 2,
    "lifecycleState": "1011",
    "createdFrom": "1035",
    "releasedBy": "1001",
    "releasedAt": "2026-11-04T09:00:00Z"
  }
]
```

The BOM line points to the Part, ID 1034. The Baseline entry points to revision A, ID 1035. That difference is the whole point of section 7.3.

The standard comes with three files: `sample-export.json`, `export.schema.json`, and `core-types.json`, which holds the definitions of the standard's own types. The sample passes the schema and the checks in section 9.3. Its CAD and PDF files are invented, so their checksums do not match real files.

# 10. Compliance requirements

The key words MUST, MUST NOT, SHOULD, and MAY are to be read as described in [RFC 2119](https://www.rfc-editor.org/info/rfc2119) and [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174.html) when they appear in capitals. If another section seems to disagree with this one, this section applies.

An implementation is compliant when it meets every MUST and MUST NOT below. The standard does not dictate how data is stored internally.

## 10.1 Objects and identity

| ID | Requirement |
| --- | --- |
| O-1 | An implementation MUST support every type and attribute in section 4. |
| O-2 | Every object MUST have a system-generated ID that is unique within the organization, never changes, and is never reused. |
| O-3 | An object's type MUST NOT change after creation. |
| O-4 | Every Item MUST have a number that is unique across all Items in the organization, and a name. |
| O-5 | The number and name MUST NOT change after the Item's first revision is released. |
| O-6 | Custom attributes MUST NOT be added to Items, Item Revisions, or Datasets. |
| O-7 | Creating an Item MUST also create its first Item Revision and that revision's Metadata Set. |
| O-8 | Metadata Sets SHOULD NOT hold data that another system owns. |
| O-9 | Every Item SHOULD have a description in its Metadata Set. |

## 10.2 Revisions, versions, and release

| ID | Requirement |
| --- | --- |
| R-1 | Every save of a Metadata Set, Dataset, or BOM to the system MUST create a new Version. |
| R-2 | A Version MUST NOT be edited after it is created. |
| R-3 | Versions MUST form a single sequence, without branches or merges. |
| R-4 | An implementation MUST accept a new version only from the user or agent that has the object checked out. |
| R-5 | An Item MUST NOT have more than one revision in a Working state. |
| R-6 | A release MUST create a Release Record that names the latest version of all the revision's content. |
| R-7 | A revision MUST NOT be released while any of its content is checked out. |
| R-8 | After release, a revision and its content MUST NOT change, except for the lifecycle state. |
| R-9 | A Released revision MUST NOT return to a Working state. |
| R-10 | A new revision MUST match the form, fit, and function of the previous one. Otherwise, a new Item MUST be created. The organization is responsible for this judgment. |
| R-11 | A new revision MUST receive its own copies of the Metadata Set, source Datasets, and BOM from the latest released revision. |
| R-12 | Derived Datasets and Baselines MUST NOT be copied to a new revision. |
| R-13 | Every copied object MUST record the version it came from. |
| R-14 | Each organization MUST map every lifecycle state to Working, Released, or Obsolete. |
| R-15 | A version named in a Release Record or a Baseline MUST NOT be deleted. |

## 10.3 Datasets and files

| ID | Requirement |
| --- | --- |
| D-1 | Every Dataset MUST have a Dataset Type, and every Dataset Type MUST name an application. |
| D-2 | Every Dataset MUST be marked as source or derived. |
| D-3 | Managed files, including code-based CAD, MUST be stored by the implementation and not only referenced in another system. |
| D-4 | Every File MUST have a SHA-256 checksum. |
| D-5 | When a Dataset Version depends on another, it SHOULD record a Dataset Reference to the exact version. |
| D-6 | A derived Dataset Version MUST record the source version it was generated from. |

## 10.4 BOMs and Baselines

| ID | Requirement |
| --- | --- |
| B-1 | A BOM Line MUST point to a child Part and MUST NOT point to a revision. |
| B-2 | A BOM Line MUST state a quantity and its unit. |
| B-3 | A Part MUST NOT contain itself at any level. |
| B-4 | An implementation MUST support the latest released and latest selection rules. |
| B-5 | A structure view MUST report any line that has no matching revision. |
| B-6 | An implementation MUST be able to list where any Part is used, at one level and at all levels. |
| B-7 | A Baseline MUST record the exact Item Revision for every BOM Line at every level. |
| B-8 | A Baseline MUST also record exact content versions for every unreleased revision. |
| B-9 | A Baseline MUST NOT be edited after it is created. |
| B-10 | An assembly MUST NOT be released until every child Part in its BOM has a released revision. |

## 10.5 Definitions, extensions, and modules

| ID | Requirement |
| --- | --- |
| E-1 | Every type, attribute, and relationship definition MUST have a plain-language description that is not empty. |
| E-2 | Every definition MUST have a version number and MUST be available in machine-readable form. |
| E-3 | A type MUST inherit from exactly one parent and MUST NOT remove or redefine what it inherits. |
| E-4 | Deriving an Item type MUST also create its matching Revision and Metadata Set types. |
| E-5 | Names of derived types MUST have a prefix. |
| E-6 | A numeric attribute definition MUST state its unit when the number has one. |
| E-7 | A module MUST NOT alter the base types or the primary Metadata Set. |
| E-8 | A module MUST state how its objects behave when a base revision is released or a new revision is created. |

## 10.6 People, agents, and history

| ID | Requirement |
| --- | --- |
| A-1 | Every action that creates, changes, or deletes data MUST be recorded in an Audit Event. One event MAY cover objects created together. |
| A-2 | An Audit Event MUST identify the user or AI agent that acted, and MUST NOT be edited or deleted. |
| A-3 | Every AI Agent MUST have a responsible user, and its Audit Events MUST name that user. |
| A-4 | Users and agents MUST be deactivated, not deleted. |

## 10.7 Views and exchange

| ID | Requirement |
| --- | --- |
| X-1 | An implementation MUST provide the resolved view in section 8.2. |
| X-2 | An implementation MUST be able to export and import its data in the JSON format in section 9. |
| X-3 | An export MUST include the definition of every derived type it uses. |
| X-4 | An export MUST pass the published JSON Schema and the checks in section 9.3. |
| X-5 | An implementation MAY also support XML that carries the same information. |

# 11. Comparison with STEP and OSLC

This section is for information only and is not binding.

|  | This standard | STEP (ISO 10303) | OSLC |
| --- | --- | --- | --- |
| Main purpose | Manage engineering data day to day | Describe product data so that systems can exchange it | Connect tools so that they can link to each other's data |
| Typical question | What is released, and who changed it? | How do I send this product data to another system? | How does this requirement link to that test? |
| Covers 3D geometry | No. It manages the files | Yes | No |
| Custom attributes | Metadata Sets on derived types | Properties defined in the exchange model | Linked data vocabularies |
| Technical basis | JSON objects with readable definitions | Formal data models in many parts | Linked data and web interfaces |

**STEP.** [ISO 10303-242](https://www.iso.org/standard/84300.html) covers managed 3D engineering data, including product data management. The older [STEP PDM Schema](https://www.mbx-if.org/documents/pdmug_release4_3.pdf) describes itself as a reference model for exchanging a common subset of PDM data. It separates a product, its versions, and views of each version, which is close to the Item and Item Revision split here. The two fit together: an implementation of this standard can manage STEP files as Datasets, and a mapping to STEP could support exchange with suppliers.

**OSLC.** [OSLC Core](https://docs.oasis-open.org/oslc-core/oslc-core/v3.0/cs01/part1-overview/oslc-core-v3.0-cs01-part1-overview.html) aims to integrate information that is shared across different tools. Its [configuration management work](https://oslc-op.github.io/oslc-specs/notes/config-primer/config-primer.html) links to an artifact in general and lets the context decide which version applies. A BOM Line and its selection rule use the same idea. OSLC could link an implementation of this standard to requirements or test tools.

# 12. Open issues

## 12.1 Left to future modules

Two related functions are outside the base data model.

- **Material administration:** Managing materials and their specifications, including which specification revision applied to a build. A Baseline in the base records only the BOM structure. A module can link its own records to a Baseline without changing it.
- **Effectivity:** Planning when a revision applies, such as from a date or a serial number. Section 5.9 explains how this differs from a Baseline.

## 12.2 Open issues

| Issue | Why it matters | Suggested direction |
| --- | --- | --- |
| Units of measure | Free-text units such as "kg" and "KG" will not match across systems | Adopt a published unit code list |
| Obsolete revisions | Version 0.1 has no way to bring an Obsolete revision back | Decide after a pilot |
| Making a whole part obsolete | State applies to each revision, not to the Item | Consider a rule that covers all of an Item's revisions |
| Partial exports | A small export must still include everything its references point to | Define a way to mark objects as left out |
| Large structures | One JSON file can become very large | Consider splitting the object list into several files |
| License | "Permissive" is not yet a specific license, and standards also raise patent questions | Choose separate licenses for the text and the schemas, with legal advice |
| Name and web address | The schema uses a placeholder address, example.org | Choose a permanent address before publishing |
| Ownership of the standard | Someone must decide on changes and version numbers | Name an editor and a simple change process |
| Selection rules from modules | Version 0.1 allows only two selection rules, so an effectivity module could not add its own | Let modules add rules, with their own prefix |

# Sources

- [ISO 10303-242:2025](https://www.iso.org/standard/84300.html), catalog page
- [STEP PDM Schema usage guide, release 4.3](https://www.mbx-if.org/documents/pdmug_release4_3.pdf)
- [OSLC Core 3.0, Part 1: Overview](https://docs.oasis-open.org/oslc-core/oslc-core/v3.0/cs01/part1-overview/oslc-core-v3.0-cs01-part1-overview.html)
- [OSLC Configuration Management primer](https://oslc-op.github.io/oslc-specs/notes/config-primer/config-primer.html)
- [RFC 2119](https://www.rfc-editor.org/info/rfc2119) and [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174.html), on requirement key words
- [JSON Schema specification](https://json-schema.org/specification)
- [JSON Schema discussion group](https://groups.google.com/g/json-schema/c/4jRkjP_EY9k), on checking references
- [XML Schema Complete Reference, section 13.5](https://www.oreilly.com/library/view/xml-schema-complete/0672323745/0672323745_ch13lev1sec5.html), on checking references

The definitions in this standard are original. No vendor schema or documentation was used.

# Appendix: Mermaid source

Paste any block into a Mermaid editor to change a diagram.

## Items, revisions, and their content

```
erDiagram
    ITEM ||--|{ ITEM_REVISION : "has"
    ITEM_REVISION ||--|| METADATA_SET : "Has Metadata Set"
    ITEM_REVISION ||--o{ DATASET : "Has Dataset"
    ITEM_REVISION ||--o| BOM : "Has BOM (parts only)"
    DATASET_TYPE ||--o{ DATASET : "classifies"
    LIFECYCLE_STATE ||--o{ ITEM_REVISION : "is the state of"
    ITEM {
        string number
        string name
    }
    ITEM_REVISION {
        string revisionLabel
        integer revisionSequence
        reference lifecycleState
    }
    DATASET {
        string name
        string role
    }
    DATASET_TYPE {
        string application
        string defaultRole
    }
```

## Versions and files

```
erDiagram
    METADATA_SET ||--|{ METADATA_SET_VERSION : "has"
    DATASET ||--|{ DATASET_VERSION : "has"
    BOM ||--|{ BOM_VERSION : "has"
    DATASET_VERSION }o--|{ FILE : "contains"
    DATASET_VERSION ||--o{ DATASET_REFERENCE : "is the source of"
    DATASET_REFERENCE }o--|| DATASET_VERSION : "points to"
    METADATA_SET_VERSION {
        integer versionNumber
        map values
    }
    DATASET_VERSION {
        integer versionNumber
        string applicationVersion
    }
    BOM_VERSION {
        integer versionNumber
    }
    FILE {
        string fileName
        string checksum
    }
    DATASET_REFERENCE {
        string purpose
    }
```

## Assembly structure

```
erDiagram
    PART ||--|{ PART_REVISION : "has"
    PART_REVISION ||--o| BOM : "Has BOM"
    BOM ||--|{ BOM_VERSION : "has"
    BOM_VERSION ||--|{ BOM_LINE : "contains"
    BOM_LINE }o--|| PART : "points to child"
    BOM_LINE {
        string lineKey
        string findNumber
        decimal quantity
        string unit
    }
```

## Documents that apply to parts

```
erDiagram
    direction LR
    DOCUMENT ||--|{ DOCUMENT_REVISION : "has"
    DOCUMENT_REVISION }o--o{ PART : "Describes"
```

## Release and baselines

```
erDiagram
    ITEM_REVISION ||--o| RELEASE_RECORD : "is released by"
    RELEASE_RECORD |o--|| METADATA_SET_VERSION : "fixes"
    RELEASE_RECORD |o--o{ DATASET_VERSION : "fixes"
    RELEASE_RECORD |o--o| BOM_VERSION : "fixes"
    ITEM_REVISION ||--o{ BASELINE : "is recorded by"
    BASELINE ||--|{ BASELINE_ENTRY : "has"
    BASELINE_ENTRY |o--o{ BASELINE_ENTRY : "is the parent of"
    BASELINE_ENTRY }o--|| ITEM_REVISION : "records"
    BASELINE_ENTRY }o--o| BOM_LINE : "came from"
    BASELINE {
        string name
        string selectionRule
    }
```

## People, agents, and audit history

```
erDiagram
    GROUP }o--o{ USER : "has members"
    USER ||--o{ AI_AGENT : "is responsible for"
    ACTOR ||--o{ AUDIT_EVENT : "performed"
    ACTOR |o--o{ VERSIONED_OBJECT : "has checked out"
    AUDIT_EVENT }o--|| OBJECT : "is about"
    ACTOR {
        string name
        boolean active
    }
    AI_AGENT {
        string softwareVersion
    }
    AUDIT_EVENT {
        string action
        text details
    }
```

## Definitions

```
erDiagram
    TYPE_DEFINITION |o--o{ TYPE_DEFINITION : "is the parent of"
    TYPE_DEFINITION ||--o{ ATTRIBUTE_DEFINITION : "declares"
    TYPE_DEFINITION ||--o{ OBJECT : "describes"
    TYPE_DEFINITION }o--o{ DATASET_TYPE : "allows"
    TYPE_DEFINITION {
        string name
        text description
        string definitionVersion
    }
    ATTRIBUTE_DEFINITION {
        string name
        text description
        string dataType
        boolean required
        string unit
    }
```

## Item type families

```
flowchart BT
    subgraph g1 [Item family]
      direction BT
      P[Part] --> I[Item]
      D[Document] --> I
      MP[Mechanical Part]:::x --> P
    end
    subgraph g2 [Revision family]
      direction BT
      PR[Part Revision] --> IR[Item Revision]
      DR[Document Revision] --> IR
      MPR[Mechanical Part Revision]:::x --> PR
    end
    subgraph g3 [Metadata Set family]
      direction BT
      PM[Part Metadata Set] --> IM[Item Metadata Set]
      DM[Document Metadata Set] --> IM
      MPM[Mechanical Part Metadata Set]:::x --> PM
    end
    classDef x fill:#dbeafe,stroke:#2563eb,stroke-width:2px
```
