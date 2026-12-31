"""The web app. Start it with `python -m plmods_tools web` from the tools folder.

Each page only collects input and shows results. The work is done by extend.py, queries.py,
and exchange.py, so anything you can do here you can also do from your own Python code.
"""

import json
import os
import sys
from pathlib import Path

import psycopg
import streamlit as st

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from plmods_tools import database, exchange, extend, queries  # noqa: E402
from plmods_tools.catalog import STANDARD  # noqa: E402

COUNTS = {"At most one": "0..1", "Exactly one": "1", "Any number": "0..*", "One or more": "1..*"}
SHOWN = {v: k for k, v in COUNTS.items()}


def show_problems(problems):
    st.error("Please fix the following:\n\n" + "\n".join(f"- {p}" for p in problems))


def fresh(key):
    """A widget key that changes after each finished action, which empties the form."""
    return f"{key} {st.session_state.get('finished', 0)}"


def finish(message):
    """Show a message after the page reloads with fresh data and empty forms."""
    st.session_state["done"] = message
    st.session_state["finished"] = st.session_state.get("finished", 0) + 1
    st.rerun()


def show_rows(rows, empty="Nothing found.", code=None):
    if rows:
        filled = [k for k in rows[0] if any(r[k] is not None for r in rows)]
        rows = [{k: r[k] for k in filled} for r in rows]
        st.dataframe(rows, hide_index=True, width="stretch")
    else:
        st.info(empty)
    if code:
        with st.expander("Show the SQL"):
            st.code(code, language="sql")


def show_query(name, empty="Nothing found.", **params):
    show_rows(queries.run(conn, name, **params), empty, queries.as_sql(conn, name, **params))


def preview_and_run(plan_function, button, key):
    """Check a request as it is filled in, show the SQL it needs, and run it when asked."""
    try:
        plan = plan_function()
    except extend.DefinitionError as e:
        show_problems(e.problems)
        return
    st.success("This follows the rules of the standard.")
    st.write(plan.summary)
    left, right = st.columns(2)
    with left.expander("Show the SQL"):
        st.code(plan.sql, language="sql")
    with right.expander("Show the definitions"):
        st.json(plan.definitions)
    if not actor_id:
        st.warning("Choose who you are in the sidebar first.")
    elif st.button(button, type="primary", key=key):
        extend.apply(conn, plan)
        finish(plan.result)


def clean_rows(rows):
    """Rows of an editable table, without empty cells and rows."""
    out = []
    for r in rows:
        r = {k: v for k, v in r.items() if v is not None and v == v and v != ""}
        if any(v is not False for v in r.values()):
            out.append(r)
    return out


def attribute_editor(key):
    st.caption("Give each number a unit, or enter none if it has no unit. Separate allowed values with commas.")
    column = st.column_config
    rows = st.data_editor(
        [{"name": None, "dataType": None, "unit": None, "required": False, "multiple": False,
          "description": None, "allowedValues": None, "example": None}],
        num_rows="dynamic", hide_index=True, width="stretch", key=fresh(key), column_config={
            "name": column.TextColumn("Name", help="Such as threadSize"),
            "dataType": column.SelectboxColumn("Data type", options=list(extend.DATA_TYPES) + [
                f"reference:{t}" for t in catalog.types]),
            "unit": column.TextColumn("Unit", help="Such as mm, kg, or none"),
            "required": column.CheckboxColumn("Required"),
            "multiple": column.CheckboxColumn("List"),
            "description": column.TextColumn("Description", width="medium", help="Required by the standard"),
            "allowedValues": column.TextColumn("Allowed values"),
            "example": column.TextColumn("Example")})
    out = []
    for r in clean_rows(rows):
        if "allowedValues" in r:
            r["allowedValues"] = [v.strip() for v in r["allowedValues"].split(",") if v.strip()]
        if "example" in r:
            r["example"] = read_example(r["example"], r.get("dataType"), r.get("multiple"))
        out.append(r)
    return out


def read_example(text, kind, multiple):
    if multiple:
        return [read_example(v.strip(), kind, False) for v in text.split(",")]
    if kind in ("integer", "decimal", "boolean"):
        try:
            return json.loads(text.lower())
        except json.JSONDecodeError:
            return text
    return text


# --------------------------------------------------------------------- pages

