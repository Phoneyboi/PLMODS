-- PLMODS 0.1.0: example PostgreSQL tables for the PLM Open Data Standard.
--
-- This is one way to store the data. The standard does not require it.
-- Run it on an empty database, then run core_definitions.sql:
--
--   psql -1 -v ON_ERROR_STOP=1 -d mydb -f create_tables.sql -f core_definitions.sql
--
-- How it is laid out
--   * Every object has one row in plm.object, which holds the five attributes
--     that all objects share. Its other attributes are in the table for its
--     core type, under the same id. A Part, for example, is one row in
--     plm.object and one row in plm.item.
--   * A new Item type does not need a new table. It is added as rows in
--     plm.type_definition and plm.attribute_definition, and its custom values
--     are kept in plm.metadata_set_version.values.
--   * The plm_types schema has one view per Item type, with a normal column for
--     each attribute. Read from those views, not from the JSON.

CREATE SCHEMA plm;
CREATE SCHEMA plm_types;

CREATE SEQUENCE plm.object_id_seq;

-- ---------------------------------------------------------------- objects

CREATE TABLE plm.object (
    id            text PRIMARY KEY DEFAULT nextval('plm.object_id_seq')::text,
    type          text NOT NULL,
    core_type     text NOT NULL,
    type_version  text NOT NULL,
    created_by    text NOT NULL,
    created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ON plm.object (type);
CREATE INDEX ON plm.object (core_type);

-- ------------------------------------------------------- people and history

CREATE TABLE plm.actor (
    id      text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    name    text NOT NULL,
    active  boolean NOT NULL DEFAULT true
);
CREATE TABLE plm.app_user (
    id          text PRIMARY KEY REFERENCES plm.actor DEFERRABLE,
    login_name  text NOT NULL UNIQUE
);
CREATE TABLE plm.ai_agent (
    id                   text PRIMARY KEY REFERENCES plm.actor DEFERRABLE,
    responsible_user_id  text NOT NULL REFERENCES plm.app_user DEFERRABLE,
    software_version     text NOT NULL
);
ALTER TABLE plm.object ADD FOREIGN KEY (created_by) REFERENCES plm.actor DEFERRABLE;

CREATE TABLE plm.user_group (
    id           text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    name         text NOT NULL UNIQUE,
    description  text NOT NULL
);
CREATE TABLE plm.user_group_member (
    group_id  text NOT NULL REFERENCES plm.user_group DEFERRABLE,
    user_id   text NOT NULL REFERENCES plm.app_user DEFERRABLE,
    position  integer NOT NULL,
    PRIMARY KEY (group_id, user_id)
);
CREATE TABLE plm.audit_event (
    id                   text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    action               text NOT NULL CHECK (action IN (
                             'create', 'change', 'checkOut', 'save', 'checkIn', 'revise', 'saveAs',
                             'stateChange', 'release', 'baseline', 'link', 'unlink', 'delete')),
    subject              text NOT NULL,  -- no foreign key: the object may have been deleted since
    responsible_user_id  text REFERENCES plm.app_user DEFERRABLE,
    details              text
);
CREATE INDEX ON plm.audit_event (subject);

-- ------------------------------------------------------------- definitions

-- The current definition of every type, both the standard's and your own.
CREATE TABLE plm.type_definition (
    id                  text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    name                text NOT NULL UNIQUE,
    label               text NOT NULL,
    description         text NOT NULL CHECK (description ~ '\S'),
    definition_version  text NOT NULL,
    inherits_from       text REFERENCES plm.type_definition (name) DEFERRABLE,
    abstract            boolean NOT NULL,
    source_type         text REFERENCES plm.type_definition (name) DEFERRABLE,
    target_type         text REFERENCES plm.type_definition (name) DEFERRABLE,
    targets_per_source  text,
    sources_per_target  text,
    CHECK (inherits_from IS NOT NULL OR name = 'Object')
);
ALTER TABLE plm.object ADD FOREIGN KEY (type) REFERENCES plm.type_definition (name) DEFERRABLE;
ALTER TABLE plm.object ADD FOREIGN KEY (core_type) REFERENCES plm.type_definition (name) DEFERRABLE;

-- The attributes each type adds. Inherited attributes are listed on the parent.
CREATE TABLE plm.attribute_definition (
    type_name       text NOT NULL REFERENCES plm.type_definition (name) DEFERRABLE,
    name            text NOT NULL,
    position        integer NOT NULL,
    label           text,
    description     text NOT NULL CHECK (description ~ '\S'),
    data_type       text NOT NULL,
    required        boolean NOT NULL,
    multiple        boolean NOT NULL,
    unit            text,
    allowed_values  text[],
    example         jsonb,
    PRIMARY KEY (type_name, name)
);

-- Every version of every definition, in the standard's JSON form. Saved values
-- name the version they follow, so earlier versions must stay readable.
CREATE TABLE plm.type_definition_version (
    type_name           text NOT NULL REFERENCES plm.type_definition (name) DEFERRABLE,
    definition_version  text NOT NULL,
    definition          jsonb NOT NULL,
    recorded_at         timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (type_name, definition_version)
);

-- Which Revision and Metadata Set types belong to each Item type.
CREATE TABLE plm.item_family (
    item_type          text PRIMARY KEY REFERENCES plm.type_definition (name) DEFERRABLE,
    revision_type      text NOT NULL UNIQUE REFERENCES plm.type_definition (name) DEFERRABLE,
    metadata_set_type  text NOT NULL UNIQUE REFERENCES plm.type_definition (name) DEFERRABLE,
    view_name          text NOT NULL UNIQUE
);

CREATE TABLE plm.dataset_type (
    id                  text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    name                text NOT NULL UNIQUE,
    label               text NOT NULL,
    description         text NOT NULL CHECK (description ~ '\S'),
    definition_version  text NOT NULL,
    application         text NOT NULL,
    file_extensions     text[] NOT NULL CHECK (cardinality(file_extensions) > 0),
    default_role        text NOT NULL CHECK (default_role IN ('source', 'derived'))
);

-- Which Datasets a Revision type accepts. A type with no rows accepts any.
CREATE TABLE plm.allowed_dataset (
    revision_type      text NOT NULL REFERENCES plm.type_definition (name) DEFERRABLE,
    dataset_type       text NOT NULL REFERENCES plm.dataset_type (name) DEFERRABLE,
    relationship_type  text NOT NULL REFERENCES plm.type_definition (name) DEFERRABLE,
    count              text NOT NULL,
    position           integer NOT NULL,
    PRIMARY KEY (revision_type, dataset_type, relationship_type)
);

CREATE TABLE plm.lifecycle_state (
    id                  text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    name                text NOT NULL UNIQUE,
    label               text NOT NULL,
    description         text NOT NULL CHECK (description ~ '\S'),
    definition_version  text NOT NULL,
    category            text NOT NULL CHECK (category IN ('Working', 'Released', 'Obsolete'))
);

-- ------------------------------------------------------ items and revisions

CREATE TABLE plm.item (
    id      text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    number  text NOT NULL UNIQUE,
    name    text NOT NULL
);
CREATE TABLE plm.item_revision (
    id                  text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    item_id             text NOT NULL REFERENCES plm.item DEFERRABLE,
    revision_label      text NOT NULL,
    revision_sequence   integer NOT NULL CHECK (revision_sequence > 0),
    lifecycle_state_id  text NOT NULL REFERENCES plm.lifecycle_state DEFERRABLE,
    released_by         text REFERENCES plm.actor DEFERRABLE,
    released_at         timestamptz,
    created_from        text REFERENCES plm.item_revision DEFERRABLE,
    UNIQUE (item_id, revision_label),
    UNIQUE (item_id, revision_sequence),
    CHECK ((released_by IS NULL) = (released_at IS NULL))
);

-- ------------------------------------------------------- versioned content

-- Metadata Sets, Datasets, and BOMs. plm.object.type says which one it is.
CREATE TABLE plm.versioned_object (
    id                   text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    checked_out_by       text REFERENCES plm.actor DEFERRABLE,
    checked_out_at       timestamptz,
    copied_from_version  text,
    CHECK ((checked_out_by IS NULL) = (checked_out_at IS NULL))
);
CREATE TABLE plm.dataset (
    id               text PRIMARY KEY REFERENCES plm.versioned_object DEFERRABLE,
    name             text NOT NULL,
    dataset_type_id  text NOT NULL REFERENCES plm.dataset_type DEFERRABLE,
    role             text NOT NULL CHECK (role IN ('source', 'derived'))
);
CREATE TABLE plm.version (
    id                   text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    versioned_object_id  text NOT NULL REFERENCES plm.versioned_object DEFERRABLE,
    version_number       integer NOT NULL CHECK (version_number > 0),
    comment              text,
    UNIQUE (versioned_object_id, version_number)
);
ALTER TABLE plm.versioned_object
    ADD FOREIGN KEY (copied_from_version) REFERENCES plm.version DEFERRABLE;

CREATE TABLE plm.metadata_set_version (
    id                   text PRIMARY KEY REFERENCES plm.version DEFERRABLE,
    values_type_version  text NOT NULL,
    values               jsonb NOT NULL CHECK (jsonb_typeof(values) = 'object')
);
CREATE INDEX ON plm.metadata_set_version USING gin (values);

CREATE TABLE plm.dataset_version (
    id                   text PRIMARY KEY REFERENCES plm.version DEFERRABLE,
    application_version  text
);
CREATE TABLE plm.bom_version (
    id  text PRIMARY KEY REFERENCES plm.version DEFERRABLE
);

-- Describes each file. The content itself is stored outside these tables,
-- for example in a folder where each file is named by its checksum.
CREATE TABLE plm.file (
    id          text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    file_name   text NOT NULL,
    size_bytes  bigint NOT NULL CHECK (size_bytes >= 0),
    checksum    text NOT NULL CHECK (checksum ~ '^[0-9a-f]{64}$')
);
CREATE INDEX ON plm.file (checksum);
CREATE TABLE plm.dataset_version_file (
    dataset_version_id  text NOT NULL REFERENCES plm.dataset_version DEFERRABLE,
    file_id             text NOT NULL REFERENCES plm.file DEFERRABLE,
    position            integer NOT NULL,
    PRIMARY KEY (dataset_version_id, file_id)
);

-- ----------------------------------------------------------- relationships

CREATE TABLE plm.relationship (
    id         text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    source_id  text NOT NULL REFERENCES plm.object DEFERRABLE,
    target_id  text NOT NULL REFERENCES plm.object DEFERRABLE,
    values     jsonb CHECK (jsonb_typeof(values) = 'object')
);
CREATE INDEX ON plm.relationship (source_id);
CREATE INDEX ON plm.relationship (target_id);

CREATE TABLE plm.bom_line (
    id              text PRIMARY KEY REFERENCES plm.relationship DEFERRABLE,
    bom_version_id  text NOT NULL REFERENCES plm.bom_version DEFERRABLE,  -- same as relationship.source_id
    child_item_id   text NOT NULL REFERENCES plm.item DEFERRABLE,         -- same as relationship.target_id
    line_key        text NOT NULL,
    find_number     text NOT NULL,
    quantity        numeric NOT NULL CHECK (quantity > 0),
    unit            text NOT NULL,
    UNIQUE (bom_version_id, line_key),
    UNIQUE (bom_version_id, find_number)
);
CREATE INDEX ON plm.bom_line (child_item_id);

CREATE TABLE plm.dataset_reference (
    id       text PRIMARY KEY REFERENCES plm.relationship DEFERRABLE,
    purpose  text NOT NULL CHECK (purpose IN ('uses', 'documents', 'generatedFrom'))
);

-- --------------------------------------------------- release and baselines

CREATE TABLE plm.release_record (
    id                       text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    item_revision_id         text NOT NULL UNIQUE REFERENCES plm.item_revision DEFERRABLE,
    metadata_set_version_id  text NOT NULL REFERENCES plm.metadata_set_version DEFERRABLE,
    bom_version_id           text REFERENCES plm.bom_version DEFERRABLE
);
CREATE TABLE plm.release_record_dataset_version (
    release_record_id   text NOT NULL REFERENCES plm.release_record DEFERRABLE,
    dataset_version_id  text NOT NULL REFERENCES plm.dataset_version DEFERRABLE,
    position            integer NOT NULL,
    PRIMARY KEY (release_record_id, dataset_version_id)
);
CREATE TABLE plm.baseline (
    id                text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    name              text NOT NULL,
    description       text,
    item_revision_id  text NOT NULL REFERENCES plm.item_revision DEFERRABLE,
    selection_rule    text NOT NULL CHECK (selection_rule IN ('latestReleased', 'latest'))
);
CREATE TABLE plm.baseline_entry (
    id                       text PRIMARY KEY REFERENCES plm.object DEFERRABLE,
    baseline_id              text NOT NULL REFERENCES plm.baseline DEFERRABLE,
    parent_entry_id          text REFERENCES plm.baseline_entry DEFERRABLE,
    bom_line_id              text REFERENCES plm.bom_line DEFERRABLE,
    item_revision_id         text NOT NULL REFERENCES plm.item_revision DEFERRABLE,
    metadata_set_version_id  text REFERENCES plm.metadata_set_version DEFERRABLE,
    bom_version_id           text REFERENCES plm.bom_version DEFERRABLE,
    CHECK ((parent_entry_id IS NULL) = (bom_line_id IS NULL))
);
CREATE INDEX ON plm.baseline_entry (baseline_id);
CREATE TABLE plm.baseline_entry_dataset_version (
    baseline_entry_id   text NOT NULL REFERENCES plm.baseline_entry DEFERRABLE,
    dataset_version_id  text NOT NULL REFERENCES plm.dataset_version DEFERRABLE,
    position            integer NOT NULL,
    PRIMARY KEY (baseline_entry_id, dataset_version_id)
);

-- --------------------------------------------------------------- functions

-- A type and every type derived from it.
CREATE FUNCTION plm.subtypes(type_name text) RETURNS SETOF text LANGUAGE sql STABLE AS $$
    WITH RECURSIVE t AS (
        SELECT name FROM plm.type_definition WHERE name = type_name
        UNION ALL
        SELECT d.name FROM plm.type_definition d JOIN t ON d.inherits_from = t.name
    )
    SELECT name FROM t
$$;

-- The Item Revision that an object belongs to, or null when it has none.
-- Works for a revision, a Metadata Set, Dataset, or BOM, and any Version of one.
CREATE FUNCTION plm.owning_revision(object_id text) RETURNS text LANGUAGE sql STABLE AS $$
    SELECT coalesce(
        (SELECT id FROM plm.item_revision WHERE id = object_id),
        (SELECT r.source_id
         FROM plm.relationship r JOIN plm.object o ON o.id = r.id
         WHERE o.core_type IN ('HasMetadataSet', 'HasDataset', 'HasBOM')
           AND r.target_id = coalesce(
               (SELECT versioned_object_id FROM plm.version WHERE id = object_id), object_id)
         LIMIT 1))
$$;

CREATE FUNCTION plm.is_locked(object_id text) RETURNS boolean LANGUAGE sql STABLE AS $$
    SELECT EXISTS (SELECT 1 FROM plm.item_revision
                   WHERE id = plm.owning_revision(object_id) AND released_at IS NOT NULL)
$$;

-- An import loads finished history, which includes released revisions. It turns
-- off the two checks that only make sense for new work, for its own transaction:
--   SET LOCAL plm.importing = 'on';
CREATE FUNCTION plm.is_importing() RETURNS boolean LANGUAGE sql STABLE AS $$
    SELECT coalesce(current_setting('plm.importing', true), '') = 'on'
$$;

-- ------------------------------------------------- rules the database keeps
-- Requirement numbers refer to section 10 of the standard.

-- R-2, B-9, A-2: versions, baselines, release records, and history are permanent.
CREATE FUNCTION plm.forbid_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'A row in % cannot be changed after it is created.', TG_TABLE_NAME;
END $$;

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['audit_event', 'release_record', 'release_record_dataset_version',
                             'baseline', 'baseline_entry', 'baseline_entry_dataset_version',
                             'type_definition_version'] LOOP
        EXECUTE format('CREATE TRIGGER permanent BEFORE UPDATE OR DELETE ON plm.%I
                        FOR EACH ROW EXECUTE FUNCTION plm.forbid_change()', t);
    END LOOP;
    FOREACH t IN ARRAY ARRAY['version', 'metadata_set_version', 'dataset_version', 'bom_version',
                             'dataset_version_file', 'file', 'bom_line', 'dataset_reference'] LOOP
        EXECUTE format('CREATE TRIGGER not_editable BEFORE UPDATE ON plm.%I
                        FOR EACH ROW EXECUTE FUNCTION plm.forbid_change()', t);
    END LOOP;
END $$;

-- O-2, O-3: an object's ID, type, and creation details never change.
CREATE TRIGGER not_editable BEFORE UPDATE ON plm.object
    FOR EACH ROW EXECUTE FUNCTION plm.forbid_change();

-- O-5: the number and name are fixed once a revision has been released.
CREATE FUNCTION plm.guard_item() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF (NEW.id, NEW.number, NEW.name) IS DISTINCT FROM (OLD.id, OLD.number, OLD.name)
       AND EXISTS (SELECT 1 FROM plm.item_revision
                   WHERE item_id = OLD.id AND released_at IS NOT NULL) THEN
        RAISE EXCEPTION 'The number and name of % are fixed, because a revision has been released.', OLD.number;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER guard BEFORE UPDATE ON plm.item FOR EACH ROW EXECUTE FUNCTION plm.guard_item();

-- R-5, R-8, R-9.
CREATE FUNCTION plm.guard_item_revision() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE new_category text;
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF OLD.released_at IS NOT NULL THEN
            RAISE EXCEPTION 'A released revision cannot be deleted.';
        END IF;
        RETURN OLD;
    END IF;
    SELECT category INTO new_category FROM plm.lifecycle_state WHERE id = NEW.lifecycle_state_id;
    IF TG_OP = 'UPDATE' AND OLD.released_at IS NOT NULL THEN
        IF to_jsonb(NEW) - 'lifecycle_state_id' <> to_jsonb(OLD) - 'lifecycle_state_id' THEN
            RAISE EXCEPTION 'Only the lifecycle state of a released revision can change.';
        END IF;
        IF new_category = 'Working' THEN
            RAISE EXCEPTION 'A released revision cannot return to a Working state.';
        END IF;
    END IF;
    IF new_category = 'Released' AND NEW.released_at IS NULL THEN
        RAISE EXCEPTION 'A Released revision needs released_by and released_at.';
    END IF;
    IF new_category = 'Working' AND EXISTS (
        SELECT 1 FROM plm.item_revision r JOIN plm.lifecycle_state s ON s.id = r.lifecycle_state_id
        WHERE r.item_id = NEW.item_id AND r.id <> NEW.id AND s.category = 'Working') THEN
        RAISE EXCEPTION 'This item already has a revision in a Working state.';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER guard BEFORE INSERT OR UPDATE OR DELETE ON plm.item_revision
    FOR EACH ROW EXECUTE FUNCTION plm.guard_item_revision();

-- R-8: no check-out of released content.
CREATE FUNCTION plm.guard_versioned_object() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF plm.is_locked(OLD.id) THEN
        RAISE EXCEPTION 'Object % belongs to a released revision and is locked.', OLD.id;
    END IF;
    RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $$;
CREATE TRIGGER guard BEFORE UPDATE OR DELETE ON plm.versioned_object
    FOR EACH ROW EXECUTE FUNCTION plm.guard_versioned_object();

-- R-8: no new version of released content, and none removed.
CREATE FUNCTION plm.guard_version() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE owner_id text := CASE WHEN TG_OP = 'DELETE' THEN OLD.versioned_object_id ELSE NEW.versioned_object_id END;
BEGIN
    IF NOT plm.is_importing() AND plm.is_locked(owner_id) THEN
        RAISE EXCEPTION 'Object % belongs to a released revision and accepts no new or removed versions.', owner_id;
    END IF;
    RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $$;
CREATE TRIGGER guard BEFORE INSERT OR DELETE ON plm.version
    FOR EACH ROW EXECUTE FUNCTION plm.guard_version();

-- R-8: links that start at released content are locked. Links to it are allowed.
CREATE FUNCTION plm.guard_relationship() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NOT plm.is_importing()
       AND ((TG_OP <> 'INSERT' AND plm.is_locked(OLD.source_id))
         OR (TG_OP <> 'DELETE' AND plm.is_locked(NEW.source_id))) THEN
        RAISE EXCEPTION 'This link starts at released content and is locked.';
    END IF;
    RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $$;
CREATE TRIGGER guard BEFORE INSERT OR UPDATE OR DELETE ON plm.relationship
    FOR EACH ROW EXECUTE FUNCTION plm.guard_relationship();

-- ------------------------------------------------------------------- views

-- One row per revision, with its item and its state. The last two columns
-- answer the two selection rules in section 5.7 of the standard.
CREATE VIEW plm.revision_detail AS
SELECT i.id AS item_id, i.number, i.name, o.type AS item_type,
       r.id AS revision_id, r.revision_label AS revision, r.revision_sequence,
       s.label AS state, s.category AS state_category, r.released_by, r.released_at,
       s.category = 'Released' AND r.revision_sequence = (
           SELECT max(r2.revision_sequence)
           FROM plm.item_revision r2 JOIN plm.lifecycle_state s2 ON s2.id = r2.lifecycle_state_id
           WHERE r2.item_id = r.item_id AND s2.category = 'Released') AS is_latest_released,
       s.category <> 'Obsolete' AND r.revision_sequence = (
           SELECT max(r2.revision_sequence)
           FROM plm.item_revision r2 JOIN plm.lifecycle_state s2 ON s2.id = r2.lifecycle_state_id
           WHERE r2.item_id = r.item_id AND s2.category <> 'Obsolete') AS is_latest
FROM plm.item_revision r
JOIN plm.item i ON i.id = r.item_id
JOIN plm.object o ON o.id = i.id
JOIN plm.lifecycle_state s ON s.id = r.lifecycle_state_id;

-- The newest version of each Metadata Set, Dataset, and BOM, with its revision.
CREATE VIEW plm.current_content AS
SELECT r.source_id AS revision_id, link.type AS relationship_type, link.core_type AS link_core_type,
       r.target_id AS versioned_object_id, v.id AS version_id, v.version_number
FROM plm.relationship r
JOIN plm.object link ON link.id = r.id AND link.core_type IN ('HasMetadataSet', 'HasDataset', 'HasBOM')
JOIN plm.version v ON v.versioned_object_id = r.target_id
WHERE v.version_number = (SELECT max(v2.version_number) FROM plm.version v2
                          WHERE v2.versioned_object_id = v.versioned_object_id);

-- The current attribute values of each revision.
CREATE VIEW plm.revision_metadata AS
SELECT c.revision_id, o.type AS metadata_set_type, c.version_number AS metadata_version,
       m.values_type_version, m.values
FROM plm.current_content c
JOIN plm.object o ON o.id = c.versioned_object_id
JOIN plm.metadata_set_version m ON m.id = c.version_id;

-- The current BOM lines of each assembly revision.
CREATE VIEW plm.revision_bom_line AS
SELECT c.revision_id, l.id AS bom_line_id, l.line_key, l.find_number, l.child_item_id,
       l.quantity, l.unit
FROM plm.current_content c
JOIN plm.bom_line l ON l.bom_version_id = c.version_id;

-- B-3: a part cannot contain itself, at any level.
CREATE FUNCTION plm.guard_bom_line() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE parent_item text;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM plm.relationship WHERE id = NEW.id
                   AND source_id = NEW.bom_version_id AND target_id = NEW.child_item_id) THEN
        RAISE EXCEPTION 'A BOM line must match the source and target of its relationship.';
    END IF;
    IF plm.is_importing() THEN RETURN NEW; END IF;  -- the import checks this itself
    SELECT item_id INTO parent_item FROM plm.item_revision WHERE id = plm.owning_revision(NEW.bom_version_id);
    IF EXISTS (
        WITH RECURSIVE below AS (
            SELECT NEW.child_item_id AS item_id
            UNION
            SELECT l.child_item_id FROM below b
            JOIN plm.item_revision r ON r.item_id = b.item_id
            JOIN plm.revision_bom_line l ON l.revision_id = r.id
        ) SELECT 1 FROM below WHERE item_id = parent_item) THEN
        RAISE EXCEPTION 'This line would make a part contain itself.';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER guard BEFORE INSERT ON plm.bom_line FOR EACH ROW EXECUTE FUNCTION plm.guard_bom_line();
