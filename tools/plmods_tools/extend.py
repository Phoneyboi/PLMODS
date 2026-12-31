"""Extend the data model: new Item types, attributes, Dataset types, and more.

Each plan_ function checks a request against the rules of the standard and returns
a Plan. The plan holds the finished SQL script, so you can read it, save it, or run
it yourself. apply() runs exactly that script.
"""

import json
import re
from dataclasses import dataclass

from psycopg import sql

from .catalog import Catalog, value_problem

TYPE_NAME = re.compile(r"[a-z][a-z0-9]*:[A-Z][A-Za-z0-9]*")
ATTRIBUTE_NAME = re.compile(r"[a-z][A-Za-z0-9]*")
COUNT = re.compile(r"\d+(\.\.(\d+|\*))?")
DATA_TYPES = ("string", "text", "integer", "decimal", "boolean", "date", "dateTime")
NUMERIC = ("integer", "decimal")
VIEW_COLUMNS = ("number", "name", "item_type", "revision", "revision_sequence", "state", "state_category",
                "released_at", "is_latest_released", "is_latest", "metadata_version", "item_id", "revision_id")


class DefinitionError(ValueError):
    """A request breaks the rules. `problems` lists every reason."""

    def __init__(self, problems):
        self.problems = list(problems)
        super().__init__("\n".join(self.problems))


@dataclass
class Plan:
    summary: str
    definitions: list  # in the standard's JSON form
    sql: str           # a complete script

    @property
    def result(self):
        """The summary, once the plan has run."""
        return self.summary.replace("Create ", "Created ", 1).replace("Add ", "Added ", 1)


def apply(conn, plan):
    """Run a plan. Either all of it takes effect or none of it does."""
    with conn.transaction():
        conn.execute(plan.sql)


# --------------------------------------------------------------------- rules

def _check_type_name(cat, name, problems):
    if not TYPE_NAME.fullmatch(name or ""):
        problems.append(f"'{name}' is not a valid type name. Use your prefix, a colon, and a name with no "
                        "spaces that starts with a capital letter, such as ex:Fastener.")
    elif name in cat.types:
        problems.append(f"The type {name} already exists.")


def _check_text(what, value, problems):
    if not (value or "").strip():
        problems.append(f"{what} is missing. The standard requires a plain-language description of every "
                        "type and attribute." if "description" in what else f"{what} is missing.")


def _check_attributes(cat, attributes, taken, problems):
    """Return clean definitions. `taken` maps attribute names in use to the type that defines them."""
    clean, seen = [], set()
    for a in attributes:
        name = (a.get("name") or "").strip()
        here = f"Attribute '{name}'"
        if not ATTRIBUTE_NAME.fullmatch(name):
            problems.append(f"{here}: use letters and digits only, starting with a lowercase letter, "
                            "such as threadSize.")
        if name in taken:
            problems.append(f"{here} is already defined on {taken[name]} and cannot be redefined.")
        if snake(name) in seen:
            problems.append(f"{here} is listed twice, or differs from another only by capital letters.")
        seen.add(snake(name))
        _check_text(f"{here}: the description", a.get("description"), problems)
        kind = a.get("dataType") or ""
        if kind.startswith("reference:"):
            if kind[10:] not in cat.types:
                problems.append(f"{here} refers to the type {kind[10:]}, which does not exist.")
        elif not kind:
            problems.append(f"{here}: choose a data type.")
        elif kind not in DATA_TYPES:
            problems.append(f"{here}: '{kind}' is not a data type. Use one of {', '.join(DATA_TYPES)}, "
                            "or reference:TypeName.")
        unit = (a.get("unit") or "").strip()
        if kind in NUMERIC and not unit:
            problems.append(f"{here} is a number, so state its unit. Enter none if it has no unit.")
        if unit and kind not in NUMERIC:
            problems.append(f"{here} has a unit, but it is not a number.")
        allowed = a.get("allowedValues") or []
        if allowed and kind != "string":
            problems.append(f"{here}: allowed values can only be set on a string.")
        clean.append({
            "name": name, **({"label": a["label"]} if a.get("label") else {}),
            "dataType": kind, "required": bool(a.get("required")), "multiple": bool(a.get("multiple")),
            "description": (a.get("description") or "").strip(),
            **({"unit": unit} if unit and unit.lower() != "none" else {}),
            **({"allowedValues": list(allowed)} if allowed else {}),
            **({"example": a["example"]} if a.get("example") not in (None, "") else {}),
        })
        if "example" in clean[-1] and (p := value_problem(clean[-1], clean[-1]["example"])):
            problems.append(f"{here}: the example {p}.")
    return clean


