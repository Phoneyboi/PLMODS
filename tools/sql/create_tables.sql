-- PLMODS 0.1.0: example SQLite tables for the PLM Open Data Standard.
--
-- This is one way to store the data. The standard does not require it.
-- Run it on a new database file, then run core_definitions.sql:
--
--   sqlite3 -bail plm.db ".read create_tables.sql" ".read core_definitions.sql"
--
-- How it is laid out
--   * Every object has one row in the object table, which holds the five
--     attributes that all objects share. Its other attributes are in the table
--     for its core type, under the same id. A Part, for example, is one row in
--     object and one row in item.
--   * A new Item type does not need a new table. It is added as rows in
--     type_definition and attribute_definition, and its custom values are kept
--     in metadata_set_version.attribute_values.
--   * Each Item type has a view whose name starts with type_, with a normal
--     column for each attribute. Read from those views, not from the JSON.
--   * Dates and times are text in UTC, such as 2026-10-05T14:30:00Z.
--
-- SQLite checks references between tables only when each connection asks for it.
-- Run this first whenever you change data from another program:

PRAGMA foreign_keys = ON;

BEGIN;

-- One row that the tools use. last_id is the newest ID that was given out.
-- importing is 1 only while an import loads finished history, which includes
-- released revisions. It turns off the checks that only make sense for new work.
CREATE TABLE tool_state (
    only_row   integer PRIMARY KEY CHECK (only_row = 1),
    last_id    integer NOT NULL,
    importing  integer NOT NULL CHECK (importing IN (0, 1))
) STRICT;
INSERT INTO tool_state VALUES (1, 0, 0);

-- ---------------------------------------------------------------- objects

CREATE TABLE object (
    id            text PRIMARY KEY NOT NULL,
    type          text NOT NULL REFERENCES type_definition (name) DEFERRABLE,
    core_type     text NOT NULL REFERENCES type_definition (name) DEFERRABLE,
    type_version  text NOT NULL,
    created_by    text NOT NULL REFERENCES actor DEFERRABLE,
    created_at    text NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now'))
) STRICT;
CREATE INDEX object_type ON object (type);

-- ------------------------------------------------------- people and history

CREATE TABLE actor (
    id      text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    name    text NOT NULL,
    active  integer NOT NULL DEFAULT 1 CHECK (active IN (0, 1))
) STRICT;
CREATE TABLE app_user (
    id          text PRIMARY KEY NOT NULL REFERENCES actor DEFERRABLE,
    login_name  text NOT NULL UNIQUE
) STRICT;
CREATE TABLE ai_agent (
    id                   text PRIMARY KEY NOT NULL REFERENCES actor DEFERRABLE,
    responsible_user_id  text NOT NULL REFERENCES app_user DEFERRABLE,
    software_version     text NOT NULL
) STRICT;

CREATE TABLE user_group (
    id           text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    name         text NOT NULL UNIQUE,
    description  text NOT NULL
) STRICT;
CREATE TABLE user_group_member (
    group_id  text NOT NULL REFERENCES user_group DEFERRABLE,
    user_id   text NOT NULL REFERENCES app_user DEFERRABLE,
    position  integer NOT NULL,
    PRIMARY KEY (group_id, user_id)
) STRICT;
CREATE TABLE audit_event (
    id                   text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    action               text NOT NULL CHECK (action IN (
                             'create', 'change', 'checkOut', 'save', 'checkIn', 'revise', 'saveAs',
                             'stateChange', 'release', 'baseline', 'link', 'unlink', 'delete')),
    subject              text NOT NULL,  -- no foreign key: the object may have been deleted since
    responsible_user_id  text REFERENCES app_user DEFERRABLE,
    details              text
) STRICT;
CREATE INDEX audit_event_subject ON audit_event (subject);

-- ------------------------------------------------------------- definitions

-- The current definition of every type, both the standard's and your own.
CREATE TABLE type_definition (
    id                  text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    name                text NOT NULL UNIQUE,
    label               text NOT NULL,
    description         text NOT NULL CHECK (trim(description) <> ''),
    definition_version  text NOT NULL,
    inherits_from       text REFERENCES type_definition (name) DEFERRABLE,
    abstract            integer NOT NULL CHECK (abstract IN (0, 1)),
    source_type         text REFERENCES type_definition (name) DEFERRABLE,
    target_type         text REFERENCES type_definition (name) DEFERRABLE,
    targets_per_source  text,
    sources_per_target  text,
    CHECK (inherits_from IS NOT NULL OR name = 'Object')
) STRICT;

