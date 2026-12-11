# ADR-0048: Anvil is AGPL-3.0-only, like Solder

- **Status:** Proposed. **Pending review by an intellectual property lawyer
  before it is merged.**
- **Date:** 2026-12-11
- **How it was decided:** by management, in the brief of ADR-0047, which asks
  that Solder and Anvil carry the same variant of the AGPL and names
  `AGPL-3.0-only`. **Not legal advice.**
- **Relates to:** ADR-0004, ADR-0032, ADR-0047; Solder's DT-117 and DT-132.
- **Supersedes:** the variant `AGPL-3.0-or-later` that ADR-0004's table,
  `docs/licencia.md` and the manifests gave. The split itself does not change.

## Context

Anvil was `AGPL-3.0-or-later` and Solder `AGPL-3.0-only`. The contributor
agreements of both now promise the same thing, and two variants would make that
promise read differently in each project.

"Or later" hands the choice of the next licence to the Free Software
Foundation: anyone may take Anvil under any future AGPL version, whatever it
says. "Only" keeps that choice with the holder, and the agreement (`CLA.md`
§1) already lets the holder move Anvil to a later AGPL when one exists, so
nothing is lost by it. Nobody but ANLACO has contributed (ADR-0047), so the
change needs nobody's permission.

## Decision

1. Anvil's product is **`AGPL-3.0-only`**: `Cargo.toml`,
   `packaging/anvil-host/Cargo.toml`, `editor/package.json` (and its lock),
   the README, `docs/licencia.md`, `docs/arquitectura.md`, `GOVERNANCE.md`,
   `CONTRIBUTING.md` and the packaging scripts' comments.
2. The Apache-2.0 parts of ADR-0004 stay Apache-2.0.
3. Versions already published under "or later" keep that grant: a licence
   given is not taken back.

## Alternatives discarded

**Move Solder to `-or-later` instead.** Possible, and it would follow a future
AGPL automatically; rejected because the brief names `-only`, and because the
agreement already covers moving to a later version by the holder's decision.