def _check_datasets(cat, rules, inherited, problems):
    taken = {(r["datasetType"], r["relationshipType"]) for r in inherited}
    clean = []
    for r in rules:
        rule = {"datasetType": r.get("datasetType"),
                "relationshipType": r.get("relationshipType") or "HasDataset", "count": r.get("count") or "0..*"}
        here = f"Allowed Dataset '{rule['datasetType']}'"
        if rule["datasetType"] not in cat.dataset_types:
            problems.append(f"{here}: that Dataset type does not exist. Create it first.")
        if not cat.is_a(rule["relationshipType"], "HasDataset"):
            problems.append(f"{here}: {rule['relationshipType']} is not Has Dataset or a type derived from it.")
        if not COUNT.fullmatch(rule["count"]):
            problems.append(f"{here}: '{rule['count']}' is not a count. Use a form such as 0..1, 1, 0..*, or 1..*.")
        key = (rule["datasetType"], rule["relationshipType"])
        if key in taken:
            problems.append(f"{here} through {key[1]} is listed twice or already set on the parent type.")
        taken.add(key)
        clean.append(rule)
    return clean


def family_definitions(cat, spec):
    """The three definitions of a new Item family. Raises DefinitionError when the request breaks a rule."""
    problems = []
    name, label, parent = spec.get("name") or "", (spec.get("label") or "").strip(), spec.get("parent") or ""
    for suffix in ("", "Revision", "MetadataSet"):
        _check_type_name(cat, name + suffix, problems)
        if problems:
            break
    if name.endswith(("Revision", "MetadataSet")):
        problems.append("Leave Revision or MetadataSet off the name. Those two types are created for you.")
    _check_text("The label", label, problems)
    _check_text("The description", spec.get("description"), problems)
    if parent == "Item":
        problems.append("Choose Part, Document, or a type derived from one of them. The standard allows a type "
                        "derived directly from Item, but its version 0.1.0 export schema does not accept one.")
        raise DefinitionError(problems)
    if parent not in cat.families:
        problems.append(f"'{parent}' is not an Item type with a matching Revision and Metadata Set type.")
        raise DefinitionError(problems)
    parent_revision, parent_metadata = cat.families[parent]
    if len(view_name(name)) > 63:
        problems.append("The name is too long. Its view name must fit in 63 characters.")
    if view_name(name) in cat.views:
        problems.append(f"The name is too close to an existing type. Both would use the view {view_name(name)}.")
    attributes = _check_attributes(cat, spec.get("attributes") or [],
                                   {a["name"]: t for t, a in cat.attributes(parent_metadata)}, problems)
    datasets = _check_datasets(cat, spec.get("allowedDatasets") or [],
                               cat.allowed_datasets(parent_revision), problems)
    if problems:
        raise DefinitionError(problems)
    article = "an" if label[0].lower() in "aeiou" else "a"
    common = {"abstract": False, "definitionVersion": "1.0"}
    return [
        {"name": name, "label": label, "inheritsFrom": parent, **common,
         "description": spec["description"].strip(), "attributes": []},
        {"name": name + "Revision", "label": label + " Revision", "inheritsFrom": parent_revision, **common,
         "description": f"One formal issue of {article} {label}.", "attributes": [],
         **({"allowedDatasets": datasets} if datasets else {})},
        {"name": name + "MetadataSet", "label": label + " Metadata Set", "inheritsFrom": parent_metadata, **common,
         "description": f"The engineering attributes of {article} {label} Revision.", "attributes": attributes},
    ]


# ----------------------------------------------------------- building the SQL

def snake(name):
    """threadSize becomes thread_size, and ex:MechanicalPart becomes ex_mechanical_part."""
    name = name.replace(":", "_")
    return re.sub(r"(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])", "_", name).lower()


view_name = snake


def _format(statement, *args, **kwargs):
    """Fill in a statement. Strings become quoted literals, so any text is safe."""
    lift = lambda v: v if isinstance(v, sql.Composable) else sql.Literal(v)
    return sql.SQL(statement).format(*map(lift, args), **{k: lift(v) for k, v in kwargs.items()}).as_string(None)


def _json(value):
    return sql.SQL("{}::jsonb").format(sql.Literal(json.dumps(value, ensure_ascii=False)))


def _array(values):
    return sql.SQL("NULL") if values is None else sql.SQL("{}::text[]").format(sql.Literal(list(values)))


