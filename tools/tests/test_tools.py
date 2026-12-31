"""Run from the tools folder with `python -m pytest tests`. Each test makes its own database file."""

import copy
import json
import re
import sqlite3

import pytest

from plmods_tools import build_core_sql, database, exchange, extend, mapping, queries
from plmods_tools.__main__ import main, make_demo
from plmods_tools.catalog import SQL, STANDARD, Catalog, core_definitions
from plmods_tools.checks import check_export

SAMPLE = exchange.read_file(STANDARD / "sample-export.json")
FASTENER = exchange.read_file(SQL.parent / "examples" / "fastener.json")


@pytest.fixture
def new_database(tmp_path):
    made = []

    def make():
        file = tmp_path / f"{len(made)}.db"
        made.append(database.connect(file, create=True))
        database.create_tables(made[-1], "hutch", "Test User")
        return made[-1]
    yield make
    for conn in made:
        # References must hold after every test, including the ones that check a refusal.
        assert conn.execute("PRAGMA foreign_key_check").fetchall() == []
        assert conn.execute("SELECT importing FROM tool_state").fetchone() == {"importing": 0}
        conn.close()


def file_of(conn):
    return conn.execute("PRAGMA database_list").fetchone()["file"]


@pytest.fixture
def db(new_database):
    return new_database()


@pytest.fixture
def loaded(db):
    exchange.import_export(db, SAMPLE, "1")
    return db


def create(conn, plan_function, *args):
    plan = plan_function(database.load_catalog(conn), *args, "1")
    extend.apply(conn, plan)
    return plan


def core_catalog():
    return Catalog(core_definitions(), ["ex:PDF"],
                   {n: (n + "Revision", n + "MetadataSet") for n in ("Part", "Document")}, ["type_part", "type_document"])


def richer_sample():
    """The sample, plus the kinds of object it lacks: work in progress, a document, and link values."""
    e = copy.deepcopy(SAMPLE)
    e["typeDefinitions"].append({
        "name": "ex:CheckedAgainst", "label": "Checked against", "inheritsFrom": "Relationship", "abstract": False,
        "definitionVersion": "1.0", "description": "A review link.", "sourceType": "DocumentRevision",
        "targetType": "PartRevision", "attributes": [
            {"name": "score", "dataType": "decimal", "required": True, "multiple": False, "description": "Result."},
            {"name": "reviewer", "dataType": "reference:User", "required": False, "multiple": False,
             "description": "Who checked it."}]})
    state = next(o["id"] for o in e["objects"] if o.get("category") == "Working")
    base = {"typeVersion": "0.1.0", "createdBy": "1003", "createdAt": "2026-11-05T07:00:00.250000Z"}

    def add(id, type, core=None, **values):
        e["objects"].append({"id": id, "type": type, "coreType": core or type, **base, **values})
    add("D1", "Document", number="TP-0042", name="Cycle Test")
    add("D2", "DocumentRevision", item="D1", revisionLabel="A", revisionSequence=1, lifecycleState=state)
    add("D3", "DocumentMetadataSet", checkedOutBy="1003", checkedOutAt="2026-11-05T07:30:00Z")
    add("D4", "HasMetadataSet", source="D2", target="D3")
    add("D5", "MetadataSetVersion", versionedObject="D3", versionNumber=1, valuesTypeVersion="0.1.0",
        values={"description": "Line 1\nLine 2"})
    add("D6", "Describes", source="D2", target="1057")
    add("D7", "ex:CheckedAgainst", "Relationship", source="D2", target="1058",
        values={"score": 0.75, "reviewer": "1001"})
    return e


# ------------------------------------------------------------ without a database

def test_core_sql_is_up_to_date():
    assert (SQL / "core_definitions.sql").read_text(encoding="utf-8") == build_core_sql.build()


def test_every_attribute_of_the_standard_is_stored():
    for name, d in core_definitions().items():
        if name in ("Definition", "TypeDefinition", "AttributeDefinition") or name.endswith("MetadataSet"):
            continue  # stored in the definition tables, and in the values of a Metadata Set Version
        stored = set(mapping.TABLES.get(name, ("", {}))[1]) | {a for t, a in mapping.LISTS if t == name}
        assert {a["name"] for a in d["attributes"]} <= stored, name


def test_sample_is_valid():
    assert check_export(SAMPLE) == []
    assert check_export(richer_sample()) == []


def find(e, **match):
    return next(o for o in e["objects"] if all(o.get(k) == v for k, v in match.items()))