-- The attributes each type adds. Inherited attributes are listed on the parent.
CREATE TABLE attribute_definition (
    type_name       text NOT NULL REFERENCES type_definition (name) DEFERRABLE,
    name            text NOT NULL,
    position        integer NOT NULL,
    label           text,
    description     text NOT NULL CHECK (trim(description) <> ''),
    data_type       text NOT NULL,
    required        integer NOT NULL CHECK (required IN (0, 1)),
    multiple        integer NOT NULL CHECK (multiple IN (0, 1)),
    unit            text,
    allowed_values  text CHECK (json_valid(allowed_values)),  -- a JSON list
    example         text CHECK (json_valid(example)),
    PRIMARY KEY (type_name, name)
) STRICT;

-- Every version of every definition, in the standard's JSON form. Saved values
-- name the version they follow, so earlier versions must stay readable.
CREATE TABLE type_definition_version (
    type_name           text NOT NULL REFERENCES type_definition (name) DEFERRABLE,
    definition_version  text NOT NULL,
    definition          text NOT NULL CHECK (json_valid(definition)),
    recorded_at         text NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
    PRIMARY KEY (type_name, definition_version)
) STRICT;

-- Which Revision and Metadata Set types belong to each Item type.
CREATE TABLE item_family (
    item_type          text PRIMARY KEY NOT NULL REFERENCES type_definition (name) DEFERRABLE,
    revision_type      text NOT NULL UNIQUE REFERENCES type_definition (name) DEFERRABLE,
    metadata_set_type  text NOT NULL UNIQUE REFERENCES type_definition (name) DEFERRABLE,
    view_name          text NOT NULL UNIQUE
) STRICT;

CREATE TABLE dataset_type (
    id                  text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    name                text NOT NULL UNIQUE,
    label               text NOT NULL,
    description         text NOT NULL CHECK (trim(description) <> ''),
    definition_version  text NOT NULL,
    application         text NOT NULL,
    file_extensions     text NOT NULL CHECK (json_array_length(file_extensions) > 0),  -- a JSON list
    default_role        text NOT NULL CHECK (default_role IN ('source', 'derived'))
) STRICT;

-- Which Datasets a Revision type accepts. A type with no rows accepts any.
CREATE TABLE allowed_dataset (
    revision_type      text NOT NULL REFERENCES type_definition (name) DEFERRABLE,
    dataset_type       text NOT NULL REFERENCES dataset_type (name) DEFERRABLE,
    relationship_type  text NOT NULL REFERENCES type_definition (name) DEFERRABLE,
    count              text NOT NULL,
    position           integer NOT NULL,
    PRIMARY KEY (revision_type, dataset_type, relationship_type)
) STRICT;

CREATE TABLE lifecycle_state (
    id                  text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    name                text NOT NULL UNIQUE,
    label               text NOT NULL,
    description         text NOT NULL CHECK (trim(description) <> ''),
    definition_version  text NOT NULL,
    category            text NOT NULL CHECK (category IN ('Working', 'Released', 'Obsolete'))
) STRICT;

-- ------------------------------------------------------ items and revisions

CREATE TABLE item (
    id      text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    number  text NOT NULL UNIQUE,
    name    text NOT NULL
) STRICT;
CREATE TABLE item_revision (
    id                  text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    item_id             text NOT NULL REFERENCES item DEFERRABLE,
    revision_label      text NOT NULL,
    revision_sequence   integer NOT NULL CHECK (revision_sequence > 0),
    lifecycle_state_id  text NOT NULL REFERENCES lifecycle_state DEFERRABLE,
    released_by         text REFERENCES actor DEFERRABLE,
    released_at         text,
    created_from        text REFERENCES item_revision DEFERRABLE,
    UNIQUE (item_id, revision_label),
    UNIQUE (item_id, revision_sequence),
    CHECK ((released_by IS NULL) = (released_at IS NULL))
) STRICT;

-- ------------------------------------------------------- versioned content