def _attributes_sql(type_name, attributes, start=1):
    return [_format(
        "INSERT INTO plm.attribute_definition (type_name, name, position, label, description, data_type,\n"
        "    required, multiple, unit, allowed_values, example)\n"
        "VALUES ({}, {}, {}, {}, {},\n    {}, {}, {}, {}, {}, {});",
        type_name, a["name"], i, a.get("label"), a["description"], a["dataType"], a["required"], a["multiple"],
        a.get("unit"), _array(a.get("allowedValues")), _json(a["example"]) if "example" in a else None)
        for i, a in enumerate(attributes, start)]


def _definition_version_sql(d):
    return _format("INSERT INTO plm.type_definition_version (type_name, definition_version, definition)\n"
                   "VALUES ({}, {}, {});", d["name"], d["definitionVersion"], _json(d))


def _object_and(table, columns, values, core_type, type_version, actor_id):
    """Insert into plm.object, then into the object's own table under the same id."""
    return _format(
        "WITH o AS (\n    INSERT INTO plm.object (type, core_type, type_version, created_by)\n"
        "    VALUES ({t}, {t}, {v}, {actor}) RETURNING id\n)\n"
        "INSERT INTO plm.{table} (id, {columns})\nSELECT o.id, {values} FROM o;",
        t=core_type, v=type_version, actor=actor_id, table=sql.Identifier(table),
        columns=sql.SQL(", ").join(map(sql.Identifier, columns)),
        values=sql.SQL(", ").join(v if isinstance(v, sql.Composable) else sql.Literal(v) for v in values))


def type_definition_sql(d, core_version, actor_id):
    """The statements that store one type definition."""
    fields = {"name": "name", "label": "label", "description": "description",
              "definition_version": "definitionVersion", "inherits_from": "inheritsFrom", "abstract": "abstract",
              "source_type": "sourceType", "target_type": "targetType",
              "targets_per_source": "targetsPerSource", "sources_per_target": "sourcesPerTarget"}
    out = [_object_and("type_definition", fields, [d.get(k) for k in fields.values()],
                       "TypeDefinition", core_version, actor_id)]
    out += _attributes_sql(d["name"], d.get("attributes", []))
    for i, r in enumerate(d.get("allowedDatasets", []), 1):
        out.append(_format("INSERT INTO plm.allowed_dataset (revision_type, dataset_type, relationship_type, "
                           "count, position)\nVALUES ({}, {}, {}, {}, {});",
                           d["name"], r["datasetType"], r["relationshipType"], r["count"], i))
    out.append(_definition_version_sql(d))
    return out


def audit_sql(action, actor_id, subject_table, subject_name, details, core_version):
    """The Audit Event for a change to a definition. `subject_table` holds the definition, by name."""
    return _object_and(
        "audit_event", ["action", "subject", "details"],
        [action, sql.SQL("(SELECT id FROM plm.{} WHERE name = {})").format(
            sql.Identifier(subject_table), sql.Literal(subject_name)), details],
        "AuditEvent", core_version, actor_id)


def view_sql(cat, item_type, replace=False):
    """The view that shows one Item type as a plain table, with a column for each attribute."""
    view = sql.Identifier("plm_types", view_name(item_type))
    casts = {"string": "text", "text": "text", "integer": "bigint", "decimal": "numeric",
             "boolean": "boolean", "date": "date", "dateTime": "timestamptz"}
    columns, comments, used = [], [], set(VIEW_COLUMNS)
    for _, a in cat.custom_attributes(cat.families[item_type][1]):
        column = snake(a["name"])
        while column in used:
            column = "attr_" + column
        used.add(column)
        if a["multiple"]:
            value = sql.SQL("m.values -> {}").format(sql.Literal(a["name"]))
        else:
            value = sql.SQL("(m.values ->> {})::" + casts.get(a["dataType"], "text")).format(sql.Literal(a["name"]))
        columns.append(sql.SQL(",\n       {} AS {}").format(value, sql.Identifier(column)))
        comments.append(_format("COMMENT ON COLUMN {}.{} IS {};", view, sql.Identifier(column),
                                a["description"] + (f" Unit: {a['unit']}." if a.get("unit") else "")))
    fixed = ["d.number", "d.name", "d.item_type", "d.revision", "d.revision_sequence", "d.state",
             "d.state_category", "d.released_at", "d.is_latest_released", "d.is_latest",
             "m.metadata_version", "d.item_id", "d.revision_id"]
    out = [_format("DROP VIEW {};", view)] if replace else []
    out.append(_format(
        "CREATE VIEW {} AS\nSELECT " + ", ".join(fixed) + "{}\n"
        "FROM plm.revision_detail d\nJOIN plm.revision_metadata m ON m.revision_id = d.revision_id\n"
        "WHERE d.item_type IN (SELECT plm.subtypes({}));", view, sql.Composed(columns), item_type))
    out.append(_format("COMMENT ON VIEW {} IS {};", view, "One row per revision. "
                       + cat.types[item_type]["description"]))
    return out + comments


