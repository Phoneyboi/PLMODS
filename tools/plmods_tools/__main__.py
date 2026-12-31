"""Command line. Run `python -m plmods_tools --help` from the tools folder."""

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

import psycopg

from . import database, exchange, extend, queries
from .catalog import STANDARD
from .checks import check_export

PLANS = {"item-type": extend.plan_item_type, "relationship-type": extend.plan_relationship_type,
         "dataset-type": extend.plan_dataset_type, "lifecycle-state": extend.plan_lifecycle_state}

DEMO_FOLDER = Path.home() / ".plmods-demo"


def table(rows):
    if not rows:
        return "No rows."
    cells = [[str(k) for k in rows[0]]] + [["" if v is None else str(v) for v in r.values()] for r in rows]
    widths = [max(map(len, column)) for column in zip(*cells)]
    lines = ["  ".join(c.ljust(w) for c, w in zip(row, widths)).rstrip() for row in cells]
    return "\n".join([lines[0], "  ".join("-" * w for w in widths), *lines[1:]])


def parser():
    p = argparse.ArgumentParser(prog="python -m plmods_tools", description=__doc__)
    p.add_argument("--database", help=f"database address (default: the {database.URL_VARIABLE} variable)")
    sub = p.add_subparsers(dest="command", required=True)

    def add(name, help, *options):
        c = sub.add_parser(name, help=help)
        for flags, settings in options:
            c.add_argument(*flags, **settings)

    user = (("--user",), {"required": True, "help": "login name of the user who makes the change"})
    sql_only = (("--sql",), {"action": "store_true", "help": "print the SQL instead of running it"})
    number = (("number",), {})
    revision = (("--revision",), {})
    rule = (("--rule",), {"default": "latestReleased", "choices": list(queries.RULES)})
    add("web", "open the web app")
    add("demo", "try the web app with sample data, without a PostgreSQL server of your own")
    add("init", "create the tables in an empty database",
        (("--login",), {"required": True, "help": "login name of the first user"}),
        (("--name",), {"required": True, "help": "display name of the first user"}))
    add("create", "add a type to the data model from a JSON file",
        (("kind",), {"choices": list(PLANS)}), (("file",), {}), user, sql_only)
    add("add-attributes", "add attributes to an Item type, from a JSON file with a list",
        (("item_type",), {}), (("file",), {}), user, sql_only)
    add("check", "check an export file without a database", (("file",), {}))
    add("import", "load an export file", (("file",), {}), user)
    add("export", "write everything to an export file", (("file",), {}), user,
        (("--organization",), {"required": True}))
    add("find", "find items by number or name", (("search",), {"nargs": "?", "default": ""}),
        (("--type",), {"dest": "item_type"}))
    add("table", "every revision of one Item type, with its attributes", (("item_type",), {}))
    add("show", "one revision and all its data, as JSON", number, revision, rule)
    add("structure", "the BOM of an assembly, at every level", number, revision, rule, sql_only)
    add("where-used", "the assemblies that use a part", number,
        (("--max-level",), {"type": int, "help": "1 for direct parents only"}), sql_only)
    add("history", "what happened to an item", number, sql_only)
    return p


def open_web_app(url=None):
    app = Path(__file__).with_name("web.py")
    # Only this computer can open the app, because it has no sign-in of its own.
    command = [sys.executable, "-m", "streamlit", "run", str(app), "--server.address=localhost",
               "--server.showEmailPrompt=false", "--browser.gatherUsageStats=false", "--client.toolbarMode=viewer"]
    try:
        return subprocess.call(command, env={**os.environ, **({database.URL_VARIABLE: url} if url else {})})
    except KeyboardInterrupt:
        return 0


def demo_database():
    """Start a private PostgreSQL server with the hinge example in it, and return its address."""
    try:
        from pixeltable_pgserver import get_server
    except ImportError:
        raise database.ToolError("The demo needs one more package: pip install -r requirements-demo.txt") from None
    server = get_server(DEMO_FOLDER)
    url = server.get_uri(database="plm")
    with database.connect(server.get_uri()) as conn:
        if not conn.execute("SELECT 1 FROM pg_database WHERE datname = 'plm'").fetchone():
            conn.execute("CREATE DATABASE plm")
    with database.connect(url) as conn:
        if not database.is_set_up(conn):
            database.create_tables(conn, "demo", "Demo User")
            exchange.import_export(conn, exchange.read_file(STANDARD / "sample-export.json"),
                                   database.user_id(conn, "demo"))
    return url


def main(argv=None):
    a = parser().parse_args(argv)
    if a.command == "web":
        return open_web_app(a.database)
    if a.command == "demo":
        print("Preparing the demo database. The first time takes a little longer.", flush=True)
        url = demo_database()
        print(f"The data is in {DEMO_FOLDER}. Delete that folder while the demo is stopped to start over.")
        print(f"To look at the tables in a database tool, connect to {url}\nPress Ctrl+C to stop.", flush=True)
        return open_web_app(url)
    if a.command == "check":
        problems = check_export(exchange.read_file(a.file))
        print("\n".join(problems) or "The export is valid.")
        return 1 if problems else 0
    with database.connect(a.database) as conn:
        if a.command == "init":
            database.create_tables(conn, a.login, a.name)
            print("The tables are ready.")
        elif a.command in ("create", "add-attributes"):
            spec, cat = exchange.read_file(a.file), database.load_catalog(conn)
            actor = database.user_id(conn, a.user)
            plan = (PLANS[a.kind](cat, spec, actor) if a.command == "create"
                    else extend.plan_add_attributes(cat, a.item_type, spec, actor))
            if a.sql:
                print(plan.sql)
            else:
                extend.apply(conn, plan)
                print(plan.result)
        elif a.command == "import":
            done = exchange.import_export(conn, exchange.read_file(a.file), database.user_id(conn, a.user))
            print(f"Imported {done['objects']} objects and {len(done['types'])} types. Matched {done['matched']} "
                  f"to existing objects. Gave {done['renumbered']} a new ID.")
            print("\n".join(done["warnings"]), end="")
        elif a.command == "export":
            data = exchange.export_database(conn, a.organization, database.user_id(conn, a.user))
            Path(a.file).write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
            print(f"Wrote {len(data['objects'])} objects to {a.file}.")
        elif a.command == "table":
            print(table(queries.type_table(conn, a.item_type)[0]))
        elif a.command == "show":
            print(queries.to_json(queries.resolved_view(conn, a.number, a.revision, a.rule)))
        else:
            name = {"find": "find_items", "where-used": "where_used"}.get(a.command, a.command)
            params = {k: v for k, v in vars(a).items() if k in queries.DEFAULTS[name]}
            print(queries.as_sql(conn, name, **params) if getattr(a, "sql", False)
                  else table(queries.run(conn, name, **params)))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (database.ToolError, extend.DefinitionError, OSError, json.JSONDecodeError) as e:
        sys.exit(f"Error: {e}")
    except psycopg.Error as e:
        sys.exit(f"Database error: {e}")