-- Metadata Sets, Datasets, and BOMs. object.type says which one it is.
CREATE TABLE versioned_object (
    id                   text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    checked_out_by       text REFERENCES actor DEFERRABLE,
    checked_out_at       text,
    copied_from_version  text REFERENCES version DEFERRABLE,
    CHECK ((checked_out_by IS NULL) = (checked_out_at IS NULL))
) STRICT;
CREATE TABLE dataset (
    id               text PRIMARY KEY NOT NULL REFERENCES versioned_object DEFERRABLE,
    name             text NOT NULL,
    dataset_type_id  text NOT NULL REFERENCES dataset_type DEFERRABLE,
    role             text NOT NULL CHECK (role IN ('source', 'derived'))
) STRICT;
CREATE TABLE version (
    id                   text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    versioned_object_id  text NOT NULL REFERENCES versioned_object DEFERRABLE,
    version_number       integer NOT NULL CHECK (version_number > 0),
    comment              text,
    UNIQUE (versioned_object_id, version_number)
) STRICT;

CREATE TABLE metadata_set_version (
    id                   text PRIMARY KEY NOT NULL REFERENCES version DEFERRABLE,
    values_type_version  text NOT NULL,
    attribute_values     text NOT NULL CHECK (json_type(attribute_values) = 'object')
) STRICT;

CREATE TABLE dataset_version (
    id                   text PRIMARY KEY NOT NULL REFERENCES version DEFERRABLE,
    application_version  text
) STRICT;
CREATE TABLE bom_version (
    id  text PRIMARY KEY NOT NULL REFERENCES version DEFERRABLE
) STRICT;

-- Describes each file. The content itself is stored outside these tables,
-- for example in a folder where each file is named by its checksum.
CREATE TABLE file (
    id          text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    file_name   text NOT NULL,
    size_bytes  integer NOT NULL CHECK (size_bytes >= 0),
    checksum    text NOT NULL CHECK (length(checksum) = 64 AND checksum NOT GLOB '*[^0-9a-f]*')
) STRICT;
CREATE INDEX file_checksum ON file (checksum);
CREATE TABLE dataset_version_file (
    dataset_version_id  text NOT NULL REFERENCES dataset_version DEFERRABLE,
    file_id             text NOT NULL REFERENCES file DEFERRABLE,
    position            integer NOT NULL,
    PRIMARY KEY (dataset_version_id, file_id)
) STRICT;

-- ----------------------------------------------------------- relationships

CREATE TABLE relationship (
    id                text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    source_id         text NOT NULL REFERENCES object DEFERRABLE,
    target_id         text NOT NULL REFERENCES object DEFERRABLE,
    attribute_values  text CHECK (json_type(attribute_values) = 'object')
) STRICT;
CREATE INDEX relationship_source_id ON relationship (source_id);
CREATE INDEX relationship_target_id ON relationship (target_id);

CREATE TABLE bom_line (
    id              text PRIMARY KEY NOT NULL REFERENCES relationship DEFERRABLE,
    bom_version_id  text NOT NULL REFERENCES bom_version DEFERRABLE,  -- same as relationship.source_id
    child_item_id   text NOT NULL REFERENCES item DEFERRABLE,         -- same as relationship.target_id
    line_key        text NOT NULL,
    find_number     text NOT NULL,
    quantity        real NOT NULL CHECK (quantity > 0),
    unit            text NOT NULL,
    UNIQUE (bom_version_id, line_key),
    UNIQUE (bom_version_id, find_number)
) STRICT;
CREATE INDEX bom_line_child_item_id ON bom_line (child_item_id);

CREATE TABLE dataset_reference (
    id       text PRIMARY KEY NOT NULL REFERENCES relationship DEFERRABLE,
    purpose  text NOT NULL CHECK (purpose IN ('uses', 'documents', 'generatedFrom'))
) STRICT;

-- --------------------------------------------------- release and baselines