def new_item_type():
    st.title("Create an Item type")
    st.write("Describe the new type once. Its Revision type, its Metadata Set type, and a database view "
             "are created with it.")
    left, right = st.columns(2)
    label = left.text_input("Label", key=fresh("label"), placeholder="Fastener", help="The name people see")
    prefix = right.text_input("Prefix", value="ex", help="Identifies your organization in every type name")
    suggested = "".join(w[0].upper() + w[1:] for w in label.split())
    name = left.text_input("Type name", key=fresh(f"name {suggested}"), value=suggested, placeholder="Fastener", help="Letters and digits, no spaces")
    parents = [t for t in catalog.families]
    parent = right.selectbox("Based on", parents, help="Choose Part for anything that can appear on a BOM")
    description = st.text_area("Description", key=fresh("description"), placeholder="A standard hardware item that joins parts, such as a "
                               "screw, bolt, or nut.", height=80)

    metadata_type = catalog.families[parent][1]
    st.subheader("Attributes")
    inherited = ", ".join(a["name"] for _, a in catalog.custom_attributes(metadata_type))
    st.write(f"These go on the Metadata Set type. It already has {inherited} from {parent}.")
    attributes = attribute_editor("new_attributes")

    st.subheader("Allowed Datasets")
    rules = []
    if catalog.dataset_types:
        st.caption("Leave this empty to accept any Dataset the parent type accepts.")
        rows = st.data_editor(
            [{"datasetType": None, "relationshipType": "HasDataset", "count": "Any number"}],
            num_rows="dynamic", hide_index=True, key=fresh("new_datasets"), column_config={
                "datasetType": st.column_config.SelectboxColumn("Dataset type", options=sorted(catalog.dataset_types)),
                "relationshipType": st.column_config.SelectboxColumn(
                    "Relationship", options=catalog.subtypes("HasDataset")),
                "count": st.column_config.SelectboxColumn("How many", options=list(COUNTS))})
        rules = [{**r, "count": COUNTS[r.get("count", "Any number")]} for r in clean_rows(rows) if "datasetType" in r]
    else:
        st.caption("There are no Dataset types yet, so this type will accept any. You can add some under "
                   "Supporting types.")

    if not label and not description:
        st.info("Fill in the label and description to see what will be created.")
        return
    spec = {"name": f"{prefix}:{name}", "label": label, "description": description, "parent": parent,
            "attributes": attributes, "allowedDatasets": rules}
    st.subheader("Review")
    preview_and_run(lambda: extend.plan_item_type(catalog, spec, actor_id), "Create the Item type", "create_type")


def browse_types():
    st.title("Item types")
    item_type = st.selectbox("Item type", list(catalog.families),
                             format_func=lambda t: f"{catalog.types[t]['label']} ({t})")
    revision_type, metadata_type = catalog.families[item_type]
    st.write(catalog.types[item_type]["description"])
    show_rows([{"Type": t, "Based on": catalog.types[t]["inheritsFrom"],
                "Version": catalog.types[t]["definitionVersion"]} for t in (item_type, revision_type, metadata_type)])
    st.subheader("Attributes")
    show_rows([{"Name": a["name"], "Data type": a["dataType"], "Unit": a.get("unit"), "Required": a["required"],
                "Defined by": t, "Description": a["description"]}
               for t, a in catalog.custom_attributes(metadata_type)])
    st.subheader("Allowed Datasets")
    show_rows([{"Dataset type": r["datasetType"], "Relationship": r["relationshipType"],
                "How many": SHOWN.get(r["count"], r["count"])} for r in catalog.allowed_datasets(revision_type)],
              "Any Dataset is accepted.")
    st.subheader("Add attributes")
    if ":" not in item_type:
        st.info("This type belongs to the standard, so it cannot be changed. Create a type based on it instead.")
        return
    st.write("New attributes apply from now on. Values that are already saved do not change.")
    attributes = attribute_editor(f"add_{item_type}")
    if attributes:
        preview_and_run(lambda: extend.plan_add_attributes(catalog, item_type, attributes, actor_id),
                        "Add the attributes", "add_attributes")


