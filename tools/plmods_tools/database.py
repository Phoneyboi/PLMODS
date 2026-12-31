"""Open a database file, set it up, and read its type catalog."""

import json
import os
import sqlite3
from contextlib import contextmanager
from pathlib import Path

from .catalog import SQL, Catalog

FILE_VARIABLE = "PLMODS_DATABASE"


class ToolError(Exception):
    """A problem to show to the person as it is."""


def connect(file=None, create=False):
    """Open a database file. A file that does not exist is an error unless `create` is true."""
    if sqlite3.sqlite_version_info < (3, 37):
        raise ToolError(f"These tools need SQLite 3.37 or later. This Python has {sqlite3.sqlite_version}.")
    file = str(file or os.environ.get(FILE_VARIABLE) or "").strip().strip('"')
    if not file:
        raise ToolError(f"Name a database file, or set {FILE_VARIABLE} to one, such as plm.db.")
    path = Path(file).expanduser()
    if not path.exists() and not create:
        raise ToolError(f"There is no file at {path}.")
    if not path.parent.is_dir():
        raise ToolError(f"There is no folder at {path.parent}.")
    conn = sqlite3.connect(path, timeout=10, isolation_level=None)
    conn.row_factory = lambda cursor, row: {c[0]: v for c, v in zip(cursor.description, row)}
    try:
        conn.execute("PRAGMA foreign_keys = ON")
        conn.execute("SELECT count(*) FROM sqlite_master")  # fails when the file is not a database
    except sqlite3.DatabaseError as e:
        conn.close()
        raise ToolError(f"{path} cannot be opened as a SQLite database: {e}.") from e
    return conn


@contextmanager
def opened(file=None, create=False):
    """A connection that closes itself at the end of a `with` block."""
    conn = connect(file, create)
    try:
        yield conn
    finally:
        conn.close()


@contextmanager
def transaction(conn, kind="IMMEDIATE"):
    """Everything inside takes effect together, or not at all."""
    conn.execute(f"BEGIN {kind}")
    try:
        yield
        conn.execute("COMMIT")
    except BaseException:
        if conn.in_transaction:
            conn.execute("ROLLBACK")
        raise


def run_script(conn, text):
    """Run a script that has its own BEGIN and COMMIT. If any part fails, nothing is kept."""
    try:
        conn.executescript(text)
    except BaseException:
        if conn.in_transaction:
            conn.execute("ROLLBACK")
        raise


def is_set_up(conn):
    return bool(conn.execute("SELECT 1 FROM sqlite_master WHERE name = 'type_definition'").fetchone())


def create_tables(conn, login_name, name):
    """Create every table, load the standard's own types, and name the first user."""
    if not (login_name or "").strip() or not (name or "").strip():
        raise ToolError("Enter a login name and a display name for the first user.")
    if conn.execute("SELECT 1 FROM sqlite_master").fetchone():
        raise ToolError("This database already has tables. Nothing was changed.")
    # Join the two scripts into one transaction, so that a failure leaves the file empty.
    tables, definitions = ((SQL / f).read_text(encoding="utf-8") for f in ("create_tables.sql", "core_definitions.sql"))
    run_script(conn, tables.rsplit("COMMIT;", 1)[0] + definitions.split("BEGIN IMMEDIATE;", 1)[1])
    with transaction(conn):
        conn.execute("UPDATE actor SET name = ?", [name.strip()])
        conn.execute("UPDATE app_user SET login_name = ?", [login_name.strip()])


def users(conn):
    return conn.execute("SELECT u.id, u.login_name, a.name FROM app_user u JOIN actor a USING (id) "
                        "WHERE a.active ORDER BY u.login_name").fetchall()


def user_id(conn, login_name):
    for u in users(conn):
        if u["login_name"] == login_name:
            return u["id"]
    raise ToolError(f"There is no active user with the login name '{login_name}'.")


def load_catalog(conn):
    types = {r["name"]: json.loads(r["definition"]) for r in conn.execute(
        "SELECT t.name, v.definition FROM type_definition t JOIN type_definition_version v "
        "ON v.type_name = t.name AND v.definition_version = t.definition_version ORDER BY length(t.id), t.id")}
    families = conn.execute("SELECT * FROM item_family").fetchall()
    return Catalog(types, [r["name"] for r in conn.execute("SELECT name FROM dataset_type")],
                   {f["item_type"]: (f["revision_type"], f["metadata_set_type"]) for f in families},
                   [f["view_name"] for f in families])
