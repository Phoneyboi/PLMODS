"""Connect to a database, set it up, and read its type catalog."""

import os

import psycopg
from psycopg.rows import dict_row

from .catalog import SQL, Catalog

URL_VARIABLE = "PLMODS_DATABASE_URL"


class ToolError(Exception):
    """A problem to show to the person as it is."""


def connect(url=None):
    url = url or os.environ.get(URL_VARIABLE)
    if not url:
        raise ToolError(f"Set {URL_VARIABLE} to your database address, such as "
                        "postgresql://user:password@localhost/plm.")
    return psycopg.connect(url, autocommit=True, row_factory=dict_row, connect_timeout=10)


def is_set_up(conn):
    return conn.execute("SELECT to_regclass('plm.type_definition') IS NOT NULL AS ok").fetchone()["ok"]


def create_tables(conn, login_name, name):
    """Create every table, load the standard's own types, and name the first user."""
    if not (login_name or "").strip() or not (name or "").strip():
        raise ToolError("Enter a login name and a display name for the first user.")
    if conn.execute("SELECT to_regnamespace('plm') IS NOT NULL OR to_regnamespace('plm_types') IS NOT NULL "
                    "AS found").fetchone()["found"]:
        raise ToolError("This database already has a plm or plm_types schema. Nothing was changed.")
    with conn.transaction():
        for file in ("create_tables.sql", "core_definitions.sql"):
            conn.execute((SQL / file).read_text(encoding="utf-8"))
        conn.execute("UPDATE plm.actor SET name = %s", [name.strip()])
        conn.execute("UPDATE plm.app_user SET login_name = %s", [login_name.strip()])


def users(conn):
    return conn.execute("SELECT u.id, u.login_name, a.name FROM plm.app_user u JOIN plm.actor a USING (id) "
                        "WHERE a.active ORDER BY u.login_name").fetchall()


def user_id(conn, login_name):
    for u in users(conn):
        if u["login_name"] == login_name:
            return u["id"]
    raise ToolError(f"There is no active user with the login name '{login_name}'.")


def load_catalog(conn):
    types = {r["name"]: r["definition"] for r in conn.execute(
        "SELECT t.name, v.definition FROM plm.type_definition t JOIN plm.type_definition_version v "
        "ON v.type_name = t.name AND v.definition_version = t.definition_version ORDER BY length(t.id), t.id")}
    families = conn.execute("SELECT * FROM plm.item_family").fetchall()
    return Catalog(types, [r["name"] for r in conn.execute("SELECT name FROM plm.dataset_type")],
                   {f["item_type"]: (f["revision_type"], f["metadata_set_type"]) for f in families},
                   [f["view_name"] for f in families])
