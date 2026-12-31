"""Type definitions, and questions about them. This module does not touch the database."""

import datetime as dt
import json
from pathlib import Path

STANDARD = Path(__file__).resolve().parents[2] / "standard"
SQL = Path(__file__).resolve().parents[1] / "sql"


def core_definitions():
    """The standard's own type definitions, by name."""
    data = json.loads((STANDARD / "core-types.json").read_text(encoding="utf-8"))
    return {d["name"]: d for d in data["typeDefinitions"]}


def version_key(version):
    """Sort key for a version such as 1.10, which comes after 1.9."""
    return [(0, int(p), "") if p.isdigit() else (1, 0, p) for p in version.split(".")]


class Catalog:
    """All the types that exist in one place, such as a database or an export."""

    def __init__(self, types, dataset_types=(), families=None, views=()):
        self.types = dict(types)
        self.dataset_types = set(dataset_types)
        self.families = dict(families or {})  # item type: (revision type, metadata set type)
        self.views = set(views)

    def chain(self, name):
        """The type, its parent, and so on up to Object."""
        found = []
        while name:
            if name in found:
                raise ValueError(f"{found[0]} inherits from itself.")
            if name not in self.types:
                raise ValueError(f"The type {name} is not defined.")
            found.append(name)
            name = self.types[name].get("inheritsFrom")
        return found

    def is_a(self, name, ancestor):
        return name in self.types and ancestor in self.chain(name)

    def core_type(self, name):
        """The nearest type that belongs to the standard. Its names have no prefix."""
        return next(n for n in self.chain(name) if ":" not in n)

    def attributes(self, name):
        """Every attribute, inherited ones first, as (type that defines it, definition)."""
        return [(t, a) for t in reversed(self.chain(name)) for a in self.types[t].get("attributes", [])]

    def custom_attributes(self, name):
        """The attributes whose values are kept in the `values` map."""
        core = {"Object", "VersionedObject", "Version"}
        if self.is_a(name, "Relationship"):
            return [(t, a) for t, a in self.attributes(name) if ":" in t]
        return [(t, a) for t, a in self.attributes(name) if t not in core]

    def subtypes(self, name):
        """The type and everything derived from it, parents first."""
        found = [n for n in self.types if self.is_a(n, name)]
        return sorted(found, key=lambda n: len(self.chain(n)))

    def allowed_datasets(self, revision_type):
        """The Dataset rules of a revision type, with the ones it inherits."""
        return [r for t in reversed(self.chain(revision_type)) for r in self.types[t].get("allowedDatasets", [])]


def value_problem(attribute, value):
    """Why a value does not fit an attribute definition, or None when it does."""
    if attribute["multiple"]:
        if not isinstance(value, list):
            return "must be a list"
        return next((p for v in value if (p := value_problem({**attribute, "multiple": False}, v))), None)
    kind = attribute["dataType"]
    number = isinstance(value, (int, float)) and not isinstance(value, bool)
    ok = True
    if kind == "string":
        ok = isinstance(value, str) and "\n" not in value
    elif kind == "text" or kind.startswith("reference:"):
        ok = isinstance(value, str)
    elif kind == "integer":
        ok = number and value == int(value)
    elif kind == "decimal":
        ok = number
    elif kind == "boolean":
        ok = isinstance(value, bool)
    elif kind in ("date", "dateTime"):
        try:
            if kind == "date":
                dt.date.fromisoformat(value)
            else:
                ok = dt.datetime.fromisoformat(value).tzinfo is not None
        except (TypeError, ValueError):
            ok = False
    if not ok:
        return f"{value!r} is not a valid {kind}"
    if attribute.get("allowedValues") and value not in attribute["allowedValues"]:
        return f"{value!r} is not one of the allowed values"
    return None