CREATE TABLE release_record (
    id                       text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    item_revision_id         text NOT NULL UNIQUE REFERENCES item_revision DEFERRABLE,
    metadata_set_version_id  text NOT NULL REFERENCES metadata_set_version DEFERRABLE,
    bom_version_id           text REFERENCES bom_version DEFERRABLE
) STRICT;
CREATE TABLE release_record_dataset_version (
    release_record_id   text NOT NULL REFERENCES release_record DEFERRABLE,
    dataset_version_id  text NOT NULL REFERENCES dataset_version DEFERRABLE,
    position            integer NOT NULL,
    PRIMARY KEY (release_record_id, dataset_version_id)
) STRICT;
CREATE TABLE baseline (
    id                text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    name              text NOT NULL,
    description       text,
    item_revision_id  text NOT NULL REFERENCES item_revision DEFERRABLE,
    selection_rule    text NOT NULL CHECK (selection_rule IN ('latestReleased', 'latest'))
) STRICT;
CREATE TABLE baseline_entry (
    id                       text PRIMARY KEY NOT NULL REFERENCES object DEFERRABLE,
    baseline_id              text NOT NULL REFERENCES baseline DEFERRABLE,
    parent_entry_id          text REFERENCES baseline_entry DEFERRABLE,
    bom_line_id              text REFERENCES bom_line DEFERRABLE,
    item_revision_id         text NOT NULL REFERENCES item_revision DEFERRABLE,
    metadata_set_version_id  text REFERENCES metadata_set_version DEFERRABLE,
    bom_version_id           text REFERENCES bom_version DEFERRABLE,
    CHECK ((parent_entry_id IS NULL) = (bom_line_id IS NULL))
) STRICT;
CREATE INDEX baseline_entry_baseline_id ON baseline_entry (baseline_id);
CREATE TABLE baseline_entry_dataset_version (
    baseline_entry_id   text NOT NULL REFERENCES baseline_entry DEFERRABLE,
    dataset_version_id  text NOT NULL REFERENCES dataset_version DEFERRABLE,
    position            integer NOT NULL,
    PRIMARY KEY (baseline_entry_id, dataset_version_id)
) STRICT;

-- ------------------------------------------------------------------- views

-- Every type, paired with itself and with each type derived from it.
CREATE VIEW subtype AS
WITH RECURSIVE t (ancestor, name) AS (
    SELECT name, name FROM type_definition
    UNION ALL
    SELECT t.ancestor, d.name FROM type_definition d JOIN t ON d.inherits_from = t.name
)
SELECT ancestor, name FROM t;

-- One row per revision, with its item and its state. The last two columns
-- answer the two selection rules in section 5.7 of the standard.
CREATE VIEW revision_detail AS
SELECT i.id AS item_id, i.number, i.name, o.type AS item_type,
       r.id AS revision_id, r.revision_label AS revision, r.revision_sequence,
       s.label AS state, s.category AS state_category, r.released_by, r.released_at,
       s.category = 'Released' AND r.revision_sequence = (
           SELECT max(r2.revision_sequence)
           FROM item_revision r2 JOIN lifecycle_state s2 ON s2.id = r2.lifecycle_state_id
           WHERE r2.item_id = r.item_id AND s2.category = 'Released') AS is_latest_released,
       s.category <> 'Obsolete' AND r.revision_sequence = (
           SELECT max(r2.revision_sequence)
           FROM item_revision r2 JOIN lifecycle_state s2 ON s2.id = r2.lifecycle_state_id
           WHERE r2.item_id = r.item_id AND s2.category <> 'Obsolete') AS is_latest
FROM item_revision r
JOIN item i ON i.id = r.item_id
JOIN object o ON o.id = i.id
JOIN lifecycle_state s ON s.id = r.lifecycle_state_id;

-- The newest version of each Metadata Set, Dataset, and BOM, with its revision.
CREATE VIEW current_content AS
SELECT r.source_id AS revision_id, link.type AS relationship_type, link.core_type AS link_core_type,
       r.target_id AS versioned_object_id, v.id AS version_id, v.version_number
FROM relationship r
JOIN object link ON link.id = r.id AND link.core_type IN ('HasMetadataSet', 'HasDataset', 'HasBOM')
JOIN version v ON v.versioned_object_id = r.target_id
WHERE v.version_number = (SELECT max(v2.version_number) FROM version v2
                          WHERE v2.versioned_object_id = v.versioned_object_id);

-- The current attribute values of each revision.
CREATE VIEW revision_metadata AS
SELECT c.revision_id, o.type AS metadata_set_type, c.version_number AS metadata_version,
       m.values_type_version, m.attribute_values
FROM current_content c
JOIN object o ON o.id = c.versioned_object_id
JOIN metadata_set_version m ON m.id = c.version_id;

-- The current BOM lines of each assembly revision.
CREATE VIEW revision_bom_line AS
SELECT c.revision_id, l.id AS bom_line_id, l.line_key, l.find_number, l.child_item_id,
       l.quantity, l.unit
FROM current_content c
JOIN bom_line l ON l.bom_version_id = c.version_id;

