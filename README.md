# Customer Rewards — a Business Central extension, built to learn AL

A beginner's walkthrough of building a **Microsoft Dynamics 365 Business Central** extension in
**AL**, following the Microsoft Learn *Build a customer rewards extension* learning path — built
one object at a time, with a plain-language note explaining each.

### 📖 Read the learning site

**→ [Live learning site](https://ariefs-dev.github.io/learn-al-business-central/)** — the whole
journey, object by object, plus the compiler gotchas the tutorial leaves out. Made to be
beginner-friendly and shareable.

## What it does

Customers earn **one reward point per sales order**. You configure reward levels (Bronze, Silver,
Gold…) each with a minimum-points threshold, and a customer is assigned the highest level they
qualify for. The extension is switched on through an assisted-setup **wizard** with an activation
code.

## The 11 objects

| # | Object | Type |
|---|--------|------|
| 1 | Reward Level | table |
| 2 | Activation Code Information | table |
| 3 | Customer Rewards Mgt. Setup | table |
| 4 | Rewards Level List | page |
| 5 | Customer (Reward Points) | tableextension |
| 6 | Customer Card | pageextension |
| 7 | Customer List | pageextension |
| 8 | Customer Rewards Ext Mgt | codeunit |
| 9 | Customer Rewards Wizard | page |
| 10 | Cust Rewards Assisted Setup | codeunit |
| 11 | Customer Rewards Installation | codeunit |

Per-object developer notes live in [`/notes`](./notes) (on the `dev` branch), numbered in build order.

## Three branches, three designs

- **`dev`** — the from-scratch build log: empty shell → 11 objects, one commit each, a note per object.
- **`tutorial-design`** — faithful to the Microsoft Learn data model (single activation record, event + mock activation).
- **`master`** — a more production-leaning take (activation-code catalog, stored/recalculated level, guarded idempotent accrual).

## Build & run

- **Tooling:** VS Code + the AL Language extension, against a Business Central sandbox.
- **Object ID range:** `50100–50149`.
- **Compile:** `Ctrl+Shift+B` in VS Code (`AL: Package`).
- **Publish:** `F5` to a configured sandbox (`.vscode/launch.json`).

## Credits & disclaimer

Built by **Arief** while learning AL. The original tutorial is Microsoft's; the code here is my own
work following along, and all notes/commentary are my own words to help other beginners. "Microsoft",
"Dynamics 365", and "Business Central" are trademarks of Microsoft. This is an independent learning
project, not affiliated with or endorsed by Microsoft.
