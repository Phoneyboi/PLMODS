"""Write sql/core_definitions.sql from standard/core-types.json.

Run it after the standard changes:  python -m plmods_tools.build_core_sql
"""

from .catalog import SQL, Catalog, core_definitions
from .extend import family_sql, insert, insert_object, script, type_definition_sql


def build():
    types = core_definitions()
    version = types["Object"]["definitionVersion"]
    families = {n: (n + "Revision", n + "MetadataSet") for n in ("Part", "Document")}
    cat = Catalog(types, families=families)
    out = ["-- The rows below refer to each other, so check the references at the end.\nPRAGMA defer_foreign_keys = ON;",
           "-- The first user, who is its own creator. Change the two names to your own.",
           *insert_object("actor", "User", version, "1", name="Administrator"),
           insert("app_user", id="1", login_name="admin")]
    for d in types.values():
        clean = {k: v for k, v in d.items() if k != "rules" and v is not None}
        out += type_definition_sql(clean, version, "1")
    for item_type in families:
        out += family_sql(cat, item_type)
    out += insert_object("audit_event", "AuditEvent", version, "1", subject="'1'", action="create",
                         details="Set up the database, its first user, and the standard types.")
    return script("The standard's own type definitions and the first user.\n"
                  "Generated from standard/core-types.json by plmods_tools/build_core_sql.py. Do not edit by hand.",
                  out)


if __name__ == "__main__":
    (SQL / "core_definitions.sql").write_text(build(), encoding="utf-8", newline="\n")