-- The Item Revision that each piece of content belongs to: the revision itself,
-- its Metadata Set, Datasets, and BOM, and every Version of those.
CREATE VIEW owning_revision AS
SELECT id AS object_id, id AS revision_id FROM item_revision
UNION ALL
SELECT r.target_id, r.source_id
FROM relationship r JOIN object o ON o.id = r.id
WHERE o.core_type IN ('HasMetadataSet', 'HasDataset', 'HasBOM')
UNION ALL
SELECT v.id, r.source_id
FROM version v
JOIN relationship r ON r.target_id = v.versioned_object_id
JOIN object o ON o.id = r.id
WHERE o.core_type IN ('HasMetadataSet', 'HasDataset', 'HasBOM');

-- Everything that a release has locked.
CREATE VIEW locked_object AS
SELECT w.object_id
FROM owning_revision w JOIN item_revision r ON r.id = w.revision_id
WHERE r.released_at IS NOT NULL;

-- ------------------------------------------------- rules the database keeps
-- Requirement numbers refer to section 10 of the standard.

-- R-2, B-9, A-2, O-2, O-3: versions, baselines, release records, history, and
-- the identity of every object are permanent.
CREATE TRIGGER object_no_update BEFORE UPDATE ON object
BEGIN SELECT RAISE(ABORT, 'A row in object cannot be changed after it is created.'); END;
CREATE TRIGGER version_no_update BEFORE UPDATE ON version
BEGIN SELECT RAISE(ABORT, 'A row in version cannot be changed after it is created.'); END;
CREATE TRIGGER metadata_set_version_no_update BEFORE UPDATE ON metadata_set_version
BEGIN SELECT RAISE(ABORT, 'A row in metadata_set_version cannot be changed after it is created.'); END;
CREATE TRIGGER dataset_version_no_update BEFORE UPDATE ON dataset_version
BEGIN SELECT RAISE(ABORT, 'A row in dataset_version cannot be changed after it is created.'); END;
CREATE TRIGGER bom_version_no_update BEFORE UPDATE ON bom_version
BEGIN SELECT RAISE(ABORT, 'A row in bom_version cannot be changed after it is created.'); END;
CREATE TRIGGER dataset_version_file_no_update BEFORE UPDATE ON dataset_version_file
BEGIN SELECT RAISE(ABORT, 'A row in dataset_version_file cannot be changed after it is created.'); END;
CREATE TRIGGER file_no_update BEFORE UPDATE ON file
BEGIN SELECT RAISE(ABORT, 'A row in file cannot be changed after it is created.'); END;
CREATE TRIGGER bom_line_no_update BEFORE UPDATE ON bom_line
BEGIN SELECT RAISE(ABORT, 'A row in bom_line cannot be changed after it is created.'); END;
CREATE TRIGGER dataset_reference_no_update BEFORE UPDATE ON dataset_reference
BEGIN SELECT RAISE(ABORT, 'A row in dataset_reference cannot be changed after it is created.'); END;
CREATE TRIGGER audit_event_no_update BEFORE UPDATE ON audit_event
BEGIN SELECT RAISE(ABORT, 'A row in audit_event cannot be changed after it is created.'); END;
CREATE TRIGGER release_record_no_update BEFORE UPDATE ON release_record
BEGIN SELECT RAISE(ABORT, 'A row in release_record cannot be changed after it is created.'); END;
CREATE TRIGGER release_record_dataset_version_no_update BEFORE UPDATE ON release_record_dataset_version
BEGIN SELECT RAISE(ABORT, 'A row in release_record_dataset_version cannot be changed after it is created.'); END;
CREATE TRIGGER baseline_no_update BEFORE UPDATE ON baseline
BEGIN SELECT RAISE(ABORT, 'A row in baseline cannot be changed after it is created.'); END;
CREATE TRIGGER baseline_entry_no_update BEFORE UPDATE ON baseline_entry
BEGIN SELECT RAISE(ABORT, 'A row in baseline_entry cannot be changed after it is created.'); END;
CREATE TRIGGER baseline_entry_dataset_version_no_update BEFORE UPDATE ON baseline_entry_dataset_version
BEGIN SELECT RAISE(ABORT, 'A row in baseline_entry_dataset_version cannot be changed after it is created.'); END;
CREATE TRIGGER type_definition_version_no_update BEFORE UPDATE ON type_definition_version
BEGIN SELECT RAISE(ABORT, 'A row in type_definition_version cannot be changed after it is created.'); END;
CREATE TRIGGER audit_event_no_delete BEFORE DELETE ON audit_event
BEGIN SELECT RAISE(ABORT, 'A row in audit_event cannot be changed after it is created.'); END;
CREATE TRIGGER release_record_no_delete BEFORE DELETE ON release_record
BEGIN SELECT RAISE(ABORT, 'A row in release_record cannot be changed after it is created.'); END;
CREATE TRIGGER release_record_dataset_version_no_delete BEFORE DELETE ON release_record_dataset_version
BEGIN SELECT RAISE(ABORT, 'A row in release_record_dataset_version cannot be changed after it is created.'); END;
CREATE TRIGGER baseline_no_delete BEFORE DELETE ON baseline
BEGIN SELECT RAISE(ABORT, 'A row in baseline cannot be changed after it is created.'); END;
CREATE TRIGGER baseline_entry_no_delete BEFORE DELETE ON baseline_entry
BEGIN SELECT RAISE(ABORT, 'A row in baseline_entry cannot be changed after it is created.'); END;
CREATE TRIGGER baseline_entry_dataset_version_no_delete BEFORE DELETE ON baseline_entry_dataset_version
BEGIN SELECT RAISE(ABORT, 'A row in baseline_entry_dataset_version cannot be changed after it is created.'); END;
CREATE TRIGGER type_definition_version_no_delete BEFORE DELETE ON type_definition_version
BEGIN SELECT RAISE(ABORT, 'A row in type_definition_version cannot be changed after it is created.'); END;

