# Carina docs entrypoint

Deploy and package-local operator docs belong next to the product that uses them (for example `02-backends/core.carinaai.uk/docs/`).

Docs that are in a fresh clone:

- [Secret scanning](secret-scanning.md): how to run `scripts/scan-secrets.sh`, what the npm token rules match, and why a silent exit 1 is an empty staged list.

`product/planning` below is gitignored (`/product/` in the root `.gitignore`), so those links are absent from a fresh clone.

Internal planning, strategy, and checklists moved to:

**[`../product/planning/`](../product/planning/)**

Public documentation site:

**`03-frontends/marketing/docs.carinaai.uk/`**

Classification inventory:

**[`../product/planning/DOC-CLASSIFICATION-INVENTORY.md`](../product/planning/DOC-CLASSIFICATION-INVENTORY.md)**