def family_sql(cat, item_type):
    """Record which types form a family, and create its view."""
    revision, metadata = cat.families[item_type]
    return [_format("INSERT INTO plm.item_family (item_type, revision_type, metadata_set_type, view_name)\n"
                    "VALUES ({}, {}, {}, {});", item_type, revision, metadata, view_name(item_type)),
            *view_sql(cat, item_type)]


def script(title, statements):
    header = "\n".join("-- " + line for line in title.splitlines())
    return header + "\n\n" + "\n\n".join(statements) + "\n"


# ---------------------------------------------------------------------- plans

def _core_version(cat):
    return cat.types["Object"]["definitionVersion"]


def plan_item_type(cat, spec, actor_id):
    """A new Item type with its Revision type, Metadata Set type, and view."""
    definitions = family_definitions(cat, spec)
    name = spec["name"]
    new = Catalog({**cat.types, **{d["name"]: d for d in definitions}}, cat.dataset_types,
                  {**cat.families, name: (name + "Revision", name + "MetadataSet")}, cat.views)
    core = _core_version(cat)
    statements = [s for d in definitions for s in type_definition_sql(d, core, actor_id)]
    statements += family_sql(new, name)
    names = ", ".join(d["name"] for d in definitions)
    statements.append(audit_sql("create", actor_id, "type_definition", name, f"Created the types {names}.", core))
    summary = f"Create {names}, and the view plm_types.{view_name(name)}."
    return Plan(summary, definitions, script(summary, statements))


def _next_version(version):
    head, _, last = version.rpartition(".")
    if not last.isdigit():
        return version + ".1"
    return f"{head}.{int(last) + 1}" if head else f"{version}.1"


def plan_add_attributes(cat, item_type, attributes, actor_id):
    """Add attributes to an existing Item type of your own.

    The new attributes go on its Metadata Set type. Types derived from that one inherit
    them, so their definition versions go up too. Saved values are not touched.
    """
    problems = []
    if ":" not in item_type:
        raise DefinitionError([f"{item_type} belongs to the standard and cannot be changed. "
                               "Create a type derived from it instead."])
    if item_type not in cat.families:
        raise DefinitionError([f"'{item_type}' is not an Item type in this database."])
    if not attributes:
        raise DefinitionError(["List at least one attribute to add."])
    target = cat.families[item_type][1]
    affected = cat.subtypes(target)
    taken = {a["name"]: t for n in affected for t, a in cat.attributes(n)}
    clean = _check_attributes(cat, attributes, taken, problems)
    if problems:
        raise DefinitionError(problems)

    core, new_types, definitions, statements = _core_version(cat), dict(cat.types), [], []
    for name in affected:
        old = cat.types[name]
        d = {**old, "definitionVersion": _next_version(old["definitionVersion"])}
        if name == target:
            d["attributes"] = old.get("attributes", []) + clean
            statements += _attributes_sql(name, clean, len(old.get("attributes", [])) + 1)
        new_types[name] = d
        definitions.append(d)
        statements += [_format("UPDATE plm.type_definition SET definition_version = {} WHERE name = {};",
                               d["definitionVersion"], name), _definition_version_sql(d)]
    new = Catalog(new_types, cat.dataset_types, cat.families, cat.views)
    for family, (_, metadata) in cat.families.items():
        if metadata in affected:
            statements += view_sql(new, family, replace=True)
    added = ", ".join(a["name"] for a in clean)
    versions = ", ".join(f"{d['name']} is now version {d['definitionVersion']}" for d in definitions)
    statements.append(audit_sql("change", actor_id, "type_definition", target,
                                f"Added {added} to {target}. {versions}.", core))
    summary = f"Add {added} to {target}. {versions}."
    return Plan(summary, definitions, script(summary, statements))