@pytest.mark.parametrize("change, message", [
    (lambda e: e["objects"].append(e["objects"][0]), "appears 2 times"),
    (lambda e: find(e, id="1074").update(target="1035"), "not a Part"),
    (lambda e: find(e, id="1091").update(coreType="DocumentRevision"), "coreType should be PartRevision"),
    (lambda e: find(e, id="1107")["values"].pop("defaultUnit"), "defaultUnit has no value"),
    (lambda e: find(e, id="1107")["values"].update(mass="heavy"), "not a valid decimal"),
    (lambda e: find(e, id="1107")["values"].update(color="red"), "not an attribute"),
    (lambda e: e["objects"].remove(find(e, id="1026")), "0 HasMetadataSet links"),
    (lambda e: find(e, id="1030").update(type="ex:HasDrawing"), "allows 0"),
    (lambda e: e["objects"].remove(find(e, type="ReleaseRecord", itemRevision="1035")), "no Release Record"),
    (lambda e: e["objects"].remove(find(e, id="1089")), "one entry below it"),
    (lambda e: find(e, id="1074").update(target="1057"), "contains itself"),
])
def test_broken_exports_are_caught(change, message):
    e = copy.deepcopy(SAMPLE)
    change(e)
    assert message in "\n".join(check_export(e))


def test_new_item_type_makes_the_whole_family():
    item, revision, metadata = extend.family_definitions(core_catalog(), FASTENER)
    assert (item["name"], item["inheritsFrom"], item["attributes"]) == ("ex:Fastener", "Part", [])
    assert (revision["name"], revision["inheritsFrom"]) == ("ex:FastenerRevision", "PartRevision")
    assert (metadata["name"], metadata["inheritsFrom"]) == ("ex:FastenerMetadataSet", "PartMetadataSet")
    assert [a["name"] for a in metadata["attributes"]] == ["threadSize", "length", "driveType"]


def attribute(**changes):
    return {"attributes": [{"name": "size", "dataType": "string", "description": "Size.", **changes}]}


@pytest.mark.parametrize("change, message", [
    ({"name": "Fastener"}, "not a valid type name"),
    ({"name": "ex:FastenerRevision"}, "Leave Revision or MetadataSet off"),
    ({"description": " "}, "description is missing"),
    ({"parent": "Item"}, "does not accept one"),
    ({"parent": "Dataset"}, "not an Item type"),
    (attribute(name="defaultUnit"), "cannot be redefined"),
    (attribute(name="Thread size"), "letters and digits only"),
    (attribute(description=""), "description is missing"),
    (attribute(dataType="decimal"), "state its unit"),
    (attribute(unit="mm"), "not a number"),
    (attribute(dataType="number"), "not a data type"),
    (attribute(dataType="reference:ex:Nothing"), "does not exist"),
    (attribute(allowedValues=["a"], example="b"), "not one of the allowed values"),
    ({"attributes": attribute()["attributes"] * 2}, "listed twice"),
    ({"allowedDatasets": [{"datasetType": "ex:DWG"}]}, "does not exist"),
    ({"allowedDatasets": [{"datasetType": "ex:PDF", "relationshipType": "HasBOM"}]}, "is not Has Dataset"),
    ({"allowedDatasets": [{"datasetType": "ex:PDF", "count": "many"}]}, "not a count"),
])
def test_rules_for_new_types(change, message):
    with pytest.raises(extend.DefinitionError, match=re.escape(message)):
        extend.family_definitions(core_catalog(), {**FASTENER, **change})


# --------------------------------------------------------------- with a database

def test_round_trip_keeps_every_object(db):
    source = richer_sample()
    result = exchange.import_export(db, source, "1")
    assert (result["objects"], result["renumbered"], result["warnings"]) == (len(source["objects"]), 0, [])
    out = exchange.export_database(db, "Example Hinge Company", "1")
    exported = {o["id"]: o for o in out["objects"]}
    for o in source["objects"]:
        expected = {**o, "createdAt": o["createdAt"]}
        assert exported[o["id"]] == expected
    assert out["typeDefinitions"] == source["typeDefinitions"]


def test_resolved_view_matches_the_standard(loaded):
    text = (STANDARD / "README.md").read_text(encoding="utf-8")
    expected = json.loads(text.split("## 8.2 The resolved view")[1].split("```json")[1].split("```")[0])
    assert queries.resolved_view(loaded, "100102") == expected