def supporting_types():
    st.title("Supporting types")
    files, links, states = st.tabs(["Dataset types", "Relationship types", "Lifecycle states"])

    def basics(key, example):
        left, right = st.columns(2)
        return {"name": left.text_input("Name", placeholder=example, key=fresh(key + "name")),
                "label": right.text_input("Label", key=fresh(key + "label")),
                "description": st.text_input("Description", key=fresh(key + "description"))}

    with files:
        show_rows(conn.execute("SELECT name, label, application, file_extensions, default_role, description "
                               "FROM plm.dataset_type ORDER BY name").fetchall(), "There are no Dataset types yet.")
        st.subheader("Add a Dataset type")
        spec = basics("d", "ex:STEPModel")
        left, middle, right = st.columns(3)
        spec["application"] = left.text_input("Application that opens it", key=fresh("application"))
        spec["fileExtensions"] = [e.strip() for e in middle.text_input(
            "File extensions", placeholder=".step, .stp", key=fresh("extensions")).split(",") if e.strip()]
        spec["defaultRole"] = right.selectbox("Role", ["source", "derived"],
                                              help="Derived files are generated from a source, such as a PDF")
        if spec["name"]:
            preview_and_run(lambda: extend.plan_dataset_type(catalog, spec, actor_id), "Create the Dataset type", "cd")
    with links:
        show_rows([{"Name": t, "Based on": d["inheritsFrom"], "From": d.get("sourceType"), "To": d.get("targetType"),
                    "Description": d["description"]} for t in catalog.subtypes("Relationship")[1:]
                   for d in [catalog.types[t]]])
        st.subheader("Add a relationship type")
        spec = basics("r", "ex:MadeFrom")
        spec["parent"] = st.selectbox("Based on", catalog.subtypes("Relationship"))
        parent = catalog.types[spec["parent"]]
        left, right = st.columns(2)
        for side, key, title in ((left, "sourceType", "From"), (right, "targetType", "To")):
            options = catalog.subtypes(parent.get(key) or "Object")
            spec[key] = side.selectbox(title, options, key=f"{key}{spec['parent']}")
        if not parent.get("targetsPerSource"):
            spec["targetsPerSource"] = COUNTS[left.selectbox("Targets for each source", list(COUNTS), index=2)]
            spec["sourcesPerTarget"] = COUNTS[right.selectbox("Sources for each target", list(COUNTS), index=2)]
        if spec["name"]:
            preview_and_run(lambda: extend.plan_relationship_type(catalog, spec, actor_id),
                            "Create the relationship type", "cr")
    with states:
        show_rows(conn.execute("SELECT name, label, category, description FROM plm.lifecycle_state "
                               "ORDER BY array_position(ARRAY['Working','Released','Obsolete'], category), name"
                               ).fetchall(), "There are no lifecycle states yet. The standard needs at least one in "
                                             "each category.")
        st.subheader("Add a lifecycle state")
        spec = basics("s", "ex:InReview")
        spec["category"] = st.selectbox("Category", ["Working", "Released", "Obsolete"])
        if spec["name"]:
            preview_and_run(lambda: extend.plan_lifecycle_state(catalog, spec, actor_id), "Create the state", "cs")


def explore():
    st.title("Explore data")
    left, right = st.columns([2, 1])
    search = left.text_input("Find by number or name")
    item_type = right.selectbox("Type", [None, *catalog.families], format_func=lambda t: t or "All types")
    found = queries.run(conn, "find_items", search=search, item_type=item_type)
    show_rows(found, "No items match. If the database is empty, import an export file first.",
              queries.as_sql(conn, "find_items", search=search, item_type=item_type))
    if not found:
        return
    names = {r["number"]: r["name"] for r in found}
    left, right = st.columns([2, 1])
    number = left.selectbox("Item", list(names), format_func=lambda n: f"{n}  {names[n]}")
    revisions = queries.run(conn, "revisions", number=number)
    revision = right.selectbox("Revision", [r["revision"] for r in revisions], key=f"revision {number}",
                               format_func=lambda v: f"{v} ({next(r['state'] for r in revisions if r['revision'] == v)})")
    data, structure, used, history, baselines, as_json = st.tabs(
        ["Attributes and files", "Structure", "Where used", "History", "Baselines", "JSON"])
    view = queries.resolved_view(conn, number, revision)
    with data:
        show_rows([{"Name": m["name"], "Value": str(m["value"]), "Unit": m.get("unit"), "Description": m["description"]}
                   for m in view["metadata"]], "This revision has no attribute values.")
        show_query("datasets", "This revision has no Datasets.", number=number, revision=revision)
    with structure:
        rule = st.radio("Child revisions", list(queries.RULES), horizontal=True, format_func=lambda r: {
            "latestReleased": "Latest released", "latest": "Latest"}[r])
        if view["bom"]:
            show_query("structure", number=number, revision=revision, rule=rule)
        else:
            st.info("This revision has no BOM.")
    with used:
        levels = st.radio("Levels", [1, None], horizontal=True,
                          format_func=lambda v: "Direct parents" if v else "Every level")
        show_query("where_used", "No assembly uses this item.", number=number, max_level=levels)
    with history:
        show_query("history", number=number)
    with baselines:
        found = queries.run(conn, "baselines", number=number)
        show_rows(found, "This item has no Baselines.")
        if found:
            chosen = st.selectbox("Baseline", found, format_func=lambda b: b["name"])
            show_query("baseline_entries", baseline_id=chosen["id"])
    with as_json:
        st.write("Everything about this revision in one record, as section 8.2 of the standard describes.")
        st.code(queries.to_json(view), language="json")


