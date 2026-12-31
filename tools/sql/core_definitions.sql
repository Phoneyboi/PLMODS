-- The standard's own type definitions, the first user, and a description of each table.
-- Generated from standard/core-types.json by plmods_tools/build_core_sql.py. Do not edit by hand.

SET CONSTRAINTS ALL DEFERRED;

-- The first user, who is its own creator. Change the two names to your own.
INSERT INTO plm.object (id, type, core_type, type_version, created_by)
VALUES (nextval('plm.object_id_seq')::text, 'User', 'User', '0.1.0', currval('plm.object_id_seq')::text);
INSERT INTO plm.actor (id, name) VALUES (currval('plm.object_id_seq')::text, 'Administrator');
INSERT INTO plm.app_user (id, login_name) VALUES (currval('plm.object_id_seq')::text, 'admin');

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Object', 'Object', 'The root of every type. It gives each object its identity and records who created it and when.', '0.1.0', NULL, true, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Object', 'id', 1, NULL, 'Permanent identifier, assigned by the system. It carries no meaning.',
    'string', true, false, NULL, NULL, '"1042"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Object', 'type', 2, NULL, 'Name of the object''s type. It never changes after creation.',
    'string', true, false, NULL, NULL, '"Part"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Object', 'typeVersion', 3, NULL, 'Version of the type definition that applied when the object was created.',
    'string', true, false, NULL, NULL, '"0.1.0"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Object', 'createdBy', 4, NULL, 'The user or AI agent that created the object.',
    'reference:Actor', true, false, NULL, NULL, '"1001"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Object', 'createdAt', 5, NULL, 'When the object was created, in RFC 3339 form with a time zone.',
    'dateTime', true, false, NULL, NULL, '"2026-10-05T14:30:00Z"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Object', '0.1.0', '{"name": "Object", "label": "Object", "abstract": true, "definitionVersion": "0.1.0", "description": "The root of every type. It gives each object its identity and records who created it and when.", "attributes": [{"name": "id", "dataType": "string", "required": true, "multiple": false, "description": "Permanent identifier, assigned by the system. It carries no meaning.", "example": "1042"}, {"name": "type", "dataType": "string", "required": true, "multiple": false, "description": "Name of the object''s type. It never changes after creation.", "example": "Part"}, {"name": "typeVersion", "dataType": "string", "required": true, "multiple": false, "description": "Version of the type definition that applied when the object was created.", "example": "0.1.0"}, {"name": "createdBy", "dataType": "reference:Actor", "required": true, "multiple": false, "description": "The user or AI agent that created the object.", "example": "1001"}, {"name": "createdAt", "dataType": "dateTime", "required": true, "multiple": false, "description": "When the object was created, in RFC 3339 form with a time zone.", "example": "2026-10-05T14:30:00Z"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Item', 'Item', 'Something the organization manages and identifies by number, such as a part or a document. It holds what stays the same across all of its revisions.', '0.1.0', 'Object', true, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Item', 'number', 1, NULL, 'The human-readable part or document number, unique across all Items in the organization.',
    'string', true, false, NULL, NULL, '"100102"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Item', 'name', 2, NULL, 'Short name that people use to recognize the Item.',
    'string', true, false, NULL, NULL, '"Hinge Pin"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Item', '0.1.0', '{"name": "Item", "label": "Item", "inheritsFrom": "Object", "abstract": true, "definitionVersion": "0.1.0", "description": "Something the organization manages and identifies by number, such as a part or a document. It holds what stays the same across all of its revisions.", "attributes": [{"name": "number", "dataType": "string", "required": true, "multiple": false, "description": "The human-readable part or document number, unique across all Items in the organization.", "example": "100102"}, {"name": "name", "dataType": "string", "required": true, "multiple": false, "description": "Short name that people use to recognize the Item.", "example": "Hinge Pin"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Part', 'Part', 'A physical or logical thing that a product is built from. An assembly is a Part whose revision has a BOM.', '0.1.0', 'Item', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Part', '0.1.0', '{"name": "Part", "label": "Part", "inheritsFrom": "Item", "abstract": false, "definitionVersion": "0.1.0", "description": "A physical or logical thing that a product is built from. An assembly is a Part whose revision has a BOM.", "attributes": []}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Document', 'Document', 'A managed document with its own number and revisions, such as a test procedure that applies to many parts.', '0.1.0', 'Item', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Document', '0.1.0', '{"name": "Document", "label": "Document", "inheritsFrom": "Item", "abstract": false, "definitionVersion": "0.1.0", "description": "A managed document with its own number and revisions, such as a test procedure that applies to many parts.", "attributes": []}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'ItemRevision', 'Item Revision', 'One formal issue of an Item, such as revision A or B. It is what gets released.', '0.1.0', 'Object', true, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ItemRevision', 'item', 1, NULL, 'The Item this revision belongs to.',
    'reference:Item', true, false, NULL, NULL, '"1030"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ItemRevision', 'revisionLabel', 2, NULL, 'The label people see. Each organization chooses its own scheme.',
    'string', true, false, NULL, NULL, '"A"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ItemRevision', 'revisionSequence', 3, NULL, 'Position in the revision order: 1, 2, 3. Rules use this number and never the label.',
    'integer', true, false, NULL, NULL, '1'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ItemRevision', 'lifecycleState', 4, NULL, 'The current state. It is the only attribute that can change after release.',
    'reference:LifecycleState', true, false, NULL, NULL, '"1012"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ItemRevision', 'releasedBy', 5, NULL, 'Who released the revision. Required once it is released.',
    'reference:Actor', false, false, NULL, NULL, '"1001"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ItemRevision', 'releasedAt', 6, NULL, 'When the revision was released. Required once it is released.',
    'dateTime', false, false, NULL, NULL, '"2026-10-12T09:00:00Z"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ItemRevision', 'createdFrom', 7, NULL, 'The revision whose content was copied to start this one, by a new revision or a save-as. Empty for new work.',
    'reference:ItemRevision', false, false, NULL, NULL, '"1031"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('ItemRevision', '0.1.0', '{"name": "ItemRevision", "label": "Item Revision", "inheritsFrom": "Object", "abstract": true, "definitionVersion": "0.1.0", "description": "One formal issue of an Item, such as revision A or B. It is what gets released.", "attributes": [{"name": "item", "dataType": "reference:Item", "required": true, "multiple": false, "description": "The Item this revision belongs to.", "example": "1030"}, {"name": "revisionLabel", "dataType": "string", "required": true, "multiple": false, "description": "The label people see. Each organization chooses its own scheme.", "example": "A"}, {"name": "revisionSequence", "dataType": "integer", "required": true, "multiple": false, "description": "Position in the revision order: 1, 2, 3. Rules use this number and never the label.", "example": 1}, {"name": "lifecycleState", "dataType": "reference:LifecycleState", "required": true, "multiple": false, "description": "The current state. It is the only attribute that can change after release.", "example": "1012"}, {"name": "releasedBy", "dataType": "reference:Actor", "required": false, "multiple": false, "description": "Who released the revision. Required once it is released.", "example": "1001"}, {"name": "releasedAt", "dataType": "dateTime", "required": false, "multiple": false, "description": "When the revision was released. Required once it is released.", "example": "2026-10-12T09:00:00Z"}, {"name": "createdFrom", "dataType": "reference:ItemRevision", "required": false, "multiple": false, "description": "The revision whose content was copied to start this one, by a new revision or a save-as. Empty for new work.", "example": "1031"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'PartRevision', 'Part Revision', 'One formal issue of a Part.', '0.1.0', 'ItemRevision', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('PartRevision', '0.1.0', '{"name": "PartRevision", "label": "Part Revision", "inheritsFrom": "ItemRevision", "abstract": false, "definitionVersion": "0.1.0", "description": "One formal issue of a Part.", "attributes": []}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'DocumentRevision', 'Document Revision', 'One formal issue of a Document.', '0.1.0', 'ItemRevision', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('DocumentRevision', '0.1.0', '{"name": "DocumentRevision", "label": "Document Revision", "inheritsFrom": "ItemRevision", "abstract": false, "definitionVersion": "0.1.0", "description": "One formal issue of a Document.", "attributes": []}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'VersionedObject', 'Versioned Object', 'Content that gains a new version each time it is saved. It is the lasting object, and its Versions hold the content.', '0.1.0', 'Object', true, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('VersionedObject', 'checkedOutBy', 1, NULL, 'Who has reserved the object for editing. Empty when it is checked in.',
    'reference:Actor', false, false, NULL, NULL, '"1001"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('VersionedObject', 'checkedOutAt', 2, NULL, 'When it was checked out. Empty when it is checked in.',
    'dateTime', false, false, NULL, NULL, '"2026-10-06T08:15:00Z"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('VersionedObject', 'copiedFromVersion', 3, NULL, 'The exact version this object was copied from, when a new revision or a save-as created it.',
    'reference:Version', false, false, NULL, NULL, '"1052"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('VersionedObject', '0.1.0', '{"name": "VersionedObject", "label": "Versioned Object", "inheritsFrom": "Object", "abstract": true, "definitionVersion": "0.1.0", "description": "Content that gains a new version each time it is saved. It is the lasting object, and its Versions hold the content.", "attributes": [{"name": "checkedOutBy", "dataType": "reference:Actor", "required": false, "multiple": false, "description": "Who has reserved the object for editing. Empty when it is checked in.", "example": "1001"}, {"name": "checkedOutAt", "dataType": "dateTime", "required": false, "multiple": false, "description": "When it was checked out. Empty when it is checked in.", "example": "2026-10-06T08:15:00Z"}, {"name": "copiedFromVersion", "dataType": "reference:Version", "required": false, "multiple": false, "description": "The exact version this object was copied from, when a new revision or a save-as created it.", "example": "1052"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'MetadataSet', 'Metadata Set', 'A versioned set of attribute values. It is where custom attributes live.', '0.1.0', 'VersionedObject', true, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('MetadataSet', '0.1.0', '{"name": "MetadataSet", "label": "Metadata Set", "inheritsFrom": "VersionedObject", "abstract": true, "definitionVersion": "0.1.0", "description": "A versioned set of attribute values. It is where custom attributes live.", "attributes": []}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'ItemMetadataSet', 'Item Metadata Set', 'The primary Metadata Set of an Item Revision. Every Item type''s Metadata Set inherits from it.', '0.1.0', 'MetadataSet', true, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ItemMetadataSet', 'description', 1, NULL, 'What the item is and what it is for, in plain language. Recommended for every item.',
    'text', false, false, NULL, NULL, '"Pin that joins the two hinge leaves."'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('ItemMetadataSet', '0.1.0', '{"name": "ItemMetadataSet", "label": "Item Metadata Set", "inheritsFrom": "MetadataSet", "abstract": true, "definitionVersion": "0.1.0", "description": "The primary Metadata Set of an Item Revision. Every Item type''s Metadata Set inherits from it.", "attributes": [{"name": "description", "dataType": "text", "required": false, "multiple": false, "description": "What the item is and what it is for, in plain language. Recommended for every item.", "example": "Pin that joins the two hinge leaves."}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'PartMetadataSet', 'Part Metadata Set', 'The primary Metadata Set of a Part Revision.', '0.1.0', 'ItemMetadataSet', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('PartMetadataSet', 'defaultUnit', 1, NULL, 'The unit in which the part is normally counted or measured. Applications offer it when a BOM line is added.',
    'string', true, false, NULL, NULL, '"each"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('PartMetadataSet', '0.1.0', '{"name": "PartMetadataSet", "label": "Part Metadata Set", "inheritsFrom": "ItemMetadataSet", "abstract": false, "definitionVersion": "0.1.0", "description": "The primary Metadata Set of a Part Revision.", "attributes": [{"name": "defaultUnit", "dataType": "string", "required": true, "multiple": false, "description": "The unit in which the part is normally counted or measured. Applications offer it when a BOM line is added.", "example": "each"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'DocumentMetadataSet', 'Document Metadata Set', 'The primary Metadata Set of a Document Revision.', '0.1.0', 'ItemMetadataSet', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('DocumentMetadataSet', '0.1.0', '{"name": "DocumentMetadataSet", "label": "Document Metadata Set", "inheritsFrom": "ItemMetadataSet", "abstract": false, "definitionVersion": "0.1.0", "description": "The primary Metadata Set of a Document Revision.", "attributes": []}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Dataset', 'Dataset', 'A managed set of files, such as a CAD model or a drawing. Its files are versioned together as a unit.', '0.1.0', 'VersionedObject', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Dataset', 'name', 1, NULL, 'Short name that says what the files are.',
    'string', true, false, NULL, NULL, '"Hinge pin model"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Dataset', 'datasetType', 2, NULL, 'The kind of file, which also identifies the application that opens it.',
    'reference:DatasetType', true, false, NULL, NULL, '"1015"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Dataset', 'role', 3, NULL, 'Source files are edited directly. Derived files are generated from a source, such as a PDF made from a drawing.',
    'string', true, false, NULL, '{source,derived}'::text[], '"source"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Dataset', '0.1.0', '{"name": "Dataset", "label": "Dataset", "inheritsFrom": "VersionedObject", "abstract": false, "definitionVersion": "0.1.0", "description": "A managed set of files, such as a CAD model or a drawing. Its files are versioned together as a unit.", "attributes": [{"name": "name", "dataType": "string", "required": true, "multiple": false, "description": "Short name that says what the files are.", "example": "Hinge pin model"}, {"name": "datasetType", "dataType": "reference:DatasetType", "required": true, "multiple": false, "description": "The kind of file, which also identifies the application that opens it.", "example": "1015"}, {"name": "role", "dataType": "string", "required": true, "multiple": false, "description": "Source files are edited directly. Derived files are generated from a source, such as a PDF made from a drawing.", "allowedValues": ["source", "derived"], "example": "source"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'BOM', 'BOM', 'The list of components in an assembly.', '0.1.0', 'VersionedObject', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('BOM', '0.1.0', '{"name": "BOM", "label": "BOM", "inheritsFrom": "VersionedObject", "abstract": false, "definitionVersion": "0.1.0", "description": "The list of components in an assembly.", "attributes": []}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Version', 'Version', 'The content of a Versioned Object as it was at one save. It is never edited.', '0.1.0', 'Object', true, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Version', 'versionedObject', 1, NULL, 'The object this version belongs to.',
    'reference:VersionedObject', true, false, NULL, NULL, '"1033"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Version', 'versionNumber', 2, NULL, '1 for the first save, then one higher for each later save.',
    'integer', true, false, NULL, NULL, '2'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Version', 'comment', 3, NULL, 'Why the change was made.',
    'text', false, false, NULL, NULL, '"Material confirmed with supplier."'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Version', '0.1.0', '{"name": "Version", "label": "Version", "inheritsFrom": "Object", "abstract": true, "definitionVersion": "0.1.0", "description": "The content of a Versioned Object as it was at one save. It is never edited.", "attributes": [{"name": "versionedObject", "dataType": "reference:VersionedObject", "required": true, "multiple": false, "description": "The object this version belongs to.", "example": "1033"}, {"name": "versionNumber", "dataType": "integer", "required": true, "multiple": false, "description": "1 for the first save, then one higher for each later save.", "example": 2}, {"name": "comment", "dataType": "text", "required": false, "multiple": false, "description": "Why the change was made.", "example": "Material confirmed with supplier."}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'MetadataSetVersion', 'Metadata Set Version', 'The attribute values of a Metadata Set at one save.', '0.1.0', 'Version', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('MetadataSetVersion', 'valuesTypeVersion', 1, NULL, 'Version of the Metadata Set''s type definition that these values follow.',
    'string', true, false, NULL, NULL, '"1.0"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('MetadataSetVersion', 'values', 2, NULL, 'One value for each attribute that has one, using the attribute names from the Metadata Set type.',
    'attributeValues', true, false, NULL, NULL, '{"material": "Stainless steel 304"}'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('MetadataSetVersion', '0.1.0', '{"name": "MetadataSetVersion", "label": "Metadata Set Version", "inheritsFrom": "Version", "abstract": false, "definitionVersion": "0.1.0", "description": "The attribute values of a Metadata Set at one save.", "attributes": [{"name": "valuesTypeVersion", "dataType": "string", "required": true, "multiple": false, "description": "Version of the Metadata Set''s type definition that these values follow.", "example": "1.0"}, {"name": "values", "dataType": "attributeValues", "required": true, "multiple": false, "description": "One value for each attribute that has one, using the attribute names from the Metadata Set type.", "example": {"material": "Stainless steel 304"}}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'DatasetVersion', 'Dataset Version', 'The files of a Dataset at one save.', '0.1.0', 'Version', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('DatasetVersion', 'files', 1, NULL, 'The files in this version. There is at least one.',
    'reference:File', true, true, NULL, NULL, '["1036"]'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('DatasetVersion', 'applicationVersion', 2, NULL, 'The version of the application that saved the files. Recommended for CAD and code.',
    'string', false, false, NULL, NULL, '"ExampleCAD 2026"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('DatasetVersion', '0.1.0', '{"name": "DatasetVersion", "label": "Dataset Version", "inheritsFrom": "Version", "abstract": false, "definitionVersion": "0.1.0", "description": "The files of a Dataset at one save.", "attributes": [{"name": "files", "dataType": "reference:File", "required": true, "multiple": true, "description": "The files in this version. There is at least one.", "example": ["1036"]}, {"name": "applicationVersion", "dataType": "string", "required": false, "multiple": false, "description": "The version of the application that saved the files. Recommended for CAD and code.", "example": "ExampleCAD 2026"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'BOMVersion', 'BOM Version', 'The BOM as it was at one save. Its content is the set of BOM Lines that start from it.', '0.1.0', 'Version', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('BOMVersion', '0.1.0', '{"name": "BOMVersion", "label": "BOM Version", "inheritsFrom": "Version", "abstract": false, "definitionVersion": "0.1.0", "description": "The BOM as it was at one save. Its content is the set of BOM Lines that start from it.", "attributes": []}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'File', 'File', 'One stored file. Its content never changes.', '0.1.0', 'Object', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('File', 'fileName', 1, NULL, 'The file name with its extension.',
    'string', true, false, NULL, NULL, '"100102.xprt"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('File', 'sizeBytes', 2, NULL, 'Size of the file in bytes.',
    'integer', true, false, NULL, NULL, '48213'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('File', 'checksum', 3, NULL, 'SHA-256 fingerprint of the content, in lowercase hexadecimal. It shows whether a file has been altered.',
    'string', true, false, NULL, NULL, '"9f2c…"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('File', '0.1.0', '{"name": "File", "label": "File", "inheritsFrom": "Object", "abstract": false, "definitionVersion": "0.1.0", "description": "One stored file. Its content never changes.", "attributes": [{"name": "fileName", "dataType": "string", "required": true, "multiple": false, "description": "The file name with its extension.", "example": "100102.xprt"}, {"name": "sizeBytes", "dataType": "integer", "required": true, "multiple": false, "description": "Size of the file in bytes.", "example": 48213}, {"name": "checksum", "dataType": "string", "required": true, "multiple": false, "description": "SHA-256 fingerprint of the content, in lowercase hexadecimal. It shows whether a file has been altered.", "example": "9f2c…"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Relationship', 'Relationship', 'A typed link from one object, the source, to another, the target.', '0.1.0', 'Object', true, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Relationship', 'source', 1, NULL, 'The object the link starts from. The link belongs to this object.',
    'reference:Object', true, false, NULL, NULL, '"1031"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Relationship', 'target', 2, NULL, 'The object the link points to.',
    'reference:Object', true, false, NULL, NULL, '"1033"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Relationship', 'values', 3, NULL, 'Values of any attributes that a derived relationship type adds.',
    'attributeValues', false, false, NULL, NULL, '{"note": "Apply adhesive"}'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Relationship', '0.1.0', '{"name": "Relationship", "label": "Relationship", "inheritsFrom": "Object", "abstract": true, "definitionVersion": "0.1.0", "description": "A typed link from one object, the source, to another, the target.", "attributes": [{"name": "source", "dataType": "reference:Object", "required": true, "multiple": false, "description": "The object the link starts from. The link belongs to this object.", "example": "1031"}, {"name": "target", "dataType": "reference:Object", "required": true, "multiple": false, "description": "The object the link points to.", "example": "1033"}, {"name": "values", "dataType": "attributeValues", "required": false, "multiple": false, "description": "Values of any attributes that a derived relationship type adds.", "example": {"note": "Apply adhesive"}}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'HasMetadataSet', 'Has Metadata Set', 'Connects an Item Revision to its primary Metadata Set.', '0.1.0', 'Relationship', false, 'ItemRevision', 'ItemMetadataSet', '1', '1' FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('HasMetadataSet', '0.1.0', '{"name": "HasMetadataSet", "label": "Has Metadata Set", "inheritsFrom": "Relationship", "abstract": false, "definitionVersion": "0.1.0", "description": "Connects an Item Revision to its primary Metadata Set.", "attributes": [], "sourceType": "ItemRevision", "targetType": "ItemMetadataSet", "targetsPerSource": "1", "sourcesPerTarget": "1"}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'HasDataset', 'Has Dataset', 'Connects an Item Revision to a Dataset that belongs to it.', '0.1.0', 'Relationship', false, 'ItemRevision', 'Dataset', '0..*', '1' FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('HasDataset', '0.1.0', '{"name": "HasDataset", "label": "Has Dataset", "inheritsFrom": "Relationship", "abstract": false, "definitionVersion": "0.1.0", "description": "Connects an Item Revision to a Dataset that belongs to it.", "attributes": [], "sourceType": "ItemRevision", "targetType": "Dataset", "targetsPerSource": "0..*", "sourcesPerTarget": "1"}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'HasBOM', 'Has BOM', 'Connects a Part Revision to its BOM.', '0.1.0', 'Relationship', false, 'PartRevision', 'BOM', '0..1', '1' FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('HasBOM', '0.1.0', '{"name": "HasBOM", "label": "Has BOM", "inheritsFrom": "Relationship", "abstract": false, "definitionVersion": "0.1.0", "description": "Connects a Part Revision to its BOM.", "attributes": [], "sourceType": "PartRevision", "targetType": "BOM", "targetsPerSource": "0..1", "sourcesPerTarget": "1"}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'BOMLine', 'BOM Line', 'States that an assembly uses a quantity of a child Part.', '0.1.0', 'Relationship', false, 'BOMVersion', 'Part', '1..*', '0..*' FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BOMLine', 'lineKey', 1, NULL, 'Identifies the same line across BOM versions and revisions, so that two BOMs can be compared.',
    'string', true, false, NULL, NULL, '"L2"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BOMLine', 'findNumber', 2, NULL, 'The item number shown on the drawing and in the parts list.',
    'string', true, false, NULL, NULL, '"20"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BOMLine', 'quantity', 3, NULL, 'How many or how much of the child is used. Greater than zero.',
    'decimal', true, false, NULL, NULL, '1'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BOMLine', 'unit', 4, NULL, 'The unit of the quantity.',
    'string', true, false, NULL, NULL, '"each"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('BOMLine', '0.1.0', '{"name": "BOMLine", "label": "BOM Line", "inheritsFrom": "Relationship", "abstract": false, "definitionVersion": "0.1.0", "description": "States that an assembly uses a quantity of a child Part.", "attributes": [{"name": "lineKey", "dataType": "string", "required": true, "multiple": false, "description": "Identifies the same line across BOM versions and revisions, so that two BOMs can be compared.", "example": "L2"}, {"name": "findNumber", "dataType": "string", "required": true, "multiple": false, "description": "The item number shown on the drawing and in the parts list.", "example": "20"}, {"name": "quantity", "dataType": "decimal", "required": true, "multiple": false, "description": "How many or how much of the child is used. Greater than zero.", "example": 1}, {"name": "unit", "dataType": "string", "required": true, "multiple": false, "description": "The unit of the quantity.", "example": "each"}], "sourceType": "BOMVersion", "targetType": "Part", "targetsPerSource": "1..*", "sourcesPerTarget": "0..*"}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Describes', 'Describes', 'States that a Document applies to a Part.', '0.1.0', 'Relationship', false, 'DocumentRevision', 'Part', '0..*', '0..*' FROM o;

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Describes', '0.1.0', '{"name": "Describes", "label": "Describes", "inheritsFrom": "Relationship", "abstract": false, "definitionVersion": "0.1.0", "description": "States that a Document applies to a Part.", "attributes": [], "sourceType": "DocumentRevision", "targetType": "Part", "targetsPerSource": "0..*", "sourcesPerTarget": "0..*"}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'DatasetReference', 'Dataset Reference', 'States that the files in one Dataset Version depend on the files in another.', '0.1.0', 'Relationship', false, 'DatasetVersion', 'DatasetVersion', '0..*', '0..*' FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('DatasetReference', 'purpose', 1, NULL, 'Why the link exists. An assembly model uses a part model, a drawing documents a model, and a PDF is generated from a drawing.',
    'string', true, false, NULL, '{uses,documents,generatedFrom}'::text[], '"documents"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('DatasetReference', '0.1.0', '{"name": "DatasetReference", "label": "Dataset Reference", "inheritsFrom": "Relationship", "abstract": false, "definitionVersion": "0.1.0", "description": "States that the files in one Dataset Version depend on the files in another.", "attributes": [{"name": "purpose", "dataType": "string", "required": true, "multiple": false, "description": "Why the link exists. An assembly model uses a part model, a drawing documents a model, and a PDF is generated from a drawing.", "allowedValues": ["uses", "documents", "generatedFrom"], "example": "documents"}], "sourceType": "DatasetVersion", "targetType": "DatasetVersion", "targetsPerSource": "0..*", "sourcesPerTarget": "0..*"}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'ReleaseRecord', 'Release Record', 'The exact content that was released for one Item Revision.', '0.1.0', 'Object', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ReleaseRecord', 'itemRevision', 1, NULL, 'The revision that was released.',
    'reference:ItemRevision', true, false, NULL, NULL, '"1031"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ReleaseRecord', 'metadataSetVersion', 2, NULL, 'The released version of the Metadata Set.',
    'reference:MetadataSetVersion', true, false, NULL, NULL, '"1052"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ReleaseRecord', 'datasetVersions', 3, NULL, 'The released version of each Dataset.',
    'reference:DatasetVersion', false, true, NULL, NULL, '["1037"]'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('ReleaseRecord', 'bomVersion', 4, NULL, 'The released version of the BOM. Required when the revision has a BOM.',
    'reference:BOMVersion', false, false, NULL, NULL, '"1049"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('ReleaseRecord', '0.1.0', '{"name": "ReleaseRecord", "label": "Release Record", "inheritsFrom": "Object", "abstract": false, "definitionVersion": "0.1.0", "description": "The exact content that was released for one Item Revision.", "attributes": [{"name": "itemRevision", "dataType": "reference:ItemRevision", "required": true, "multiple": false, "description": "The revision that was released.", "example": "1031"}, {"name": "metadataSetVersion", "dataType": "reference:MetadataSetVersion", "required": true, "multiple": false, "description": "The released version of the Metadata Set.", "example": "1052"}, {"name": "datasetVersions", "dataType": "reference:DatasetVersion", "required": false, "multiple": true, "description": "The released version of each Dataset.", "example": ["1037"]}, {"name": "bomVersion", "dataType": "reference:BOMVersion", "required": false, "multiple": false, "description": "The released version of the BOM. Required when the revision has a BOM.", "example": "1049"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Baseline', 'Baseline', 'A permanent record of an assembly at a point in time.', '0.1.0', 'Object', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Baseline', 'name', 1, NULL, 'Name that says what the Baseline is for.',
    'string', true, false, NULL, NULL, '"Hinge first production"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Baseline', 'description', 2, NULL, 'Why the Baseline was made.',
    'text', false, false, NULL, NULL, '"Configuration sent to manufacturing."'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Baseline', 'itemRevision', 3, NULL, 'The top-level revision the Baseline describes.',
    'reference:ItemRevision', true, false, NULL, NULL, '"1046"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Baseline', 'selectionRule', 4, NULL, 'The rule that selected each child revision.',
    'string', true, false, NULL, '{latestReleased,latest}'::text[], '"latestReleased"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Baseline', '0.1.0', '{"name": "Baseline", "label": "Baseline", "inheritsFrom": "Object", "abstract": false, "definitionVersion": "0.1.0", "description": "A permanent record of an assembly at a point in time.", "attributes": [{"name": "name", "dataType": "string", "required": true, "multiple": false, "description": "Name that says what the Baseline is for.", "example": "Hinge first production"}, {"name": "description", "dataType": "text", "required": false, "multiple": false, "description": "Why the Baseline was made.", "example": "Configuration sent to manufacturing."}, {"name": "itemRevision", "dataType": "reference:ItemRevision", "required": true, "multiple": false, "description": "The top-level revision the Baseline describes.", "example": "1046"}, {"name": "selectionRule", "dataType": "string", "required": true, "multiple": false, "description": "The rule that selected each child revision.", "allowedValues": ["latestReleased", "latest"], "example": "latestReleased"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'BaselineEntry', 'Baseline Entry', 'One position in the structure that a Baseline records.', '0.1.0', 'Object', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BaselineEntry', 'baseline', 1, NULL, 'The Baseline this entry belongs to.',
    'reference:Baseline', true, false, NULL, NULL, '"1071"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BaselineEntry', 'parentEntry', 2, NULL, 'The entry one level up. Empty only for the top-level entry.',
    'reference:BaselineEntry', false, false, NULL, NULL, '"1072"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BaselineEntry', 'bomLine', 3, NULL, 'The BOM line this entry records. Empty only for the top-level entry.',
    'reference:BOMLine', false, false, NULL, NULL, '"1051"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BaselineEntry', 'itemRevision', 4, NULL, 'The exact revision used at this position.',
    'reference:ItemRevision', true, false, NULL, NULL, '"1031"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BaselineEntry', 'metadataSetVersion', 5, NULL, 'Exact Metadata Set version. Required when the revision was not released.',
    'reference:MetadataSetVersion', false, false, NULL, NULL, '"1052"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BaselineEntry', 'datasetVersions', 6, NULL, 'Exact Dataset versions. Required when the revision was not released and has Datasets.',
    'reference:DatasetVersion', false, true, NULL, NULL, '["1037"]'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('BaselineEntry', 'bomVersion', 7, NULL, 'Exact BOM version. Required when the revision was not released and has a BOM.',
    'reference:BOMVersion', false, false, NULL, NULL, '"1049"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('BaselineEntry', '0.1.0', '{"name": "BaselineEntry", "label": "Baseline Entry", "inheritsFrom": "Object", "abstract": false, "definitionVersion": "0.1.0", "description": "One position in the structure that a Baseline records.", "attributes": [{"name": "baseline", "dataType": "reference:Baseline", "required": true, "multiple": false, "description": "The Baseline this entry belongs to.", "example": "1071"}, {"name": "parentEntry", "dataType": "reference:BaselineEntry", "required": false, "multiple": false, "description": "The entry one level up. Empty only for the top-level entry.", "example": "1072"}, {"name": "bomLine", "dataType": "reference:BOMLine", "required": false, "multiple": false, "description": "The BOM line this entry records. Empty only for the top-level entry.", "example": "1051"}, {"name": "itemRevision", "dataType": "reference:ItemRevision", "required": true, "multiple": false, "description": "The exact revision used at this position.", "example": "1031"}, {"name": "metadataSetVersion", "dataType": "reference:MetadataSetVersion", "required": false, "multiple": false, "description": "Exact Metadata Set version. Required when the revision was not released.", "example": "1052"}, {"name": "datasetVersions", "dataType": "reference:DatasetVersion", "required": false, "multiple": true, "description": "Exact Dataset versions. Required when the revision was not released and has Datasets.", "example": ["1037"]}, {"name": "bomVersion", "dataType": "reference:BOMVersion", "required": false, "multiple": false, "description": "Exact BOM version. Required when the revision was not released and has a BOM.", "example": "1049"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Actor', 'Actor', 'Whoever performs an action: a person or an AI agent.', '0.1.0', 'Object', true, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Actor', 'name', 1, NULL, 'Display name.',
    'string', true, false, NULL, NULL, '"Maria Ortiz"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Actor', 'active', 2, NULL, 'Whether the actor can still perform actions. Actors are deactivated and never deleted, so that history stays readable.',
    'boolean', true, false, NULL, NULL, 'true'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Actor', '0.1.0', '{"name": "Actor", "label": "Actor", "inheritsFrom": "Object", "abstract": true, "definitionVersion": "0.1.0", "description": "Whoever performs an action: a person or an AI agent.", "attributes": [{"name": "name", "dataType": "string", "required": true, "multiple": false, "description": "Display name.", "example": "Maria Ortiz"}, {"name": "active", "dataType": "boolean", "required": true, "multiple": false, "description": "Whether the actor can still perform actions. Actors are deactivated and never deleted, so that history stays readable.", "example": true}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'User', 'User', 'A person who uses the system.', '0.1.0', 'Actor', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('User', 'loginName', 1, NULL, 'The name the person signs in with, unique within the organization.',
    'string', true, false, NULL, NULL, '"mortiz"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('User', '0.1.0', '{"name": "User", "label": "User", "inheritsFrom": "Actor", "abstract": false, "definitionVersion": "0.1.0", "description": "A person who uses the system.", "attributes": [{"name": "loginName", "dataType": "string", "required": true, "multiple": false, "description": "The name the person signs in with, unique within the organization.", "example": "mortiz"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'AIAgent', 'AI Agent', 'A software agent that acts in the system.', '0.1.0', 'Actor', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AIAgent', 'responsibleUser', 1, NULL, 'The person accountable for what the agent does.',
    'reference:User', true, false, NULL, NULL, '"1001"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AIAgent', 'softwareVersion', 2, NULL, 'The agent software or model and its version, as known to the organization.',
    'string', true, false, NULL, NULL, '"metadata-assistant 1.4"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('AIAgent', '0.1.0', '{"name": "AIAgent", "label": "AI Agent", "inheritsFrom": "Actor", "abstract": false, "definitionVersion": "0.1.0", "description": "A software agent that acts in the system.", "attributes": [{"name": "responsibleUser", "dataType": "reference:User", "required": true, "multiple": false, "description": "The person accountable for what the agent does.", "example": "1001"}, {"name": "softwareVersion", "dataType": "string", "required": true, "multiple": false, "description": "The agent software or model and its version, as known to the organization.", "example": "metadata-assistant 1.4"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Group', 'Group', 'A named set of users, such as a department or a project team.', '0.1.0', 'Object', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Group', 'name', 1, NULL, 'Name of the group, unique within the organization.',
    'string', true, false, NULL, NULL, '"Mechanical Engineering"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Group', 'description', 2, NULL, 'What the group is for.',
    'text', true, false, NULL, NULL, '"Designs and releases mechanical parts."'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Group', 'members', 3, NULL, 'The users in the group.',
    'reference:User', false, true, NULL, NULL, '["1001"]'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Group', '0.1.0', '{"name": "Group", "label": "Group", "inheritsFrom": "Object", "abstract": false, "definitionVersion": "0.1.0", "description": "A named set of users, such as a department or a project team.", "attributes": [{"name": "name", "dataType": "string", "required": true, "multiple": false, "description": "Name of the group, unique within the organization.", "example": "Mechanical Engineering"}, {"name": "description", "dataType": "text", "required": true, "multiple": false, "description": "What the group is for.", "example": "Designs and releases mechanical parts."}, {"name": "members", "dataType": "reference:User", "required": false, "multiple": true, "description": "The users in the group.", "example": ["1001"]}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'AuditEvent', 'Audit Event', 'A permanent record of one action. The inherited createdBy and createdAt say who performed it and when.', '0.1.0', 'Object', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AuditEvent', 'action', 1, NULL, 'What was done.',
    'string', true, false, NULL, '{create,change,checkOut,save,checkIn,revise,saveAs,stateChange,release,baseline,link,unlink,delete}'::text[], '"save"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AuditEvent', 'subject', 2, NULL, 'ID of the object that was acted on. The object may since have been deleted.',
    'string', true, false, NULL, NULL, '"1033"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AuditEvent', 'responsibleUser', 3, NULL, 'The person accountable for the action. Required when an AI agent performed it.',
    'reference:User', false, false, NULL, NULL, '"1001"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AuditEvent', 'details', 4, NULL, 'What changed, including old and new values where that applies.',
    'text', false, false, NULL, NULL, '"Version 2 saved. material: Steel to Stainless steel 304."'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('AuditEvent', '0.1.0', '{"name": "AuditEvent", "label": "Audit Event", "inheritsFrom": "Object", "abstract": false, "definitionVersion": "0.1.0", "description": "A permanent record of one action. The inherited createdBy and createdAt say who performed it and when.", "attributes": [{"name": "action", "dataType": "string", "required": true, "multiple": false, "description": "What was done.", "allowedValues": ["create", "change", "checkOut", "save", "checkIn", "revise", "saveAs", "stateChange", "release", "baseline", "link", "unlink", "delete"], "example": "save"}, {"name": "subject", "dataType": "string", "required": true, "multiple": false, "description": "ID of the object that was acted on. The object may since have been deleted.", "example": "1033"}, {"name": "responsibleUser", "dataType": "reference:User", "required": false, "multiple": false, "description": "The person accountable for the action. Required when an AI agent performed it.", "example": "1001"}, {"name": "details", "dataType": "text", "required": false, "multiple": false, "description": "What changed, including old and new values where that applies.", "example": "Version 2 saved. material: Steel to Stainless steel 304."}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'Definition', 'Definition', 'A rule that describes the data itself. It is what lets people and AI agents interpret everything else.', '0.1.0', 'Object', true, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Definition', 'name', 1, NULL, 'Unique machine-readable name. Names from outside the standard start with a prefix.',
    'string', true, false, NULL, NULL, '"ex:MechanicalPart"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Definition', 'label', 2, NULL, 'The name shown to people.',
    'string', true, false, NULL, NULL, '"Mechanical Part"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Definition', 'description', 3, NULL, 'Plain-language meaning. It cannot be empty.',
    'text', true, false, NULL, NULL, '"A part made to a mechanical drawing."'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('Definition', 'definitionVersion', 4, NULL, 'Version of this definition. It goes up with every change.',
    'string', true, false, NULL, NULL, '"1.0"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('Definition', '0.1.0', '{"name": "Definition", "label": "Definition", "inheritsFrom": "Object", "abstract": true, "definitionVersion": "0.1.0", "description": "A rule that describes the data itself. It is what lets people and AI agents interpret everything else.", "attributes": [{"name": "name", "dataType": "string", "required": true, "multiple": false, "description": "Unique machine-readable name. Names from outside the standard start with a prefix.", "example": "ex:MechanicalPart"}, {"name": "label", "dataType": "string", "required": true, "multiple": false, "description": "The name shown to people.", "example": "Mechanical Part"}, {"name": "description", "dataType": "text", "required": true, "multiple": false, "description": "Plain-language meaning. It cannot be empty.", "example": "A part made to a mechanical drawing."}, {"name": "definitionVersion", "dataType": "string", "required": true, "multiple": false, "description": "Version of this definition. It goes up with every change.", "example": "1.0"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'TypeDefinition', 'Type Definition', 'Describes one object or relationship type.', '0.1.0', 'Definition', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('TypeDefinition', 'inheritsFrom', 1, NULL, 'Name of the parent type. Empty only for Object.',
    'string', false, false, NULL, NULL, '"Part"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('TypeDefinition', 'abstract', 2, NULL, 'Whether the type exists only for others to inherit from.',
    'boolean', true, false, NULL, NULL, 'false'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('TypeDefinition', 'attributes', 3, NULL, 'The attributes this type adds to those it inherits.',
    'reference:AttributeDefinition', false, true, NULL, NULL, NULL);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('TypeDefinition', 'allowedDatasets', 4, NULL, 'For a revision type: which Dataset types it accepts, through which relationship, and how many. Without it, any Dataset is accepted.',
    'datasetRules', false, true, NULL, NULL, NULL);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('TypeDefinition', 'sourceType', 5, NULL, 'For a relationship type: the type it starts from.',
    'string', false, false, NULL, NULL, '"PartRevision"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('TypeDefinition', 'targetType', 6, NULL, 'For a relationship type: the type it points to.',
    'string', false, false, NULL, NULL, '"Dataset"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('TypeDefinition', 'targetsPerSource', 7, NULL, 'For a relationship type: how many targets one source can have.',
    'string', false, false, NULL, NULL, '"0..*"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('TypeDefinition', 'sourcesPerTarget', 8, NULL, 'For a relationship type: how many sources one target can have.',
    'string', false, false, NULL, NULL, '"1"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('TypeDefinition', '0.1.0', '{"name": "TypeDefinition", "label": "Type Definition", "inheritsFrom": "Definition", "abstract": false, "definitionVersion": "0.1.0", "description": "Describes one object or relationship type.", "attributes": [{"name": "inheritsFrom", "dataType": "string", "required": false, "multiple": false, "description": "Name of the parent type. Empty only for Object.", "example": "Part"}, {"name": "abstract", "dataType": "boolean", "required": true, "multiple": false, "description": "Whether the type exists only for others to inherit from.", "example": false}, {"name": "attributes", "dataType": "reference:AttributeDefinition", "required": false, "multiple": true, "description": "The attributes this type adds to those it inherits."}, {"name": "allowedDatasets", "dataType": "datasetRules", "required": false, "multiple": true, "description": "For a revision type: which Dataset types it accepts, through which relationship, and how many. Without it, any Dataset is accepted."}, {"name": "sourceType", "dataType": "string", "required": false, "multiple": false, "description": "For a relationship type: the type it starts from.", "example": "PartRevision"}, {"name": "targetType", "dataType": "string", "required": false, "multiple": false, "description": "For a relationship type: the type it points to.", "example": "Dataset"}, {"name": "targetsPerSource", "dataType": "string", "required": false, "multiple": false, "description": "For a relationship type: how many targets one source can have.", "example": "0..*"}, {"name": "sourcesPerTarget", "dataType": "string", "required": false, "multiple": false, "description": "For a relationship type: how many sources one target can have.", "example": "1"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'AttributeDefinition', 'Attribute Definition', 'Describes one attribute of a type. In JSON, it is written inside its Type Definition.', '0.1.0', 'Definition', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AttributeDefinition', 'dataType', 1, NULL, 'The kind of value. Section 4.1 lists the choices.',
    'string', true, false, NULL, NULL, '"decimal"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AttributeDefinition', 'required', 2, NULL, 'Whether a value must be present.',
    'boolean', true, false, NULL, NULL, 'false'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AttributeDefinition', 'multiple', 3, NULL, 'Whether the attribute holds a list of values.',
    'boolean', true, false, NULL, NULL, 'false'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AttributeDefinition', 'unit', 4, NULL, 'Unit of a numeric value. Required when the number has a unit.',
    'string', false, false, NULL, NULL, '"kg"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AttributeDefinition', 'allowedValues', 5, NULL, 'The permitted values, when they are limited.',
    'string', false, true, NULL, NULL, '["source", "derived"]'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('AttributeDefinition', 'example', 6, NULL, 'A realistic sample value. Recommended.',
    'any', false, false, NULL, NULL, '0.018'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('AttributeDefinition', '0.1.0', '{"name": "AttributeDefinition", "label": "Attribute Definition", "inheritsFrom": "Definition", "abstract": false, "definitionVersion": "0.1.0", "description": "Describes one attribute of a type. In JSON, it is written inside its Type Definition.", "attributes": [{"name": "dataType", "dataType": "string", "required": true, "multiple": false, "description": "The kind of value. Section 4.1 lists the choices.", "example": "decimal"}, {"name": "required", "dataType": "boolean", "required": true, "multiple": false, "description": "Whether a value must be present.", "example": false}, {"name": "multiple", "dataType": "boolean", "required": true, "multiple": false, "description": "Whether the attribute holds a list of values.", "example": false}, {"name": "unit", "dataType": "string", "required": false, "multiple": false, "description": "Unit of a numeric value. Required when the number has a unit.", "example": "kg"}, {"name": "allowedValues", "dataType": "string", "required": false, "multiple": true, "description": "The permitted values, when they are limited.", "example": ["source", "derived"]}, {"name": "example", "dataType": "any", "required": false, "multiple": false, "description": "A realistic sample value. Recommended.", "example": 0.018}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'DatasetType', 'Dataset Type', 'Describes one kind of Dataset, such as a CAD part model or a PDF.', '0.1.0', 'Definition', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('DatasetType', 'application', 1, NULL, 'The application that opens these files. The organization chooses it.',
    'string', true, false, NULL, NULL, '"ExampleCAD"'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('DatasetType', 'fileExtensions', 2, NULL, 'The file extensions this type accepts.',
    'string', true, true, NULL, NULL, '[".xprt"]'::jsonb);

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('DatasetType', 'defaultRole', 3, NULL, 'The role a new Dataset of this type receives unless the user chooses otherwise.',
    'string', true, false, NULL, '{source,derived}'::text[], '"source"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('DatasetType', '0.1.0', '{"name": "DatasetType", "label": "Dataset Type", "inheritsFrom": "Definition", "abstract": false, "definitionVersion": "0.1.0", "description": "Describes one kind of Dataset, such as a CAD part model or a PDF.", "attributes": [{"name": "application", "dataType": "string", "required": true, "multiple": false, "description": "The application that opens these files. The organization chooses it.", "example": "ExampleCAD"}, {"name": "fileExtensions", "dataType": "string", "required": true, "multiple": true, "description": "The file extensions this type accepts.", "example": [".xprt"]}, {"name": "defaultRole", "dataType": "string", "required": true, "multiple": false, "description": "The role a new Dataset of this type receives unless the user chooses otherwise.", "allowedValues": ["source", "derived"], "example": "source"}]}'::jsonb);

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('TypeDefinition', 'TypeDefinition', '0.1.0', '1') RETURNING id
)
INSERT INTO plm."type_definition" (id, "name", "label", "description", "definition_version", "inherits_from", "abstract", "source_type", "target_type", "targets_per_source", "sources_per_target")
SELECT o.id, 'LifecycleState', 'Lifecycle State', 'A state an Item Revision can be in. The organization names it, and its category gives it a standard meaning.', '0.1.0', 'Definition', false, NULL, NULL, NULL, NULL FROM o;

INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,
    required, multiple, unit, allowed_values, example)
VALUES ('LifecycleState', 'category', 1, NULL, 'The standard meaning of the state.',
    'string', true, false, NULL, '{Working,Released,Obsolete}'::text[], '"Working"'::jsonb);

INSERT INTO plm.type_definition_version (type_name, definition_version, definition)
VALUES ('LifecycleState', '0.1.0', '{"name": "LifecycleState", "label": "Lifecycle State", "inheritsFrom": "Definition", "abstract": false, "definitionVersion": "0.1.0", "description": "A state an Item Revision can be in. The organization names it, and its category gives it a standard meaning.", "attributes": [{"name": "category", "dataType": "string", "required": true, "multiple": false, "description": "The standard meaning of the state.", "allowedValues": ["Working", "Released", "Obsolete"], "example": "Working"}]}'::jsonb);

INSERT INTO plm.item_family (item_type, revision_type, metadata_set_type, view_name)
VALUES ('Part', 'PartRevision', 'PartMetadataSet', 'part');

CREATE VIEW "plm_types"."part" AS
SELECT d.number, d.name, d.item_type, d.revision, d.revision_sequence, d.state, d.state_category, d.released_at, d.is_latest_released, d.is_latest, m.metadata_version, d.item_id, d.revision_id,
       (m.values ->> 'description')::text AS "description",
       (m.values ->> 'defaultUnit')::text AS "default_unit"
FROM plm.revision_detail d
JOIN plm.revision_metadata m ON m.revision_id = d.revision_id
WHERE d.item_type IN (SELECT plm.subtypes('Part'));

COMMENT ON VIEW "plm_types"."part" IS 'One row per revision. A physical or logical thing that a product is built from. An assembly is a Part whose revision has a BOM.';

COMMENT ON COLUMN "plm_types"."part"."description" IS 'What the item is and what it is for, in plain language. Recommended for every item.';

COMMENT ON COLUMN "plm_types"."part"."default_unit" IS 'The unit in which the part is normally counted or measured. Applications offer it when a BOM line is added.';

INSERT INTO plm.item_family (item_type, revision_type, metadata_set_type, view_name)
VALUES ('Document', 'DocumentRevision', 'DocumentMetadataSet', 'document');

CREATE VIEW "plm_types"."document" AS
SELECT d.number, d.name, d.item_type, d.revision, d.revision_sequence, d.state, d.state_category, d.released_at, d.is_latest_released, d.is_latest, m.metadata_version, d.item_id, d.revision_id,
       (m.values ->> 'description')::text AS "description"
FROM plm.revision_detail d
JOIN plm.revision_metadata m ON m.revision_id = d.revision_id
WHERE d.item_type IN (SELECT plm.subtypes('Document'));

COMMENT ON VIEW "plm_types"."document" IS 'One row per revision. A managed document with its own number and revisions, such as a test procedure that applies to many parts.';

COMMENT ON COLUMN "plm_types"."document"."description" IS 'What the item is and what it is for, in plain language. Recommended for every item.';

WITH o AS (
    INSERT INTO plm.object (type, core_type, type_version, created_by)
    VALUES ('AuditEvent', 'AuditEvent', '0.1.0', '1') RETURNING id
)
INSERT INTO plm.audit_event (id, action, subject, details)
SELECT o.id, 'create', '1', 'Set up the database, its first user, and the standard types.' FROM o;

SET CONSTRAINTS ALL IMMEDIATE;

COMMENT ON TABLE "plm"."object" IS 'The root of every type. It gives each object its identity and records who created it and when.';

COMMENT ON COLUMN "plm"."object"."id" IS 'Permanent identifier, assigned by the system. It carries no meaning.';

COMMENT ON COLUMN "plm"."object"."type" IS 'Name of the object''s type. It never changes after creation.';

COMMENT ON COLUMN "plm"."object"."type_version" IS 'Version of the type definition that applied when the object was created.';

COMMENT ON COLUMN "plm"."object"."created_by" IS 'The user or AI agent that created the object.';

COMMENT ON COLUMN "plm"."object"."created_at" IS 'When the object was created, in RFC 3339 form with a time zone.';

COMMENT ON TABLE "plm"."item" IS 'Something the organization manages and identifies by number, such as a part or a document. It holds what stays the same across all of its revisions.';

COMMENT ON COLUMN "plm"."item"."number" IS 'The human-readable part or document number, unique across all Items in the organization.';

COMMENT ON COLUMN "plm"."item"."name" IS 'Short name that people use to recognize the Item.';

COMMENT ON TABLE "plm"."item_revision" IS 'One formal issue of an Item, such as revision A or B. It is what gets released.';

COMMENT ON COLUMN "plm"."item_revision"."item_id" IS 'The Item this revision belongs to.';

COMMENT ON COLUMN "plm"."item_revision"."revision_label" IS 'The label people see. Each organization chooses its own scheme.';

COMMENT ON COLUMN "plm"."item_revision"."revision_sequence" IS 'Position in the revision order: 1, 2, 3. Rules use this number and never the label.';

COMMENT ON COLUMN "plm"."item_revision"."lifecycle_state_id" IS 'The current state. It is the only attribute that can change after release.';

COMMENT ON COLUMN "plm"."item_revision"."released_by" IS 'Who released the revision. Required once it is released.';

COMMENT ON COLUMN "plm"."item_revision"."released_at" IS 'When the revision was released. Required once it is released.';

COMMENT ON COLUMN "plm"."item_revision"."created_from" IS 'The revision whose content was copied to start this one, by a new revision or a save-as. Empty for new work.';

COMMENT ON TABLE "plm"."versioned_object" IS 'Content that gains a new version each time it is saved. It is the lasting object, and its Versions hold the content.';

COMMENT ON COLUMN "plm"."versioned_object"."checked_out_by" IS 'Who has reserved the object for editing. Empty when it is checked in.';

COMMENT ON COLUMN "plm"."versioned_object"."checked_out_at" IS 'When it was checked out. Empty when it is checked in.';

COMMENT ON COLUMN "plm"."versioned_object"."copied_from_version" IS 'The exact version this object was copied from, when a new revision or a save-as created it.';

COMMENT ON TABLE "plm"."dataset" IS 'A managed set of files, such as a CAD model or a drawing. Its files are versioned together as a unit.';

COMMENT ON COLUMN "plm"."dataset"."name" IS 'Short name that says what the files are.';

COMMENT ON COLUMN "plm"."dataset"."dataset_type_id" IS 'The kind of file, which also identifies the application that opens it.';

COMMENT ON COLUMN "plm"."dataset"."role" IS 'Source files are edited directly. Derived files are generated from a source, such as a PDF made from a drawing.';

COMMENT ON TABLE "plm"."version" IS 'The content of a Versioned Object as it was at one save. It is never edited.';

COMMENT ON COLUMN "plm"."version"."versioned_object_id" IS 'The object this version belongs to.';

COMMENT ON COLUMN "plm"."version"."version_number" IS '1 for the first save, then one higher for each later save.';

COMMENT ON COLUMN "plm"."version"."comment" IS 'Why the change was made.';

COMMENT ON TABLE "plm"."metadata_set_version" IS 'The attribute values of a Metadata Set at one save.';

COMMENT ON COLUMN "plm"."metadata_set_version"."values_type_version" IS 'Version of the Metadata Set''s type definition that these values follow.';

COMMENT ON COLUMN "plm"."metadata_set_version"."values" IS 'One value for each attribute that has one, using the attribute names from the Metadata Set type.';

COMMENT ON TABLE "plm"."dataset_version" IS 'The files of a Dataset at one save.';

COMMENT ON COLUMN "plm"."dataset_version"."application_version" IS 'The version of the application that saved the files. Recommended for CAD and code.';

COMMENT ON TABLE "plm"."bom_version" IS 'The BOM as it was at one save. Its content is the set of BOM Lines that start from it.';

COMMENT ON TABLE "plm"."file" IS 'One stored file. Its content never changes.';

COMMENT ON COLUMN "plm"."file"."file_name" IS 'The file name with its extension.';

COMMENT ON COLUMN "plm"."file"."size_bytes" IS 'Size of the file in bytes.';

COMMENT ON COLUMN "plm"."file"."checksum" IS 'SHA-256 fingerprint of the content, in lowercase hexadecimal. It shows whether a file has been altered.';

COMMENT ON TABLE "plm"."relationship" IS 'A typed link from one object, the source, to another, the target.';

COMMENT ON COLUMN "plm"."relationship"."source_id" IS 'The object the link starts from. The link belongs to this object.';

COMMENT ON COLUMN "plm"."relationship"."target_id" IS 'The object the link points to.';

COMMENT ON COLUMN "plm"."relationship"."values" IS 'Values of any attributes that a derived relationship type adds.';

COMMENT ON TABLE "plm"."bom_line" IS 'States that an assembly uses a quantity of a child Part.';

COMMENT ON COLUMN "plm"."bom_line"."line_key" IS 'Identifies the same line across BOM versions and revisions, so that two BOMs can be compared.';

COMMENT ON COLUMN "plm"."bom_line"."find_number" IS 'The item number shown on the drawing and in the parts list.';

COMMENT ON COLUMN "plm"."bom_line"."quantity" IS 'How many or how much of the child is used. Greater than zero.';

COMMENT ON COLUMN "plm"."bom_line"."unit" IS 'The unit of the quantity.';

COMMENT ON TABLE "plm"."dataset_reference" IS 'States that the files in one Dataset Version depend on the files in another.';

COMMENT ON COLUMN "plm"."dataset_reference"."purpose" IS 'Why the link exists. An assembly model uses a part model, a drawing documents a model, and a PDF is generated from a drawing.';

COMMENT ON TABLE "plm"."release_record" IS 'The exact content that was released for one Item Revision.';

COMMENT ON COLUMN "plm"."release_record"."item_revision_id" IS 'The revision that was released.';

COMMENT ON COLUMN "plm"."release_record"."metadata_set_version_id" IS 'The released version of the Metadata Set.';

COMMENT ON COLUMN "plm"."release_record"."bom_version_id" IS 'The released version of the BOM. Required when the revision has a BOM.';

COMMENT ON TABLE "plm"."baseline" IS 'A permanent record of an assembly at a point in time.';

COMMENT ON COLUMN "plm"."baseline"."name" IS 'Name that says what the Baseline is for.';

COMMENT ON COLUMN "plm"."baseline"."description" IS 'Why the Baseline was made.';

COMMENT ON COLUMN "plm"."baseline"."item_revision_id" IS 'The top-level revision the Baseline describes.';

COMMENT ON COLUMN "plm"."baseline"."selection_rule" IS 'The rule that selected each child revision.';

COMMENT ON TABLE "plm"."baseline_entry" IS 'One position in the structure that a Baseline records.';

COMMENT ON COLUMN "plm"."baseline_entry"."baseline_id" IS 'The Baseline this entry belongs to.';

COMMENT ON COLUMN "plm"."baseline_entry"."parent_entry_id" IS 'The entry one level up. Empty only for the top-level entry.';

COMMENT ON COLUMN "plm"."baseline_entry"."bom_line_id" IS 'The BOM line this entry records. Empty only for the top-level entry.';

COMMENT ON COLUMN "plm"."baseline_entry"."item_revision_id" IS 'The exact revision used at this position.';

COMMENT ON COLUMN "plm"."baseline_entry"."metadata_set_version_id" IS 'Exact Metadata Set version. Required when the revision was not released.';

COMMENT ON COLUMN "plm"."baseline_entry"."bom_version_id" IS 'Exact BOM version. Required when the revision was not released and has a BOM.';

COMMENT ON TABLE "plm"."actor" IS 'Whoever performs an action: a person or an AI agent.';

COMMENT ON COLUMN "plm"."actor"."name" IS 'Display name.';

COMMENT ON COLUMN "plm"."actor"."active" IS 'Whether the actor can still perform actions. Actors are deactivated and never deleted, so that history stays readable.';

COMMENT ON TABLE "plm"."app_user" IS 'A person who uses the system.';

COMMENT ON COLUMN "plm"."app_user"."login_name" IS 'The name the person signs in with, unique within the organization.';

COMMENT ON TABLE "plm"."ai_agent" IS 'A software agent that acts in the system.';

COMMENT ON COLUMN "plm"."ai_agent"."responsible_user_id" IS 'The person accountable for what the agent does.';

COMMENT ON COLUMN "plm"."ai_agent"."software_version" IS 'The agent software or model and its version, as known to the organization.';

COMMENT ON TABLE "plm"."user_group" IS 'A named set of users, such as a department or a project team.';

COMMENT ON COLUMN "plm"."user_group"."name" IS 'Name of the group, unique within the organization.';

COMMENT ON COLUMN "plm"."user_group"."description" IS 'What the group is for.';

COMMENT ON TABLE "plm"."audit_event" IS 'A permanent record of one action. The inherited createdBy and createdAt say who performed it and when.';

COMMENT ON COLUMN "plm"."audit_event"."action" IS 'What was done.';

COMMENT ON COLUMN "plm"."audit_event"."subject" IS 'ID of the object that was acted on. The object may since have been deleted.';

COMMENT ON COLUMN "plm"."audit_event"."responsible_user_id" IS 'The person accountable for the action. Required when an AI agent performed it.';

COMMENT ON COLUMN "plm"."audit_event"."details" IS 'What changed, including old and new values where that applies.';

COMMENT ON TABLE "plm"."dataset_type" IS 'Describes one kind of Dataset, such as a CAD part model or a PDF.';

COMMENT ON COLUMN "plm"."dataset_type"."name" IS 'Unique machine-readable name. Names from outside the standard start with a prefix.';

COMMENT ON COLUMN "plm"."dataset_type"."label" IS 'The name shown to people.';

COMMENT ON COLUMN "plm"."dataset_type"."description" IS 'Plain-language meaning. It cannot be empty.';

COMMENT ON COLUMN "plm"."dataset_type"."definition_version" IS 'Version of this definition. It goes up with every change.';

COMMENT ON COLUMN "plm"."dataset_type"."application" IS 'The application that opens these files. The organization chooses it.';

COMMENT ON COLUMN "plm"."dataset_type"."file_extensions" IS 'The file extensions this type accepts.';

COMMENT ON COLUMN "plm"."dataset_type"."default_role" IS 'The role a new Dataset of this type receives unless the user chooses otherwise.';

COMMENT ON TABLE "plm"."lifecycle_state" IS 'A state an Item Revision can be in. The organization names it, and its category gives it a standard meaning.';

COMMENT ON COLUMN "plm"."lifecycle_state"."name" IS 'Unique machine-readable name. Names from outside the standard start with a prefix.';

COMMENT ON COLUMN "plm"."lifecycle_state"."label" IS 'The name shown to people.';

COMMENT ON COLUMN "plm"."lifecycle_state"."description" IS 'Plain-language meaning. It cannot be empty.';

COMMENT ON COLUMN "plm"."lifecycle_state"."definition_version" IS 'Version of this definition. It goes up with every change.';

COMMENT ON COLUMN "plm"."lifecycle_state"."category" IS 'The standard meaning of the state.';