def test_queries_on_the_hinge(loaded):
    rows = queries.run(loaded, "structure", number="100100")
    assert [(r["number"], r["revision"], r["quantity"]) for r in rows] == [
        ("100100", "A", None), ("100101", "A", 2), ("100102", "B", 1)]
    baseline = queries.run(loaded, "baselines", number="100100")[0]
    rows = queries.run(loaded, "baseline_entries", baseline_id=baseline["id"])
    assert [(r["number"], r["revision"]) for r in rows] == [("100100", "A"), ("100101", "A"), ("100102", "A")]
    assert [r["number"] for r in queries.run(loaded, "where_used", number="100102")] == ["100100"]
    assert [r["revision"] for r in queries.run(loaded, "revisions", number="100102")] == ["B", "A"]
    assert [r["number"] for r in queries.run(loaded, "find_items", search="pin", item_type="Part")] == ["100102"]
    assert any("Two digits were swapped" in r["details"] or "0.081" in r["details"]
               for r in queries.run(loaded, "history", number="100102") if r["details"])
    rows, _ = queries.type_table(loaded, "ex:MechanicalPart")
    assert [r["mass"] for r in rows if r["number"] == "100102"] == [0.081, 0.018]
    for name in ("structure", "where_used", "history", "find_items"):  # the copied SQL gives the same rows
        params = {"search": "100"} if name == "find_items" else {"number": "100100"}
        assert loaded.execute(queries.as_sql(name, **params)).fetchall() == queries.run(loaded, name, **params)


def test_structure_reports_a_gap(loaded):
    obsolete = loaded.execute("SELECT id FROM lifecycle_state WHERE category = 'Obsolete'").fetchone()["id"]
    loaded.execute("UPDATE item_revision SET lifecycle_state_id = ? WHERE item_id = '1023'", [obsolete])
    row = queries.run(loaded, "structure", number="100100")[1]
    assert (row["number"], row["revision"], row["problem"]) == ("100101", None, "No revision matches the rule")


def test_create_and_extend_a_type(loaded):
    create(loaded, extend.plan_item_type, FASTENER)
    create(loaded, extend.plan_item_type, {**FASTENER, "name": "ex:Screw", "label": "Screw", "parent": "ex:Fastener",
                                           "attributes": []})
    create(loaded, extend.plan_add_attributes, "ex:Fastener", [
        {"name": "number", "dataType": "string", "required": True, "description": "Supplier's \"number\"; 100% o'k."}])
    cat = database.load_catalog(loaded)
    assert {cat.types[f"ex:{n}MetadataSet"]["definitionVersion"] for n in ("Fastener", "Screw")} == {"1.1"}
    columns = loaded.execute("SELECT * FROM type_ex_screw").description
    assert [c[0] for c in columns][-6:] == ["description", "default_unit", "thread_size", "length", "drive_type",
                                              "attr_number"]
    with pytest.raises(extend.DefinitionError, match="belongs to the standard"):
        create(loaded, extend.plan_add_attributes, "Part", attribute()["attributes"])
    with pytest.raises(extend.DefinitionError, match="already exists"):
        create(loaded, extend.plan_item_type, FASTENER)
    events = loaded.execute("SELECT action FROM audit_event WHERE details LIKE '%ex:Fastener%' "
                            "ORDER BY CAST(id AS integer)").fetchall()
    assert [e["action"] for e in events] == ["create", "change"]


def test_saved_values_keep_their_definition(loaded, new_database):
    before = queries.type_table(loaded, "ex:MechanicalPart")[0]
    create(loaded, extend.plan_add_attributes, "ex:MechanicalPart", [
        {"name": "finish", "dataType": "string", "required": True, "description": "Surface finish."}])
    after = queries.type_table(loaded, "ex:MechanicalPart")[0]
    assert after == [{**r, "finish": None} for r in before]
    out = exchange.export_database(loaded, "Example Hinge Company", "1")
    versions = [d["definitionVersion"] for d in out["typeDefinitions"] if d["name"] == "ex:MechanicalPartMetadataSet"]
    assert versions == ["1.0", "1.1"]
    second = new_database()
    result = exchange.import_export(second, out, "1")
    assert result["matched"] == 1  # the first user has the same login name in both
    assert queries.run(second, "structure", number="100100") == queries.run(loaded, "structure", number="100100")
    assert exchange.export_database(second, "x", "1")["typeDefinitions"] == out["typeDefinitions"]


