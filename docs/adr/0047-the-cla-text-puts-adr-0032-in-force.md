# ADR-0047: The text of `CLA.md` puts ADR-0032 in force

- **Status:** Accepted on 2026-12-11 and merged without waiting for a lawyer
  (*"ya hablaremos con un abogado cuando tengamos más de 10 euros en la
  cuenta"*). **Legal review still pending**, and so is the holder's choice in
  §Open question.
- **Date:** 2026-12-11
- **How it was decided:** by management, in a brief that orders licences,
  holder and contributor agreements across ANLACO's repositories, and in the
  session that carried it out (*"hazlo, mi nombre es Angel Laforga
  Olabarria"*). **Not legal advice; no part of it was written by a lawyer.**
- **Relates to:** ADR-0004, ADR-0032, ADR-0048, `CLA.md`, `CONTRIBUTING.md`,
  [licencia.md](../licencia.md), `GOVERNANCE.md`; Solder's DT-132 and DT-133.
- **Scope:** adopts the agreement text ADR-0032 left open and names the holder.
  It does **not** touch the AGPL / Apache split of ADR-0004.

## Context

ADR-0032 decided what a contributor gives and what Anvil promises in return,
and left itself **not in force** until a text existed: *"no agreement text is
adopted or signed by this ADR, and until one is, `CONTRIBUTING.md` continues
to ask only for the DCO"*. Solder, ANLACO's other AGPL product, has had a CLA
since its DT-117 and now replaces it with a version 1.1 (its DT-132) built on
the same four terms ADR-0032 asks for: additional licences only, the AGPL as a
promise binding the owner's future self, reversion to the authors, authorship
left with the author.

Two further facts:

- **"ANLACO" is not a legal person.** No company or association exists yet, so
  it can neither hold copyright nor be party to a contract. Every
  `Copyright 2026 ANLACO` in this repo named nobody a court could recognise.
- **No one but ANLACO has contributed.** `git shortlog -sne` lists only ANLACO
  identities, so adopting the agreement now has nobody to chase.

## Decision

1. **The holder** is Angel Laforga Olabarria, who acts under the name ANLACO.
   Notices read `Copyright (C) 2026 Angel Laforga Olabarria (ANLACO)`; file
   headers read `SPDX-FileCopyrightText: 2026 Angel Laforga Olabarria
   (ANLACO)`. `authors` and `<Authors>` in the manifests are authorship and stay
   as they are. The holder's position can pass only to a non-profit or company
   ANLACO creates, with every obligation (the agreement's §8).
2. **`CLA.md`**, version 1.1, is the text: the same as Solder's CLA 1.1 with the
   project's name. It meets each point of ADR-0032's Decision:
   - point 1, the public Anvil stays AGPL even against the owner's later
     decision: §4;
   - point 2, the reversion clause: §9, with what survives it (the AGPL
     versions already published, licences already granted to customers, the
     patent licence) and abandonment defined as 24 months with no release and
     no reply, then a public notice and 90 days;
   - point 3, additional licences beside the AGPL, never instead of it: §3;
   - point 4, authorship and moral rights stay with the author: §7.
   The parts ADR-0004 puts under Apache-2.0 (`executors/`, the WIT interfaces)
   are kept under Apache-2.0 by the same promise.
3. **Signing** is Solder's GitHub Action (`.github/workflows/cla.yml`),
   pinned by commit; signatures go to `signatures/cla.json` on an unprotected
   `cla-signatures` branch.
4. **ADR-0032 is in force** from the merge of this ADR. Its status line says
   so; the rest of it is not edited.
5. **The DCO stays optional**: `CONTRIBUTING.md` still welcomes
   `Signed-off-by`, but the agreement is what is asked.
6. **`GOVERNANCE.md`** separates the two things its "Abandono" section could
   mix up: who directs the project (the maintainer team may take over) and who
   holds the contributors' licences (only what `CLA.md` §8 allows; otherwise
   §9's reversion applies).

## Open question

ADR-0032 point 5 chose **the FSFE's FLA-2.0** as the starting point, *"rather
than a text written here"*. `CLA.md` is a text written here, shared with
Solder. This ADR does not settle that; the holder chooses, after the legal
review, between:

- **`CLA.md` as it is**, one text for both projects, in which case this ADR
  supersedes ADR-0032 point 5; or
- **the FLA-2.0 adapted** (holder, AGPL-only promise, Apache parts, abandonment),
  for both projects, so that a lawyer reviews a known instrument.

## Alternatives discarded

**Leave ADR-0032 not in force and keep the DCO alone.** ADR-0032 already
rejected it: after the first outside merge, the commercial lane closes by
arithmetic.

## Consequences

- A first-time contributor's pull request fails its CLA check until they sign.
- `docs/licencia.md` can say that a commercial licence is possible, beside the
  AGPL, without promising one.