def type_tables():
    st.title("Tables by type")
    st.write("Each Item type has a view with a column for every attribute. You can query it from any SQL tool.")
    item_type = st.selectbox("Item type", list(catalog.families))
    rows, code = queries.type_table(conn, item_type)
    show_rows(rows, "There are no items of this type yet.", code)


def import_export():
    st.title("Import and export")
    if not actor_id:
        st.warning("Choose who you are in the sidebar first.")
        return
    st.subheader("Import")
    upload = st.file_uploader("Export file in the standard's JSON format", type="json")
    chosen = None
    if upload and st.button("Import this file", type="primary"):
        try:
            chosen = json.load(upload)
        except ValueError:
            show_problems(["This file is not valid JSON."])
    if st.button("Import the hinge example", help="The sample data from section 7 of the standard"):
        chosen = exchange.read_file(STANDARD / "sample-export.json")
    if chosen is not None:
        done = exchange.import_export(conn, chosen, actor_id)
        finish(f"Imported {done['objects']} objects and {len(done['types'])} types. "
               f"Matched {done['matched']} to existing objects. Gave {done['renumbered']} a new ID. "
               + " ".join(done["warnings"]))
    st.subheader("Export")
    organization = st.text_input("Organization that owns the data")
    if organization and st.button("Prepare the export"):
        export = exchange.export_database(conn, organization, actor_id)
        st.success(f"The export has {len(export['objects'])} objects and is valid.")
        st.download_button("Download the export", json.dumps(export, indent=2, ensure_ascii=False),
                           "export.json", "application/json")


def set_up():
    st.title("Set up the database")
    st.write("This database has no PLMODS tables yet. Enter the first user, then create the tables.")
    login = st.text_input("Login name")
    name = st.text_input("Display name")
    with st.expander("Show the SQL that will run"):
        st.write("The two scripts are `sql/create_tables.sql` and `sql/core_definitions.sql`.")
        st.code((database.SQL / "create_tables.sql").read_text(encoding="utf-8"), language="sql")
    if st.button("Create the tables", type="primary"):
        database.create_tables(conn, login, name)
        finish("The tables are ready.")


def connect_page():
    st.title("Connect to your database")
    st.write("Enter the address of a PostgreSQL database that you can change. It is kept only for this browser session.")
    with st.form("connect"):
        url = st.text_input("Database address", type="password",
                            placeholder="postgresql://user:password@localhost:5432/plm")
        if st.form_submit_button("Connect", type="primary"):
            database.connect(url).close()
            st.session_state["url"] = url
            st.rerun()


# ----------------------------------------------------------------------- app

st.set_page_config(page_title="PLMODS tools", layout="wide")
if message := st.session_state.pop("done", None):
    st.success(message)
try:
    url = st.session_state.get("url") or os.environ.get(database.URL_VARIABLE)
    if not url:
        connect_page()
        st.stop()
    with database.connect(url) as conn:
        if not database.is_set_up(conn):
            st.navigation([st.Page(set_up, title="Set up")]).run()
            st.stop()
        catalog = database.load_catalog(conn)
        page = st.navigation({
            "Extend the model": [st.Page(new_item_type, title="Create an Item type"),
                                 st.Page(browse_types, title="Item types"),
                                 st.Page(supporting_types, title="Supporting types")],
            "Use the data": [st.Page(explore, title="Explore data"), st.Page(type_tables, title="Tables by type"),
                             st.Page(import_export, title="Import and export")]})
        with st.sidebar:
            people = {u["id"]: u for u in database.users(conn)}
            actor_id = st.selectbox("You are", list(people), key="actor", index=None if len(people) > 1 else 0,
                                    format_func=lambda i: people[i]["name"], placeholder="Choose a user",
                                    help="Changes are recorded under this name. This is not a sign-in.")
            st.caption(f"Connected to the database {conn.info.dbname}")
        page.run()
except exchange.ImportProblem as e:
    show_problems(e.problems)
except database.ToolError as e:
    st.error(str(e))
except psycopg.Error as e:
    st.error(f"The database reported a problem: {e}")