-- O-5: the number and name are fixed once a revision has been released.
CREATE TRIGGER item_fixed BEFORE UPDATE ON item
WHEN (NEW.id, NEW.number, NEW.name) IS NOT (OLD.id, OLD.number, OLD.name)
 AND EXISTS (SELECT 1 FROM item_revision WHERE item_id = OLD.id AND released_at IS NOT NULL)
BEGIN SELECT RAISE(ABORT, 'The number and name are fixed, because a revision has been released.'); END;

-- R-8, R-9: only the lifecycle state of a released revision can change.
CREATE TRIGGER item_revision_fixed BEFORE UPDATE ON item_revision
WHEN OLD.released_at IS NOT NULL
 AND (NEW.id, NEW.item_id, NEW.revision_label, NEW.revision_sequence, NEW.released_by, NEW.released_at, NEW.created_from)
  IS NOT (OLD.id, OLD.item_id, OLD.revision_label, OLD.revision_sequence, OLD.released_by, OLD.released_at, OLD.created_from)
BEGIN SELECT RAISE(ABORT, 'Only the lifecycle state of a released revision can change.'); END;
CREATE TRIGGER item_revision_no_return BEFORE UPDATE ON item_revision
WHEN OLD.released_at IS NOT NULL
 AND (SELECT category FROM lifecycle_state WHERE id = NEW.lifecycle_state_id) = 'Working'
BEGIN SELECT RAISE(ABORT, 'A released revision cannot return to a Working state.'); END;
CREATE TRIGGER item_revision_no_delete BEFORE DELETE ON item_revision
WHEN OLD.released_at IS NOT NULL
BEGIN SELECT RAISE(ABORT, 'A released revision cannot be deleted.'); END;

-- A Released state goes with a release date. R-5: one Working revision at a time.
CREATE TRIGGER item_revision_released_insert BEFORE INSERT ON item_revision
WHEN NEW.released_at IS NULL
 AND (SELECT category FROM lifecycle_state WHERE id = NEW.lifecycle_state_id) = 'Released'
BEGIN SELECT RAISE(ABORT, 'A Released revision needs released_by and released_at.'); END;
CREATE TRIGGER item_revision_working_insert BEFORE INSERT ON item_revision
WHEN (SELECT category FROM lifecycle_state WHERE id = NEW.lifecycle_state_id) = 'Working'
 AND EXISTS (SELECT 1 FROM item_revision r JOIN lifecycle_state s ON s.id = r.lifecycle_state_id
             WHERE r.item_id = NEW.item_id AND r.id <> NEW.id AND s.category = 'Working')
BEGIN SELECT RAISE(ABORT, 'This item already has a revision in a Working state.'); END;
CREATE TRIGGER item_revision_released_update BEFORE UPDATE ON item_revision
WHEN NEW.released_at IS NULL
 AND (SELECT category FROM lifecycle_state WHERE id = NEW.lifecycle_state_id) = 'Released'
