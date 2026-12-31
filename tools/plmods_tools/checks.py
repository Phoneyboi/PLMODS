"""Check an export: first against the JSON Schema, then the six checks in section 9.3 of the standard."""

import json
from collections import Counter, defaultdict

from jsonschema import Draft202012Validator

from .catalog import STANDARD, Catalog, core_definitions, value_problem, version_key


def export_catalog(export):
    """The types an export uses. When a type is listed in several versions, the newest is current."""
    types = core_definitions()
    for d in sorted(export["typeDefinitions"], key=lambda d: version_key(d["definitionVersion"])):
        types[d["name"]] = d
    return Catalog(types, [o["name"] for o in export["objects"] if o["coreType"] == "DatasetType"])


def check_export(export):
    """Every problem found, as a list of sentences. An empty list means the export is valid."""
    schema = json.loads((STANDARD / "export.schema.json").read_text(encoding="utf-8"))
    errors = [f"{'/'.join(map(str, e.absolute_path)) or 'export'}: {e.message[:300]}"
              for e in Draft202012Validator(schema).iter_errors(export)]
    if errors:
        return errors
    try:
        cat = export_catalog(export)
        core = core_definitions()
        problems = [f"The type {d['name']} uses a name that belongs to the standard." for d in
                    export["typeDefinitions"] if ":" not in d["name"] or d["name"] in core]
        for name in cat.types:
            cat.chain(name)
        for o in export["objects"]:
            if o["type"] not in cat.types:
                problems.append(f"Object {o['id']} has the type {o['type']}, which is not defined.")
    except ValueError as e:
        return [str(e)]
    return problems or _Checker(export, cat).run()


def _in_range(count, limit):
    low, _, high = limit.partition("..")
    return int(low) <= count and (high == "*" or count <= int(high or low))


