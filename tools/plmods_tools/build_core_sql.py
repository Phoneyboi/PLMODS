"""Write sql/core_definitions.sql from standard/core-types.json.

Run it after the standard changes:  python -m plmods_tools.build_core_sql
"""

from .catalog import SQL, Catalog, core_definitions
from .extend import _format, family_sql, script, type_definition_sql
from .mapping import TABLES
from psycopg import sql


def build():
    types = core_definitions()
    version = types["Object"]["definitionVersion"]
    families = {n: (n + "Revision", n + "MetadataSet") for n in ("Part", "Document")}
    cat = Catalog(types, families=families)
    out = ["SET CONSTRAINTS ALL DEFERRED;",
           "-- The first user, who is its own creator. Change the two names to your own.\n"
           + _format("INSERT INTO plm.object (id, type, core_type, type_version, created_by)\n"
                     "VALUES (nextval('plm.object_id_seq')::text, 'User', 'User', {}, "
                     "currval('plm.object_id_seq')::text);", version)
           + "\nINSERT INTO plm.actor (id, name) VALUES (currval('plm.object_id_seq')::text, 'Administrator');"
             "\nINSERT INTO plm.app_user (id, login_name) VALUES (currval('plm.object_id_seq')::text, 'admin');"]
    # The first user has ID 1 because the sequence is new.
    for d in types.values():
        clean = {k: v for k, v in d.items() if k != "rules" and v is not None}
        out += type_definition_sql(clean, version, "1")
    for item_type in families:
        out += family_sql(cat, item_type)
    out.append(_format("WITH o AS (\n    INSERT INTO plm.object (type, core_type, type_version, created_by)\n"
                       "    VALUES ('AuditEvent', 'AuditEvent', {}, '1') RETURNING id\n)\n"
                       "INSERT INTO plm.audit_event (id, action, subject, details)\n"
                       "SELECT o.id, 'create', '1', 'Set up the database, its first user, and the standard types.' "
                       "FROM o;", version))
    out.append("SET CONSTRAINTS ALL IMMEDIATE;")
    for core_type, (table, columns) in TABLES.items():
        out.append(_format("COMMENT ON TABLE {} IS {};", sql.Identifier("plm", table),
                           types[core_type]["description"]))
        described = {a["name"]: a["description"] for _, a in cat.attributes(core_type)}
        out += [_format("COMMENT ON COLUMN {} IS {};", sql.Identifier("plm", table, column), described[attribute])
                for attribute, column in columns.items()]
    return script("The standard's own type definitions, the first user, and a description of each table.\n"
                  "Generated from standard/core-types.json by plmods_tools/build_core_sql.py. Do not edit by hand.",
                  out)


if __name__ == "__main__":
    (SQL / "core_definitions.sql").write_text(build(), encoding="utf-8")
