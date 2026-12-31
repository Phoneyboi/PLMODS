"""Import and export data in the standard's JSON format."""

import datetime as dt
import json
from decimal import Decimal

import psycopg
from psycopg import sql
from psycopg.types.json import Jsonb

from .catalog import Catalog, version_key
from .checks import check_export, export_catalog
from .database import ToolError, load_catalog
from .extend import (_definition_version_sql, _object_and, family_sql, type_definition_sql, view_name)
from .mapping import EXTRA_COLUMNS, JSON_ATTRIBUTES, LISTS, TABLES


class ImportProblem(ToolError):
    def __init__(self, problems):
        self.problems = problems
        super().__init__("\n".join(problems))


# --------------------------------------------------------------------- import

def import_export(conn, export, actor_id):
    """Load an export. Either all of it is loaded or none of it is. Returns a summary.

    IDs are kept. When an ID is already in use here, the incoming object gets a new one, as
    section 9.2 of the standard allows. A user with a login name that exists here, or a
    Dataset type or lifecycle state with the same definition, is matched to the existing one.
    """
    problems = check_export(export)
    if problems:
        raise ImportProblem(problems)
    try:
        with conn.transaction():
            return _import(conn, export, actor_id)
    except psycopg.errors.UniqueViolation as e:
        raise ImportProblem([f"The import clashes with data that is already here. {e.diag.message_detail}"]) from e
    except psycopg.errors.RaiseException as e:
        raise ImportProblem([e.diag.message_primary]) from e


def _import(conn, export, actor_id):
    conn.execute("SET CONSTRAINTS ALL DEFERRED")
    conn.execute("SET LOCAL plm.importing = 'on'")
    conn.execute("LOCK TABLE plm.object, plm.type_definition IN SHARE ROW EXCLUSIVE MODE")
    cat, incoming = load_catalog(conn), export_catalog(export)
    objects = export["objects"]

    existing, problems = _match_existing(conn, objects)
    if problems:
        raise ImportProblem(problems)
    # Move the ID counter past every incoming number, then find new IDs for the clashes.
    numbers = [int(o["id"]) for o in objects if o["id"].isascii() and o["id"].isdigit() and len(o["id"]) < 16]
    conn.execute("SELECT setval('plm.object_id_seq', greatest(nextval('plm.object_id_seq'), %s))",
                 [max(numbers, default=1)])
    taken = {r["id"] for r in conn.execute("SELECT id FROM plm.object WHERE id = ANY(%s)", [[o["id"] for o in objects]])}
    ids, renumbered = dict(existing), 0
    for o in objects:
        if o["id"] in taken and o["id"] not in existing:
            ids[o["id"]] = conn.execute("SELECT nextval('plm.object_id_seq')::text AS id").fetchone()["id"]
            renumbered += 1

    new_types, warnings = _import_types(conn, cat, incoming, export["typeDefinitions"], actor_id)
    rows = {}
    added = [o for o in objects if o["id"] not in existing]
    kinds = {o["id"]: o["type"] for o in objects}
    for o in added:
        _collect(rows, _remap(o, incoming, ids, kinds), incoming)
    order = ["object", *(t for t, _ in TABLES.values() if t != "object"), *(t for t, _, _ in LISTS.values())]
    for table in order:
        if rows.get(table):
            columns = list(rows[table][0])
            statement = sql.SQL("INSERT INTO plm.{} ({}) VALUES ({})").format(
                sql.Identifier(table), sql.SQL(", ").join(map(sql.Identifier, columns)),
                sql.SQL(", ").join([sql.Placeholder()] * len(columns)))
            with conn.cursor() as cur:
                cur.executemany(statement, [list(r.values()) for r in rows[table]])
    if added or new_types:
        subject = ids.get(added[0]["id"], added[0]["id"]) if added else conn.execute(
            "SELECT id FROM plm.type_definition WHERE name = %s", [new_types[0]]).fetchone()["id"]
        conn.execute(_object_and("audit_event", ["action", "subject", "details"], [
            "create", subject, f"Imported {len(added)} objects and {len(new_types)} type definitions from "
                               f"{export['organization']}."],
            "AuditEvent", cat.types["Object"]["definitionVersion"], actor_id))
    return {"objects": len(added), "matched": len(existing), "renumbered": renumbered,
            "types": new_types, "warnings": warnings}


def _match_existing(conn, objects):
    """Incoming users, Dataset types, and lifecycle states that this database already has."""
    matched, problems = {}, []
    logins = {r["login_name"]: r["id"] for r in conn.execute("SELECT id, login_name FROM plm.app_user")}
    for o in objects:
        if o["coreType"] == "User" and o["loginName"] in logins:
            matched[o["id"]] = logins[o["loginName"]]
        elif o["coreType"] in ("DatasetType", "LifecycleState"):
            table, columns = TABLES[o["coreType"]]
            row = conn.execute(sql.SQL("SELECT * FROM plm.{} WHERE name = %s").format(sql.Identifier(table)),
                               [o["name"]]).fetchone()
            if row and all(row[c] == o[a] for a, c in columns.items()):
                matched[o["id"]] = row["id"]
            elif row:
                problems.append(f"{o['name']} is already defined here in a different way.")
    return matched, problems


