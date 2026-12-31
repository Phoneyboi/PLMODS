"""Pull data out. Each query is a file in sql/queries, so you can read it, copy it, or add your own."""

import json
import re

from .catalog import SQL
from .database import ToolError, load_catalog
from .exchange import plain_number
from .extend import literal, name_literal

QUERIES = SQL / "queries"

# Parameters that a query accepts and what they are when you leave them out.
DEFAULTS = {
    "find_items": {"search": "", "item_type": None},
    "revisions": {"number": None},
    "structure": {"number": None, "revision": None, "rule": "latestReleased"},
    "where_used": {"number": None, "max_level": None},
    "datasets": {"number": None, "revision": None},
    "history": {"number": None},
    "baselines": {"number": None},
    "baseline_entries": {"baseline_id": None},
}
RULES = {"latestReleased": "is_latest_released", "latest": "is_latest"}


def _fill(name, params):
    unknown = set(params) - set(DEFAULTS[name])
    if unknown:
        raise ToolError(f"The query {name} has no parameter {', '.join(sorted(unknown))}.")
    if params.get("rule", "latest") not in RULES:
        raise ToolError("The rule must be latestReleased or latest.")
    return {**DEFAULTS[name], **params}


def run(conn, name, **params):
    """The rows of one query, as a list of dictionaries."""
    rows = conn.execute((QUERIES / f"{name}.sql").read_text(encoding="utf-8"), _fill(name, params))
    return [{k: plain_number(v) for k, v in r.items()} for r in rows]


def as_sql(name, **params):
    """The same query with its values filled in, ready to paste into any SQL tool."""
    values = _fill(name, params)
    return re.sub(r":(\w+)", lambda m: literal(values[m[1]]), (QUERIES / f"{name}.sql").read_text(encoding="utf-8"))


def type_table(conn, item_type):
    """Every revision of one Item type, from its view, and the SQL that reads it."""
    row = conn.execute("SELECT view_name FROM item_family WHERE item_type = ?", [item_type]).fetchone()
    if not row:
        raise ToolError(f"'{item_type}' is not an Item type with a view in this database.")
    statement = f"SELECT * FROM {name_literal(row['view_name'])} ORDER BY number, revision_sequence"
    return conn.execute(statement).fetchall(), statement


def resolved_view(conn, number, revision=None, rule="latestReleased"):
    """One revision and all its data as a single record, as described in section 8.2 of the standard."""
    if rule not in RULES:
        raise ToolError("The rule must be latestReleased or latest.")
    where = "d.revision = :revision" if revision else f"d.{RULES[rule]}"
    d = conn.execute(
        "SELECT d.*, a.name AS released_by_name, m.metadata_set_type, m.metadata_version, m.attribute_values "
        "FROM revision_detail d LEFT JOIN actor a ON a.id = d.released_by "
        "JOIN revision_metadata m ON m.revision_id = d.revision_id "
        f"WHERE d.number = :number AND {where}", {"number": number, "revision": revision}).fetchone()
    if not d:
        raise ToolError(f"Item {number} has no revision that matches.")
    values = json.loads(d["attribute_values"])
    metadata = [{"name": a["name"], "value": values[a["name"]], **({"unit": a["unit"]} if a.get("unit") else {}),
                 "definedBy": t, "description": a["description"]}
                for t, a in load_catalog(conn).custom_attributes(d["metadata_set_type"]) if a["name"] in values]
    released = {"releasedBy": d["released_by_name"], "releasedAt": d["released_at"]} if d["released_at"] else {}
    tree = run(conn, "structure", number=number, revision=d["revision"], rule=rule)
    bom = [{"findNumber": r["find_number"], "number": r["number"], "name": r["name"], "revision": r["revision"],
            "quantity": plain_number(r["quantity"]), "unit": r["unit"], **({"problem": r["problem"]} if r["problem"] else {})}
           for r in tree if r["level"] == 1]
    return {
        "view": "resolved", "selectionRule": rule,
        "item": {"id": d["item_id"], "type": d["item_type"], "number": d["number"], "name": d["name"]},
        "revision": {"id": d["revision_id"], "label": d["revision"], "sequence": d["revision_sequence"],
                     "state": d["state"], "stateCategory": d["state_category"], **released},
        "metadataVersion": d["metadata_version"], "metadata": metadata,
        "datasets": [{**r, "files": json.loads(r["files"])}
                     for r in run(conn, "datasets", number=number, revision=d["revision"])],
        "bom": bom or None,
        "usedIn": [{"number": r["number"], "revision": r["revision"], "quantity": plain_number(r["quantity"]),
                    "unit": r["unit"]} for r in run(conn, "where_used", number=number, max_level=1)]}


def to_json(value):
    return json.dumps(value, indent=2, ensure_ascii=False)