class _Checker:
    def __init__(self, export, cat):
        self.export, self.cat = export, cat
        self.objects = {o["id"]: o for o in export["objects"]}
        self.problems = []
        self.is_a_cache = {}

    def is_a(self, obj_id, wanted):
        obj = self.objects.get(obj_id)
        if obj is None:
            return False
        key = (obj["type"], wanted)
        if key not in self.is_a_cache:
            self.is_a_cache[key] = self.cat.is_a(*key)
        return self.is_a_cache[key]

    def of(self, core_type):
        return [o for o in self.objects.values() if self.is_a(o["id"], core_type)]

    def run(self):
        ids = Counter(o["id"] for o in self.export["objects"])
        self.problems += [f"The ID {i} appears {n} times." for i, n in ids.items() if n > 1]
        if self.problems:
            return self.problems
        for check in (self.references, self.core_types, self.values, self.link_counts):
            check()
        if not self.problems:  # the remaining checks follow references, so those must be sound
            self.releases()
            self.baselines()
            self.loops()
        return self.problems

    def references(self):
        if not self.is_a(self.export["exportedBy"], "Actor"):
            self.problems.append("exportedBy does not name a user or AI agent in the export.")
        for o in self.objects.values():
            for _, a in self.cat.attributes(o["type"]):
                if a["dataType"].startswith("reference:") and a["name"] in o:
                    values = o[a["name"]] if a["multiple"] else [o[a["name"]]]
                    self._refer(o, a["name"], values, a["dataType"][10:])
            if self.is_a(o["id"], "Relationship"):
                d = self.cat.types[o["type"]]
                self._refer(o, "source", [o["source"]], d.get("sourceType") or "Object")
                self._refer(o, "target", [o["target"]], d.get("targetType") or "Object")

    def _refer(self, o, name, ids, wanted):
        for i in ids:
            if not self.is_a(i, wanted):
                self.problems.append(f"Object {o['id']}: {name} is {i}, which is not a {wanted} in the export.")

    def core_types(self):
        for o in self.objects.values():
            if self.cat.types[o["type"]].get("abstract"):
                self.problems.append(f"Object {o['id']} has the abstract type {o['type']}.")
            if self.cat.core_type(o["type"]) != o["coreType"]:
                self.problems.append(f"Object {o['id']}: coreType should be {self.cat.core_type(o['type'])}.")

    def values(self):
        for v in self.of("MetadataSetVersion"):
            if v["versionedObject"] in self.objects:
                kind = self.objects[v["versionedObject"]]["type"]
                current = v["valuesTypeVersion"] == self.cat.types[kind]["definitionVersion"]
                self._values(v, kind, v["values"], current)
        for r in self.of("Relationship"):
            self._values(r, r["type"], r.get("values", {}), True)

    def _values(self, o, kind, values, current):
        attributes = {a["name"]: a for _, a in self.cat.custom_attributes(kind)}
        for name, value in values.items():
            if name not in attributes:
                self.problems.append(f"Object {o['id']}: {name} is not an attribute of {kind}.")
            elif p := value_problem(attributes[name], value):
                self.problems.append(f"Object {o['id']}: {name}: {p}.")
            elif attributes[name]["dataType"].startswith("reference:"):
                self._refer(o, name, value if attributes[name]["multiple"] else [value],
                            attributes[name]["dataType"][10:])
        # Values saved under an earlier definition may lack an attribute that became required later.
        if current:
            self.problems += [f"Object {o['id']}: the required attribute {n} has no value."
                              for n, a in attributes.items() if a["required"] and values.get(n) in (None, "", [])]

    def link_counts(self):
        links = self.of("Relationship")
        for name, d in self.cat.types.items():
            if not d.get("sourceType") or not d.get("targetType"):
                continue
            mine = [r for r in links if self.is_a(r["id"], name)]
            for end, other, kind, limit in (
                    ("source", "target", d["sourceType"], d.get("targetsPerSource")),
                    ("target", "source", d["targetType"], d.get("sourcesPerTarget"))):
                # A derived link type narrows its parent, so its own minimum applies only where it is used.
                counts = Counter(r[end] for r in mine)
                pool = [o["id"] for o in self.of(kind)] if ":" not in name else list(counts)
                for i in pool:
                    if limit and not _in_range(counts[i], limit):
                        self.problems.append(f"Object {i} has {counts[i]} {name} links as {end}. "
                                             f"The definition allows {limit}.")
        used = defaultdict(Counter)
        for r in self.of("HasDataset"):
            if (d := self.objects.get(r["target"])) and d.get("datasetType") in self.objects:
                used[r["source"]][(self.objects[d["datasetType"]]["name"], r["type"])] += 1
        for r in self.of("ItemRevision"):
            rules = {(x["datasetType"], x["relationshipType"]): x["count"]
                     for x in self.cat.allowed_datasets(r["type"])}
            for key in (set(rules) | set(used[r["id"]])) if rules else ():
                count, limit = used[r["id"]][key], rules.get(key, "0")
                if not _in_range(count, limit):
                    self.problems.append(f"Revision {r['id']} has {count} Datasets of type {key[0]} through "
                                         f"{key[1]}. {r['type']} allows {limit}.")

    def releases(self):
        latest, owner = {}, {}
        for v in self.of("Version"):
            held = latest.get(v["versionedObject"])
            if held is None or v["versionNumber"] > held["versionNumber"]:
                latest[v["versionedObject"]] = v
        content = defaultdict(set)
        for kind in ("HasMetadataSet", "HasDataset", "HasBOM"):
            for r in self.of(kind):
                content[r["source"]].add(r["target"])
                owner[r["target"]] = r["source"]
        records = {r["itemRevision"]: r for r in self.of("ReleaseRecord")}
        for r in self.of("ItemRevision"):
            released = self.objects[r["lifecycleState"]]["category"] == "Released" or "releasedAt" in r
            if not released:
                continue
            if r["id"] not in records:
                self.problems.append(f"Revision {r['id']} is released but has no Release Record.")
                continue
            rec = records[r["id"]]
            named = {rec["metadataSetVersion"], *rec.get("datasetVersions", []),
                     *([rec["bomVersion"]] if "bomVersion" in rec else [])}
            newest = {latest[c]["id"] for c in content[r["id"]] if c in latest}
            if named != newest:
                self.problems.append(f"The Release Record of revision {r['id']} does not name the latest version "
                                     "of all its content.")
        self.records, self.latest = records, latest

    def baselines(self):
        lines, entries, children = defaultdict(set), defaultdict(list), defaultdict(list)
        for x in self.of("BOMLine"):
            lines[x["source"]].add(x["id"])
        for e in self.of("BaselineEntry"):
            entries[e["baseline"]].append(e)
            if "parentEntry" in e:
                children[e["parentEntry"]].append(e)
        for b in self.of("Baseline"):
            tops = [e for e in entries[b["id"]] if "parentEntry" not in e]
            if len(tops) != 1 or tops[0]["itemRevision"] != b["itemRevision"]:
                self.problems.append(f"Baseline {b['id']} needs one top-level entry for its own revision.")
            for e in entries[b["id"]]:
                bom = e.get("bomVersion") or self.records.get(e["itemRevision"], {}).get("bomVersion")
                found = sorted(c.get("bomLine", "") for c in children[e["id"]])
                if found != sorted(lines[bom] if bom else []):
                    self.problems.append(f"Baseline {b['id']}: entry {e['id']} does not have one entry below it "
                                         "for each BOM line.")
                if "bomLine" in e and self.objects[e["bomLine"]]["target"] != \
                        self.objects[e["itemRevision"]]["item"]:
                    self.problems.append(f"Baseline {b['id']}: entry {e['id']} names a revision of the wrong part.")

    def loops(self):
        """B-3: a part must not contain itself, looking at the current BOM of every revision."""
        below = defaultdict(set)
        bom_revision = {r["target"]: r["source"] for r in self.of("HasBOM")}
        for x in self.of("BOMLine"):
            bom = self.objects[x["source"]]["versionedObject"]
            if self.latest[bom]["id"] == x["source"] and bom in bom_revision:
                below[self.objects[bom_revision[bom]]["item"]].add(x["target"])
        done, active = set(), set()
        for start in list(below):
            stack = [(start, iter(below[start]))] if start not in done else []
            active = {start}
            while stack:
                item, rest = stack[-1]
                child = next(rest, None)
                if child is None:
                    stack.pop()
                    active.discard(item)
                    done.add(item)
                elif child in active:
                    self.problems.append(f"Part {child} contains itself.")
                    return
                elif child not in done:
                    active.add(child)
                    stack.append((child, iter(below.get(child, ()))))