def _import_types(conn, cat, incoming, definitions, actor_id):
    """Add the types that are new here. A type that exists must have the same definition."""
    core = cat.types["Object"]["definitionVersion"]
    problems, new, old_versions = [], [], []
    for d in definitions:
        if incoming.types[d["name"]] is not d:
            old_versions.append(d)
        elif d["name"] not in cat.types:
            new.append(d)
        elif _tidy(cat.types[d["name"]]) != _tidy(d):
            problems.append(f"The type {d['name']} is already defined here in a different way.")
    if problems:
        raise ImportProblem(problems)
    names = {d["name"] for d in new}
    for d in new:
        for statement in type_definition_sql(d, core, actor_id):
            conn.execute(statement)
    for d in old_versions:
        if d["name"] in names:
            conn.execute(_definition_version_sql(d))
    merged = Catalog({**cat.types, **{d["name"]: d for d in new}}, cat.dataset_types, cat.families, cat.views)
    warnings = []
    for name in sorted((n for n in names if merged.is_a(n, "Item")), key=lambda n: len(merged.chain(n))):
        pair = (name + "Revision", name + "MetadataSet")
        if not (merged.is_a(pair[0], "ItemRevision") and merged.is_a(pair[1], "ItemMetadataSet")):
            warnings.append(f"No view was made for {name}, because {pair[0]} and {pair[1]} are not both defined. "
                            "The tools find the matching types by those names.")
        elif view_name(name) in merged.views:
            warnings.append(f"No view was made for {name}, because plm_types.{view_name(name)} already exists.")
        else:
            merged.families[name] = pair
            merged.views.add(view_name(name))
            for statement in family_sql(merged, name):
                conn.execute(statement)
    return [d["name"] for d in new], warnings


def _tidy(definition):
    return {k: v for k, v in definition.items() if v not in (None, [])}


def _remap(o, cat, ids, kinds):
    """A copy of an object with its own ID and every reference changed to the IDs used here."""
    if not ids:
        return o
    swap = lambda v: [ids.get(x, x) for x in v] if isinstance(v, list) else ids.get(v, v)
    kind = kinds[o["versionedObject"]] if o["coreType"] == "MetadataSetVersion" else o["type"]
    o = {**o, "id": swap(o["id"])}
    names = [a["name"] for _, a in cat.attributes(o["type"]) if a["dataType"].startswith("reference:")]
    if o["coreType"] == "AuditEvent":
        names.append("subject")
    for name in names:
        if name in o:
            o[name] = swap(o[name])
    if "values" in o:
        references = {a["name"] for _, a in cat.custom_attributes(kind) if a["dataType"].startswith("reference:")}
        o["values"] = {k: swap(v) if k in references else v for k, v in o["values"].items()}
    return o


def _collect(rows, o, cat):
    for t in cat.chain(o["coreType"]):
        if t in TABLES:
            table, columns = TABLES[t]
            row = {} if t == "Object" else {"id": o["id"]}
            for attribute, column in columns.items():
                value = o.get(attribute)
                row[column] = Jsonb(value) if attribute in JSON_ATTRIBUTES and value is not None else value
            if t == "Object":
                row["core_type"] = o["coreType"]
            for column, attribute in EXTRA_COLUMNS.get(t, {}).items():
                row[column] = o[attribute]
            rows.setdefault(table, []).append(row)
        for (core, attribute), (table, owner, member) in LISTS.items():
            if core == t:
                rows.setdefault(table, []).extend(
                    {owner: o["id"], member: v, "position": i} for i, v in enumerate(o.get(attribute, []), 1))


# --------------------------------------------------------------------- export

def _plain(value):
    if isinstance(value, dt.datetime):
        return value.astimezone(dt.timezone.utc).isoformat().replace("+00:00", "Z")
    if isinstance(value, Decimal):
        return int(value) if value == value.to_integral_value() else float(value)
    return value


def export_database(conn, organization, actor_id):
    """Everything in the database as one export. Raises ImportProblem if the result is not valid."""
    if not (organization or "").strip():
        raise ToolError("Enter the name of the organization that owns the data.")
    with conn.transaction():
        conn.execute("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ, READ ONLY")
        cat = load_catalog(conn)
        objects = {}
        for r in conn.execute("SELECT * FROM plm.object WHERE core_type <> 'TypeDefinition' "
                              "ORDER BY created_at, length(id), id"):
            objects[r["id"]] = {"id": r["id"], "type": r["type"], "coreType": r["core_type"],
                                "typeVersion": r["type_version"], "createdBy": r["created_by"],
                                "createdAt": _plain(r["created_at"])}
        for table, columns in TABLES.values():
            if table == "object":
                continue
            for r in conn.execute(sql.SQL("SELECT * FROM plm.{}").format(sql.Identifier(table))):
                objects[r["id"]].update({a: _plain(r[c]) for a, c in columns.items() if r[c] is not None})
        for (_, attribute), (table, owner, member) in LISTS.items():
            for r in conn.execute(sql.SQL("SELECT {o} AS o, {m} AS m FROM plm.{t} ORDER BY {o}, position").format(
                    o=sql.Identifier(owner), m=sql.Identifier(member), t=sql.Identifier(table))):
                objects[r["o"]].setdefault(attribute, []).append(r["m"])
        # Every version of each derived type, because saved values follow the version they name.
        definitions = [r["definition"] for r in conn.execute(
            "SELECT definition FROM plm.type_definition_version WHERE type_name LIKE '%:%'")]
        order = {n: i for i, n in enumerate(cat.types)}
        definitions.sort(key=lambda d: (order[d["name"]], version_key(d["definitionVersion"])))
    export = {
        "format": "plm-ods-export", "formatVersion": cat.types["Object"]["definitionVersion"],
        "organization": organization.strip(), "exportedAt": _plain(dt.datetime.now(dt.timezone.utc).replace(microsecond=0)),
        "exportedBy": actor_id, "scope": "Everything in the database.",
        "typeDefinitions": definitions, "objects": list(objects.values())}
    problems = check_export(export)
    if problems:
        raise ImportProblem(["The data in this database does not make a valid export.", *problems])
    return export


def read_file(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)
