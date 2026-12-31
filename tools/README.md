# PLMODS tools

These tools put the [PLM Open Data Standard](../standard/README.md) into a SQLite database. With them you can create the tables, add your own Item types, and pull data out.

A SQLite database is a single file. Python already includes SQLite, so there is no database server to install.

The tools are an example, not part of the standard. The standard does not say how data is stored, so you can use another database or layout and still comply.

| Part | What it does |
| --- | --- |
| [`sql/`](sql) | Creates the tables, and holds the queries that pull data out |
| [`plmods_tools/`](plmods_tools) | Python tools that extend the data model, run the queries, and import and export data |
| `plmods_tools/web.py` | A web app, also in Python, that uses those tools |

## Try the demo

The demo opens the web app with the hinge example from the standard. You need Python 3.11 or later.

- **Windows:** double-click `try-it.bat` in this folder.
- **Any system:** run these commands from this folder:

  ```sh
  pip install -r requirements.txt
  python -m plmods_tools demo
  ```

You can change anything in the demo. Its data is in `demo.db` in this folder. To start over, stop the demo and delete that file.

## Start your own database

1. Create the database file, with yourself as the first user:

   ```sh
   python -m plmods_tools --database plm.db init --login mortiz --name "Maria Ortiz"
   ```

2. Open it in the web app:

   ```sh
   python -m plmods_tools --database plm.db web
   ```

If you set the `PLMODS_DATABASE` variable to the file, you can leave out `--database`. The examples below do that. If you start the web app without a file, it asks for one.

![The page for creating an Item type, with a label, a parent type, one attribute, and the names of the three types it will create](images/create-item-type.png)

**The app has no sign-in.** The "You are" list only decides whose name goes in the audit history. The app accepts connections from your own computer only. Add access control before you put it on a network.

## Create an Item type

Under the standard, an Item type needs a matching Revision type and Metadata Set type. You describe the Item type once, and the tool creates all three, plus a database view with one column for each attribute.

The web app has a form for this. From the command line, describe the type in a JSON file such as [`examples/fastener.json`](examples/fastener.json):

```sh
python -m plmods_tools create item-type examples/fastener.json --user mortiz
```

`--user` is the login name of the person making the change. Add `--sql` to print the SQL without running it. From Python:

```python
from plmods_tools import database, exchange, extend

with database.opened() as conn:
    catalog = database.load_catalog(conn)
    user = database.user_id(conn, "mortiz")
    spec = exchange.read_file("examples/fastener.json")
    plan = extend.plan_item_type(catalog, spec, user)
    print(plan.sql)            # read it first
    extend.apply(conn, plan)   # then run it
```

The tool checks the request before it writes anything. For example, it stops when a description is missing, a number has no unit, or an attribute is already defined on a parent type. Enter `none` as the unit of a number that has no unit.

You can also add attributes to a type you created, and create Dataset types, relationship types, and lifecycle states. Run `python -m plmods_tools --help` for the full list.

## Pull data out

| Command | What it shows |
| --- | --- |
| `find hinge` | Items by number or name |
| `structure 100100` | The BOM of an assembly, at every level |
| `where-used 100102` | The assemblies that use a part |
| `history 100102` | What happened to an item, and who did it |
| `show 100102` | One revision and all its data, as JSON |
| `table ex:MechanicalPart` | Every revision of one type, with its attributes |
| `export out.json --user mortiz --organization "My company"` | Everything, in the standard's export format |

Put `python -m plmods_tools` before each one. From Python, `queries.run(conn, "structure", number="100100")` returns the same rows as a list of dictionaries.

## Write your own SQL

Start with the views. They handle the joins and pick the current version for you.

| View | One row for each |
| --- | --- |
| `type_part`, `type_ex_fastener`, and so on | Revision of that type, with a column for each attribute. Types based on it are included |
| `revision_detail` | Revision of any item, with its number, name, and state |
| `revision_bom_line` | Line in the current BOM of each assembly revision |
| `current_content` | Metadata Set, Dataset, and BOM, with its newest version |

For example, this finds the released mechanical parts that weigh more than 10 grams:

```sql
SELECT number, name, revision, material, mass
FROM type_ex_mechanical_part
WHERE is_latest_released AND mass > 0.010
ORDER BY mass DESC;
```

This lists the parts that no assembly uses:

```sql
SELECT p.number, p.name
FROM type_part p
WHERE p.is_latest
  AND NOT EXISTS (SELECT 1 FROM revision_bom_line l WHERE l.child_item_id = p.item_id);
```

You can run these in any program that opens SQLite files, such as DataGrip or DB Browser for SQLite. If you use such a program to change data, run `PRAGMA foreign_keys = ON;` first. SQLite checks the references between tables only when a connection asks for it.

Larger examples are in [`sql/queries`](sql/queries). Those files mark each input with a colon, such as `:number`. To get a version with the values filled in, add `--sql` to a `structure`, `where-used`, or `history` command, or open **Show the SQL** in the web app.

To add a query to the Python tools, save it in `sql/queries` and list its inputs in `DEFAULTS` in `plmods_tools/queries.py`.

## How the data is stored

- Every object has a row in the `object` table, and a row with the same ID in the table for its core type. `plmods_tools/mapping.py` lists where each attribute goes.
- A new Item type adds rows, not tables. Its attribute values are stored as JSON in `metadata_set_version`, and its view shows them as normal columns. This is why adding an attribute never changes a saved version.
- File names and checksums are stored, but not the files themselves. A compliant system must also store the files.

SQLite lets one person write at a time and is not meant for a shared network folder. It suits one user, a pilot, or a small app on one computer. A team that edits data at the same time needs a database server, and the SQL would need changes for it.

You can also create the tables without Python, with the SQLite command-line program:

```sh
sqlite3 -bail plm.db ".read sql/create_tables.sql" ".read sql/core_definitions.sql"
```

The first user is then called `admin`. You can change that name in the `app_user` and `actor` tables.

## What is and is not enforced

The database itself blocks changes to released content, saved versions, Baselines, and the audit history. It also blocks a second Working revision, and a part that contains itself.

The tools do not yet create or edit items, check them out, or release them. An application that does so must follow the rest of [section 10](../standard/README.md#10-compliance-requirements), such as writing Release Records and Audit Events, so these tools alone are not a compliant system.

A few behaviors come from these tools and not from the standard:

- A new Item type must be based on Part, Document, or a type derived from them. The standard also allows Item itself, but its 0.1.0 export schema does not accept such a type.
- The three types in a family are matched by name: `ex:Fastener`, `ex:FastenerRevision`, and `ex:FastenerMetadataSet`.
- Adding attributes to a type also raises the version of every type based on it, because those types gain the attributes too.
- An export includes earlier versions of a type definition, so that older values can still be read.

## Run the tests

```sh
pip install pytest
python -m pytest tests
```
