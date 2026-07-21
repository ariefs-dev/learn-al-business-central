# Customer table extension (`tableextension 50100 Customer extends Customer`)

Object 5. Adds a `RewardPoints` field onto the base `Customer` table.

```al
tableextension 50100 Customer extends Customer
{
    fields
    {
        field(10001; RewardPoints; Integer)
        {
            Caption = 'Reward Points';
            DataClassification = CustomerContent;
            MinValue = 0;
        }
    }
}
```

## From the tutorial: why a table extension

The `Customer` table, like many other tables, is part of the Business Central service and
**cannot be directly modified by developers**. To add fields or change properties on this
table, developers must create a new type of object: a **table extension**.

For the customer rewards extension, we want to add a field to the `Customer` table. The table
extension for `Customer` adds the `RewardPoints` field. At runtime BC merges the extension into
the base table, so `Customer` gains the column as if it had always been there — without touching
Microsoft's code.

## Anatomy

- **`tableextension 50100 Customer extends Customer`** — three parts: the extension's own object
  ID (`50100`), its name (`Customer`, conventionally matching the base table), and
  `extends Customer` naming the target base table.
- **Object ID reuse is fine.** We already have `table 50100 "Reward Level"`; this is
  `tableextension 50100`. They coexist because **object IDs are unique per object type**, not
  globally (same reason `table 50101` and `page 50101` coexist).
- **`Customer` resolved with no `using` statement**, even though the base `Customer` table lives
  in namespace `Microsoft.Sales.Customer`. The compiler does a global object-name lookup for
  `extends`, so the tutorial's no-namespace style works here.

## The field

- **`field(10001; RewardPoints; Integer)`** — `Integer`, `MinValue = 0` (points never negative),
  `DataClassification = CustomerContent` (this is customer business data).

## Field ID 10001 is out of the declared range

`app.json` declares `idRanges: 50100–50149`, and **10001 is outside it**. Microsoft's rule is
that fields added by an extension must use IDs from the app's allocated range.

- The **compiler is lenient**: it compiled with no error and no warning.
- The **BC server is very likely to reject this at publish time** ("field 10001 is not within
  the app's ID range") — the same class of publish-time gate as an object-ID collision.
- `master` uses `50100` for this exact field, which is safely in range.

**Resolved:** changed `10001` -> `50100` (in range) when the branch was first published. The
publish attempt confirmed the concern was real — though the field-range error was actually queued
*behind* a schema-upgrade block (see below).

## First-publish note: schema-incompatible upgrade

All three branches share the same app id, so publishing `dev` over an installed `master` was
treated as an **upgrade**, and BC refused to drop/rename `master`'s fields or change keys
("Removing fields is not allowed"). Resolution: uninstall + unpublish the installed version so
`dev` installs **fresh** (which also lets the install codeunit's `OnInstallAppPerCompany` seeding
actually run).

## From the tutorial: rules to remember about table extensions

- Only tables with the **`Extensible`** property set to `true` can be extended.
- Extension objects can have a name with a maximum length of **30 characters**.
- **System and virtual tables can't be extended.** System tables are created in the ID range of
  **2,000,000,000 and above**.
- In a single extension, you can only create **one** table extension object for a given table.
  You can have multiple table extension objects in an extension if they each extend a
  *different* table. And multiple extensions (apps) can each extend the *same* table object.

## Carry forward

- The reward-level assignment side (a `Reward Level` field on `Customer`) is not added here yet;
  the tutorial adds `RewardPoints` first.
- The accrual logic (increment `RewardPoints` per sales order) lives in a codeunit + event
  subscriber, still to come.