BEGIN SELECT RAISE(ABORT, 'A Released revision needs released_by and released_at.'); END;
CREATE TRIGGER item_revision_working_update BEFORE UPDATE ON item_revision
WHEN (SELECT category FROM lifecycle_state WHERE id = NEW.lifecycle_state_id) = 'Working'
 AND EXISTS (SELECT 1 FROM item_revision r JOIN lifecycle_state s ON s.id = r.lifecycle_state_id
             WHERE r.item_id = NEW.item_id AND r.id <> NEW.id AND s.category = 'Working')
BEGIN SELECT RAISE(ABORT, 'This item already has a revision in a Working state.'); END;

-- R-8: released content accepts no check-out, no new version, and no new or removed link from it.
-- Links to released content are still allowed.
CREATE TRIGGER versioned_object_locked_update BEFORE UPDATE ON versioned_object
WHEN EXISTS (SELECT 1 FROM locked_object WHERE object_id = OLD.id)
BEGIN SELECT RAISE(ABORT, 'This object belongs to a released revision and is locked.'); END;
CREATE TRIGGER versioned_object_locked_delete BEFORE DELETE ON versioned_object
WHEN EXISTS (SELECT 1 FROM locked_object WHERE object_id = OLD.id)
BEGIN SELECT RAISE(ABORT, 'This object belongs to a released revision and is locked.'); END;
CREATE TRIGGER version_locked_insert BEFORE INSERT ON version
WHEN (SELECT importing FROM tool_state) = 0
 AND EXISTS (SELECT 1 FROM locked_object WHERE object_id = NEW.versioned_object_id)
BEGIN SELECT RAISE(ABORT, 'This object belongs to a released revision and accepts no new or removed versions.'); END;
CREATE TRIGGER version_locked_delete BEFORE DELETE ON version
WHEN (SELECT importing FROM tool_state) = 0
 AND EXISTS (SELECT 1 FROM locked_object WHERE object_id = OLD.versioned_object_id)
BEGIN SELECT RAISE(ABORT, 'This object belongs to a released revision and accepts no new or removed versions.'); END;
CREATE TRIGGER relationship_locked_insert BEFORE INSERT ON relationship
WHEN (SELECT importing FROM tool_state) = 0
 AND EXISTS (SELECT 1 FROM locked_object WHERE object_id = NEW.source_id)
BEGIN SELECT RAISE(ABORT, 'This link starts at released content and is locked.'); END;
CREATE TRIGGER relationship_locked_delete BEFORE DELETE ON relationship
WHEN (SELECT importing FROM tool_state) = 0
 AND EXISTS (SELECT 1 FROM locked_object WHERE object_id = OLD.source_id)
BEGIN SELECT RAISE(ABORT, 'This link starts at released content and is locked.'); END;
CREATE TRIGGER relationship_locked_update BEFORE UPDATE ON relationship
WHEN EXISTS (SELECT 1 FROM locked_object WHERE object_id = OLD.source_id)
 OR EXISTS (SELECT 1 FROM locked_object WHERE object_id = NEW.source_id)
BEGIN SELECT RAISE(ABORT, 'This link starts at released content and is locked.'); END;

-- A BOM line repeats the two ends of its relationship, so they must agree.
CREATE TRIGGER bom_line_matches BEFORE INSERT ON bom_line
WHEN NOT EXISTS (SELECT 1 FROM relationship WHERE id = NEW.id
                 AND source_id = NEW.bom_version_id AND target_id = NEW.child_item_id)
BEGIN SELECT RAISE(ABORT, 'A BOM line must match the source and target of its relationship.'); END;

-- B-3: a part cannot contain itself, at any level. An import checks this itself.
CREATE TRIGGER bom_line_no_loop BEFORE INSERT ON bom_line
WHEN (SELECT importing FROM tool_state) = 0
 AND (SELECT r.item_id FROM owning_revision w JOIN item_revision r ON r.id = w.revision_id
      WHERE w.object_id = NEW.bom_version_id) IN (
    WITH RECURSIVE below (item_id) AS (
        SELECT NEW.child_item_id
        UNION
        SELECT l.child_item_id
        FROM below b JOIN item_revision r ON r.item_id = b.item_id
        JOIN revision_bom_line l ON l.revision_id = r.id
    ) SELECT item_id FROM below)
BEGIN SELECT RAISE(ABORT, 'This line would make a part contain itself.'); END;

COMMIT;
