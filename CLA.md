# Anvil Contributor License Agreement

Version 1.1

> **Draft pending review by an intellectual property lawyer.** This text was not written by a lawyer and is not legal
> advice. It is the text adopted by ADR-0047, which puts ADR-0032 in force. Its version number follows Solder's CLA,
> whose text it shares.

Thank you for contributing to Anvil. This agreement is between you and Angel Laforga Olabarria, who maintains Anvil,
holds its copyright and acts under the name ANLACO ("the Maintainer"). It applies to every Contribution you submit to
Anvil, now and in the future.

In short: You keep the copyright in Your Contributions. You give the Maintainer a licence wide enough to offer Anvil
under additional terms as well, commercial ones included. In return the Maintainer binds itself, and whoever takes its
place, to publish Anvil under the GNU AGPL for ever; if it breaks that promise, the rights You gave come back to You.

## 1. Definitions

- **You**: the person, or the legal entity on whose behalf that person acts, who signs this agreement.
- **Contribution**: any work of authorship (code, documentation, drawings, tests, data) that You submit to the
  Maintainer for inclusion in Anvil, by a pull request, a patch, an issue or any other way, except what You mark
  clearly in writing as "Not a Contribution" when You submit it.
- **Submit**: to send to the Maintainer or to Anvil's repositories, issue trackers or mailing lists in any form.
- **Anvil**: the software the Maintainer publishes under that name, today at `https://github.com/anlaco/anvil`, in
  every version and wherever it is published later.
- **Public Licence**: the GNU Affero General Public License version 3 (`AGPL-3.0-only`), or a later version of the GNU
  Affero General Public License published by the Free Software Foundation, if the Maintainer moves Anvil to it.
  For the parts of Anvil that its `NOTICE` puts under Apache-2.0 (the language executors in `executors/` and the WIT
  interfaces), the Public Licence is Apache-2.0 instead, which keeps them open to everyone as the AGPL keeps the rest.
- **ANLACO Entity**: a non-profit entity or a company that the Maintainer creates to carry on ANLACO's work, and that
  accepts this agreement in writing with all its obligations.

## 2. Copyright licence

You grant the Maintainer, and everyone who receives software the Maintainer distributes, a perpetual, worldwide,
non-exclusive, royalty-free licence to reproduce, prepare derivative works of, publicly display, publicly perform,
sublicense and distribute Your Contributions and such derivative works. This licence is irrevocable except as section 9
says.

## 3. Additional licences

Beyond section 2, the Maintainer may also license Your Contributions, alone or as part of Anvil, under additional
terms, proprietary or commercial ones included (for example for a customer who cannot take the AGPL).
Every such licence is granted **in addition to** the Public Licence, never in its place: no additional licence may be
exclusive, and none may take away or narrow anyone's rights under the Public Licence.

## 4. Anvil stays under the AGPL

The Maintainer shall publish every version of Anvil that includes Contributions, with those Contributions, under the
Public Licence, and shall never publish such a version only under other terms. This obligation binds the Maintainer
towards its own future decisions as well as towards anyone who takes its place: it cannot be released by a later
decision of the Maintainer, nor by a change of the terms of this agreement that You have not signed.

## 5. Patent licence

You grant the Maintainer, and everyone who receives software the Maintainer distributes, a perpetual, worldwide,
non-exclusive, royalty-free, irrevocable patent licence to make, have made, use, sell, offer to sell, import and
otherwise transfer Your Contributions, alone or combined with Anvil, for every patent claim You can license that Your
Contribution infringes alone or by its combination with Anvil. If anyone starts patent litigation claiming that Anvil
or a Contribution infringes a patent, the patent licences granted to them under this agreement end on that date.

## 6. What You state

1. You are legally entitled to grant these licences. If Your employer or anyone else has rights in what You create, You
   have their permission to Submit on Your behalf under this agreement, or they have waived those rights.
2. Each Contribution is Your original work. Where part of it is not, You say so when You Submit it, with its source and
   its licence, and You do not Submit it as Your own.
3. You will tell the Maintainer if any of these statements stops being true.

## 7. Moral rights

Nothing here transfers the moral rights the law gives You as author, which cannot be transferred. As far as the law
allows, You agree not to assert them against the Maintainer's use of Your Contributions under this agreement, and You
agree that Your name may or may not be shown with them.

## 8. Who the Maintainer can be

The Maintainer may transfer its position under this agreement only to an ANLACO Entity, and only with every obligation
of this agreement. If the Maintainer dies, the position passes to the heirs with every obligation of this agreement, and
they may transfer it only to an ANLACO Entity. Any other transfer, or any attempt at one, is a breach of this section.

## 9. Reversion

1. **When.** The rights granted in sections 2 and 3 over every Contribution end, and return in full to the authors of
   the Contributions, if any of these happens:
   1. the Maintainer publishes a version of Anvil that includes Contributions without also publishing it under the
      Public Licence, or offers or tries to offer Anvil only under other terms;
   2. the Maintainer's position is transferred in breach of section 8;
   3. Anvil is abandoned, as point 3 defines.
2. **What survives.** The end of those rights does not take away:
   1. anyone's rights under the Public Licence over every version of Anvil already published under it, nor the right
      of anyone, the Maintainer included, to keep distributing those versions under the Public Licence;
   2. a licence the Maintainer granted to someone else under section 3 before that date, under its own terms, though it
      cannot be renewed or extended afterwards;
   3. the patent licences of section 5.
3. **Abandonment.** Anvil is abandoned when, for **24 consecutive months**, the Maintainer has published no release of
   Anvil and has made no reply in its repositories, and then, after anyone gives notice of this in a public issue of
   Anvil's repository, the Maintainer publishes no release and makes no reply within **90 days**.

## 10. No warranty, no obligation

You give Your Contributions "as is", without warranties of any kind, unless You agree otherwise in writing. The
Maintainer is not obliged to use any Contribution.

## How to sign

When You open Your first pull request, a bot asks You to sign. Reply in the pull request with this exact comment:

> I have read the CLA Document and I hereby sign the CLA

Your GitHub user name, the date and the pull request are recorded in `signatures/cla.json` on the repository's
`cla-signatures` branch. One signature covers all Your later Contributions. Before this agreement Anvil asked only for
the DCO, which is still welcome but no longer enough.
