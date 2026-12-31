# PLMODS tools

These tools put the [PLM Open Data Standard](../standard/README.md) into a PostgreSQL database. With them you can create the tables, add your own Item types, and pull data out.

They are an example, not part of the standard. The standard does not say how data is stored, so you can use another database or layout and still comply.

| Part | What it does |
| --- | --- |
| [`sql/`](sql) | Creates the tables, and holds the queries that pull data out |
| [`plmods_tools/`](plmods_tools) | Python tools that extend the data model, run the queries, and import and export data |
| `plmods_tools/web.py` | A web app, also in Python, that uses those tools |

## Try it without a database

The demo starts a small private PostgreSQL server, loads the hinge example from the standard, and opens the web app. You need Python 3.11 or later.

- **Windows:** double-click `try-it.bat` in this folder.
- **Any system:** run these commands from this folder:

  ```sh
  pip install -r requirements-demo.txt
  python -m plmods_tools demo
  ```

You can change anything in the demo. Its data is kept in a folder named `.plmods-demo` in your home folder. To start over, stop the demo and delete that folder.

## Use your own database

You need Python 3.11 or later and an empty PostgreSQL database. The tools were tested on PostgreSQL 16.

1. Install the Python packages, from this folder:

   ```sh
   pip install -r requirements.txt
   ```

2. Give the tools the address of your database.

   ```sh
   export PLMODS_DATABASE_URL="postgresql://user:password@localhost:5432/plm"
   ```

   In Windows PowerShell, use `$env:PLMODS_DATABASE_URL = "..."` instead.

3. Start the web app. It offers to create the tables the first time.

   ```sh
   python -m plmods_tools web
   ```

4. To have something to look at, open **Import and export** and import the hinge example.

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

with database.connect() as conn:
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
| `plm_types.part`, `plm_types.ex_fastener`, and so on | Revision of that type, with a column for each attribute. Types based on it are included |
| `plm.revision_detail` | Revision of any item, with its number, name, and state |
| `plm.revision_bom_line` | Line in the current BOM of each assembly revision |
| `plm.current_content` | Metadata Set, Dataset, and BOM, with its newest version |

For example, this finds the released mechanical parts that weigh more than 10 grams:

```sql
SELECT number, name, revision, material, mass
FROM plm_types.ex_mechanical_part
WHERE is_latest_released AND mass > 0.010
ORDER BY mass DESC;
```

This lists the parts that no assembly uses:

```sql
SELECT p.number, p.name
FROM plm_types.part p
WHERE p.is_latest
  AND NOT EXISTS (SELECT 1 FROM plm.revision_bom_line l WHERE l.child_item_id = p.item_id);
```

Larger examples are in [`sql/queries`](sql/queries). Those files mark each input as `%(name)s`, which Python fills in. To get a version that you can paste into any SQL tool, add `--sql` to a `structure`, `where-used`, or `history` command, or open **Show the SQL** in the web app.

To add a query to the Python tools, save it in `sql/queries` and list its inputs in `DEFAULTS` in `plmods_tools/queries.py`.

## How the data is stored

- Every object has a row in `plm.object`, and a row with the same ID in the table for its core type. `plmods_tools/mapping.py` lists where each attribute goes.
- A new Item type adds rows, not tables. Its attribute values are stored as JSON in `plm.metadata_set_version`, and its view shows them as normal columns. This is why adding an attribute never changes a saved version.
- File names and checksums are stored, but not the files themselves. A compliant system must also store the files.

You can create the tables without Python, in an empty database:

```sh
psql -1 -v ON_ERROR_STOP=1 -d plm -f sql/create_tables.sql -f sql/core_definitions.sql
```

The first user is then called `admin`. You can change that name in `plm.app_user` and `plm.actor`.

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
export PLMODS_TEST_DATABASE_URL="postgresql://user:password@localhost:5432/postgres"
python -m pytest tests
```

The tests create temporary databases on that server and delete them afterwards. Without the variable, only the tests that need no database run.