def test_import_gives_new_ids_when_they_clash(db):
    db.execute("UPDATE tool_state SET last_id = 1030")
    create(db, extend.plan_item_type, FASTENER)
    result = exchange.import_export(db, richer_sample(), "1")
    assert result["renumbered"] == 4 + 0  # three types and their audit event took IDs 1031 to 1034
    assert [r["revision"] for r in queries.run(db, "structure", number="100100")] == ["A", "A", "B"]
    out = exchange.export_database(db, "x", "1")
    users = {o["id"]: o for o in out["objects"] if o["coreType"] == "User"}
    link = next(o for o in out["objects"] if o["type"] == "ex:CheckedAgainst")
    assert users[link["values"]["reviewer"]]["loginName"] == "mortiz"


def test_failed_import_changes_nothing(loaded):
    count = "SELECT count(*) AS n FROM object"
    before = loaded.execute(count).fetchone()
    with pytest.raises(exchange.ImportProblem, match="item.number"):
        exchange.import_export(loaded, SAMPLE, "1")
    assert loaded.execute(count).fetchone() == before


def test_supporting_types(db):
    for category in ("Working", "Released", "Obsolete"):
        create(db, extend.plan_lifecycle_state, {"name": f"ex:{category}", "label": category, "description": "A state.",
                                                 "category": category})
    create(db, extend.plan_dataset_type, {
        "name": "ex:STEPModel", "label": "STEP model", "description": "A neutral 3D model.", "application": "Any CAD",
        "fileExtensions": [".step", ".stp"], "defaultRole": "derived"})
    link = {"name": "ex:HasSTEP", "label": "Has STEP", "description": "Links a STEP file.", "parent": "HasDataset"}
    create(db, extend.plan_relationship_type, link)
    with pytest.raises(extend.DefinitionError, match="cannot be redefined"):
        create(db, extend.plan_relationship_type, {**link, "name": "ex:Other", "sourcesPerTarget": "0..*"})
    with pytest.raises(extend.DefinitionError, match="must be ItemRevision"):
        create(db, extend.plan_relationship_type, {**link, "name": "ex:Other", "sourceType": "Part"})
    create(db, extend.plan_item_type, {**FASTENER, "allowedDatasets": [
        {"datasetType": "ex:STEPModel", "relationshipType": "ex:HasSTEP", "count": "0..1"}]})
    assert len(database.load_catalog(db).allowed_datasets("ex:FastenerRevision")) == 1
    assert check_export(exchange.export_database(db, "x", "1")) == []


OBJECT = "INSERT INTO object (id, type, core_type, type_version, created_by) VALUES ('{0}', '{1}', '{1}', '0.1.0', '1');"


@pytest.mark.parametrize("statement, message", [
    ("UPDATE item SET name = 'Pin' WHERE number = '100102'", "are fixed"),
    ("UPDATE item_revision SET revision_label = 'C' WHERE id = '1091'", "Only the lifecycle state"),
    ("UPDATE item_revision SET lifecycle_state_id = '1009' WHERE id = '1091'", "cannot return"),
    ("UPDATE versioned_object SET checked_out_by = '1', checked_out_at = '2026-11-05T07:00:00Z' WHERE id = '1092'", "is locked"),
    (OBJECT.format("X", "MetadataSetVersion")
     + "INSERT INTO version (id, versioned_object_id, version_number) VALUES ('X', '1092', 3)", "no new or removed"),
    (OBJECT.format("X", "HasDataset") + "INSERT INTO relationship (id, source_id, target_id) "
                                        "VALUES ('X', '1091', '1029')", "is locked"),
    ("DELETE FROM relationship WHERE id = '1026'", "is locked"),
    ("UPDATE metadata_set_version SET attribute_values = '{}' WHERE id = '1107'", "cannot be changed"),
    ("DELETE FROM audit_event WHERE id = '1078'", "cannot be changed"),
    ("DELETE FROM baseline_entry", "cannot be changed"),
    ("UPDATE object SET type = 'Part' WHERE id = '1023'", "cannot be changed"),
])
def test_database_protects_released_data(loaded, statement, message):
    with pytest.raises(sqlite3.IntegrityError, match=message):
        database.run_script(loaded, "BEGIN;" + statement + ";COMMIT;")