def plan_relationship_type(cat, spec, actor_id):
    """A relationship type derived from an existing one, such as Has Drawing from Has Dataset."""
    problems = []
    parent_name = spec.get("parent") or ""
    _check_type_name(cat, spec.get("name"), problems)
    _check_text("The label", spec.get("label"), problems)
    _check_text("The description", spec.get("description"), problems)
    if not cat.is_a(parent_name, "Relationship"):
        problems.append(f"'{parent_name}' is not a relationship type.")
        raise DefinitionError(problems)
    parent = cat.types[parent_name]
    ends = {}
    for key, word in (("sourceType", "source"), ("targetType", "target")):
        ends[key] = spec.get(key) or parent.get(key) or ""
        if ends[key] not in cat.types:
            problems.append(f"The {word} type '{ends[key]}' does not exist.")
        elif parent.get(key) and not cat.is_a(ends[key], parent[key]):
            problems.append(f"The {word} type must be {parent[key]} or a type derived from it, "
                            f"because {parent_name} requires that.")
    for key in ("targetsPerSource", "sourcesPerTarget"):
        ends[key] = parent.get(key) or spec.get(key) or "0..*"
        if spec.get(key) and spec[key] != ends[key]:
            problems.append(f"{key} is {ends[key]} on {parent_name} and cannot be redefined.")
        if not COUNT.fullmatch(ends[key]):
            problems.append(f"{key}: '{ends[key]}' is not a count. Use a form such as 0..1, 1, 0..*, or 1..*.")
    attributes = _check_attributes(cat, spec.get("attributes") or [],
                                   {a["name"]: t for t, a in cat.attributes(parent_name)}, problems)
    if problems:
        raise DefinitionError(problems)
    d = {"name": spec["name"], "label": spec["label"].strip(), "inheritsFrom": parent_name, "abstract": False,
         "definitionVersion": "1.0", "description": spec["description"].strip(), "attributes": attributes, **ends}
    core = _core_version(cat)
    summary = f"Create the relationship type {d['name']}."
    return Plan(summary, [d], script(summary, type_definition_sql(d, core, actor_id) + [
        audit_sql("create", actor_id, "type_definition", d["name"], f"Created the type {d['name']}.", core)]))


def _plan_simple(cat, table, core_type, spec, fields, problems, actor_id):
    name = spec.get("name") or ""
    if not TYPE_NAME.fullmatch(name):
        problems.append(f"'{name}' is not a valid name. Use your prefix, a colon, and a name with no spaces "
                        "that starts with a capital letter, such as ex:PDF.")
    _check_text("The label", spec.get("label"), problems)
    _check_text("The description", spec.get("description"), problems)
    if problems:
        raise DefinitionError(problems)
    core = _core_version(cat)
    d = {"name": name, "label": spec["label"].strip(), "description": spec["description"].strip(),
         "definitionVersion": "1.0", **{k: spec[k] for k in fields.values()}}
    values = [d["name"], d["label"], d["description"], "1.0",
              *(_array(d[k]) if isinstance(d[k], list) else d[k] for k in fields.values())]
    summary = f"Create the {cat.types[core_type]['label']} {name}."
    return Plan(summary, [d], script(summary, [
        _object_and(table, ["name", "label", "description", "definition_version", *fields], values,
                    core_type, core, actor_id),
        audit_sql("create", actor_id, table, name, summary.replace("Create ", "Created ", 1), core)]))


def plan_dataset_type(cat, spec, actor_id):
    """A new kind of file, such as a STEP model."""
    problems = []
    if spec.get("name") in cat.dataset_types:
        problems.append(f"The Dataset type {spec['name']} already exists.")
    _check_text("The application", spec.get("application"), problems)
    extensions = spec.get("fileExtensions") or []
    if not extensions or not all(re.fullmatch(r"\.\S+", e) for e in extensions):
        problems.append("List at least one file extension, each starting with a dot, such as .step.")
    if spec.get("defaultRole") not in ("source", "derived"):
        problems.append("The default role must be source or derived.")
    return _plan_simple(cat, "dataset_type", "DatasetType", spec, {
        "application": "application", "file_extensions": "fileExtensions", "default_role": "defaultRole"},
        problems, actor_id)


def plan_lifecycle_state(cat, spec, actor_id):
    """A new lifecycle state, mapped to one of the three standard categories."""
    problems = []
    if spec.get("category") not in ("Working", "Released", "Obsolete"):
        problems.append("The category must be Working, Released, or Obsolete.")
    return _plan_simple(cat, "lifecycle_state", "LifecycleState", spec, {"category": "category"}, problems, actor_id)
