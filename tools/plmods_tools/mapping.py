"""Where each attribute of the standard is stored.

Import and export both read this map, so it is the one place to change if you
rename a table or a column in create_tables.sql.
"""

# core type: (table, {attribute in the standard: column})
TABLES = {
    "Object": ("object", {
        "id": "id", "type": "type", "typeVersion": "type_version",
        "createdBy": "created_by", "createdAt": "created_at"}),
    "DatasetType": ("dataset_type", {
        "name": "name", "label": "label", "description": "description",
        "definitionVersion": "definition_version", "application": "application",
        "fileExtensions": "file_extensions", "defaultRole": "default_role"}),
    "LifecycleState": ("lifecycle_state", {
        "name": "name", "label": "label", "description": "description",
        "definitionVersion": "definition_version", "category": "category"}),
    "Item": ("item", {"number": "number", "name": "name"}),
    "ItemRevision": ("item_revision", {
        "item": "item_id", "revisionLabel": "revision_label", "revisionSequence": "revision_sequence",
        "lifecycleState": "lifecycle_state_id", "releasedBy": "released_by", "releasedAt": "released_at",
        "createdFrom": "created_from"}),
    "VersionedObject": ("versioned_object", {
        "checkedOutBy": "checked_out_by", "checkedOutAt": "checked_out_at",
        "copiedFromVersion": "copied_from_version"}),
    "Dataset": ("dataset", {"name": "name", "datasetType": "dataset_type_id", "role": "role"}),
    "Version": ("version", {
        "versionedObject": "versioned_object_id", "versionNumber": "version_number", "comment": "comment"}),
    "MetadataSetVersion": ("metadata_set_version", {
        "valuesTypeVersion": "values_type_version", "values": "attribute_values"}),
    "DatasetVersion": ("dataset_version", {"applicationVersion": "application_version"}),
    "BOMVersion": ("bom_version", {}),
    "File": ("file", {"fileName": "file_name", "sizeBytes": "size_bytes", "checksum": "checksum"}),
    "Relationship": ("relationship", {"source": "source_id", "target": "target_id", "values": "attribute_values"}),
    "BOMLine": ("bom_line", {
        "lineKey": "line_key", "findNumber": "find_number", "quantity": "quantity", "unit": "unit"}),
    "DatasetReference": ("dataset_reference", {"purpose": "purpose"}),
    "ReleaseRecord": ("release_record", {
        "itemRevision": "item_revision_id", "metadataSetVersion": "metadata_set_version_id",
        "bomVersion": "bom_version_id"}),
    "Baseline": ("baseline", {
        "name": "name", "description": "description", "itemRevision": "item_revision_id",
        "selectionRule": "selection_rule"}),
    "BaselineEntry": ("baseline_entry", {
        "baseline": "baseline_id", "parentEntry": "parent_entry_id", "bomLine": "bom_line_id",
        "itemRevision": "item_revision_id", "metadataSetVersion": "metadata_set_version_id",
        "bomVersion": "bom_version_id"}),
    "Actor": ("actor", {"name": "name", "active": "active"}),
    "User": ("app_user", {"loginName": "login_name"}),
    "AIAgent": ("ai_agent", {
        "responsibleUser": "responsible_user_id", "softwareVersion": "software_version"}),
    "Group": ("user_group", {"name": "name", "description": "description"}),
    "AuditEvent": ("audit_event", {
        "action": "action", "subject": "subject", "responsibleUser": "responsible_user_id",
        "details": "details"}),
}

# Attributes that hold a list of references: (core type, attribute): (table, owner column, member column)
LISTS = {
    ("DatasetVersion", "files"): ("dataset_version_file", "dataset_version_id", "file_id"),
    ("ReleaseRecord", "datasetVersions"): (
        "release_record_dataset_version", "release_record_id", "dataset_version_id"),
    ("BaselineEntry", "datasetVersions"): (
        "baseline_entry_dataset_version", "baseline_entry_id", "dataset_version_id"),
    ("Group", "members"): ("user_group_member", "group_id", "user_id"),
}

# Attributes that are stored as JSON text, and as 0 or 1
JSON_ATTRIBUTES = {"values", "fileExtensions"}
BOOLEAN_ATTRIBUTES = {"active"}

# Columns that repeat a value from another table: core type: {column: attribute}
EXTRA_COLUMNS = {"BOMLine": {"bom_version_id": "source", "child_item_id": "target"}}