def test_database_rejects_a_part_inside_itself(loaded):
    """Start revision B of the leaf and put the assembly, which contains the leaf, on its BOM."""
    with pytest.raises(sqlite3.IntegrityError, match="contain itself"):
        database.run_script(loaded, "BEGIN;" +
            OBJECT.format("R", "PartRevision") + "INSERT INTO item_revision (id, item_id, revision_label, "
            "revision_sequence, lifecycle_state_id) VALUES ('R', '1023', 'B', 2, '1009');"
            + OBJECT.format("B", "BOM") + "INSERT INTO versioned_object (id) VALUES ('B');"
            + OBJECT.format("H", "HasBOM") + "INSERT INTO relationship (id, source_id, target_id) VALUES ('H', 'R', 'B');"
            + OBJECT.format("V", "BOMVersion") + "INSERT INTO version (id, versioned_object_id, version_number) "
            "VALUES ('V', 'B', 1); INSERT INTO bom_version VALUES ('V');"
            + OBJECT.format("L", "BOMLine") + "INSERT INTO relationship (id, source_id, target_id) VALUES ('L', 'V', '1057');"
            "INSERT INTO bom_line VALUES ('L', 'V', '1057', 'L1', '10', 1, 'each'); COMMIT;")


def test_set_up_refuses_a_database_that_is_in_use(db):
    with pytest.raises(database.ToolError, match="already has"):
        database.create_tables(db, "a", "b")


def test_command_line(db, tmp_path, capsys):
    run = lambda *a: main(["--database", file_of(db), *map(str, a)])
    example, out = SQL.parent / "examples" / "fastener.json", tmp_path / "out.json"
    run("create", "item-type", example, "--user", "hutch", "--sql")
    assert "INSERT INTO item_family" in capsys.readouterr().out
    assert "ex:Fastener" not in database.load_catalog(db).types
    run("create", "item-type", example, "--user", "hutch")
    run("import", STANDARD / "sample-export.json", "--user", "hutch")
    run("export", out, "--user", "hutch", "--organization", "Example Hinge Company")
    assert main(["check", str(out)]) == 0
    capsys.readouterr()
    for command in (["find", "hinge"], ["structure", "100100"], ["where-used", "100102", "--max-level", "1"],
                    ["show", "100102"], ["history", "100102"], ["table", "ex:MechanicalPart"]):
        run(*command)
        assert "100102" in capsys.readouterr().out or command[0] in ("where-used", "history")


def test_web_pages_open(loaded, monkeypatch):
    testing = pytest.importorskip("streamlit.testing.v1")
    monkeypatch.setenv(database.FILE_VARIABLE, file_of(loaded))
    app = testing.AppTest.from_file(str(SQL.parent / "plmods_tools" / "web.py"), default_timeout=30).run()
    assert not app.exception and not app.error
    app.selectbox(key="actor").set_value("1").run()
    next(t for t in app.text_input if t.label == "Label").set_value("Machine Screw").run()
    app.text_area[0].set_value("A threaded fastener.").run()
    assert not app.exception and not app.error
    app.button(key="create_type").click().run()
    assert not app.exception and "ex:MachineScrewMetadataSet" in app.success[0].value
    assert "ex:MachineScrew" in database.load_catalog(loaded).families


def test_files_that_cannot_be_opened(tmp_path):
    with pytest.raises(database.ToolError, match="There is no file"):
        database.connect(tmp_path / "missing.db")
    (tmp_path / "text.db").write_text("This is not a database, only some text in a file." * 50)
    with pytest.raises(database.ToolError, match="cannot be opened"):
        database.connect(tmp_path / "text.db")


def test_failed_plan_changes_nothing(db):
    plan = extend.plan_item_type(database.load_catalog(db), FASTENER, "1")
    plan.sql = plan.sql.replace("COMMIT;", "INSERT INTO no_such_table VALUES (1);\n\nCOMMIT;")
    with pytest.raises(sqlite3.OperationalError):
        extend.apply(db, plan)
    assert "ex:Fastener" not in database.load_catalog(db).types


def test_times_are_stored_in_utc(db):
    e = copy.deepcopy(SAMPLE)
    find(e, id="1091")["releasedAt"] = "2026-11-04T03:00:00-06:00"
    exchange.import_export(db, e, "1")
    assert queries.run(db, "revisions", number="100102")[0]["released_at"] == "2026-11-04T09:00:00Z"


def test_demo_starts_from_nothing(tmp_path, monkeypatch):
    monkeypatch.setattr("plmods_tools.__main__.DEMO_FILE", tmp_path / "demo.db")
    make_demo()
    make_demo()  # a second start keeps the data
    with database.opened(tmp_path / "demo.db") as conn:
        assert len(queries.run(conn, "find_items")) == 3
