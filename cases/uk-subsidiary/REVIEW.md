# Subsidiaries and whole ownership

## Scope

Is company S a subsidiary or a wholly owned subsidiary of H? [Companies Act 2006 §1159](SOURCE.md) gives two tests. For distinct companies the book follows chains of control under subsection (1) and checks every member under subsection (2). Circular ownership alone cannot connect a pair to an outside parent.

## Evidence

The register keeper supplies membership, nominee relationships, board rights and control by agreement. The book fixes the company list. Omitted rows count as false. Individual membership findings suffice for the board and agreement tests. Whole ownership requires a complete register for each company examined. Without `complete_roll(S)`, the membership test awaits an outside answer for S and H.

The register keeper can supply majority findings in [rules.law](rules.law) or use [tallies.parts](tallies.parts) with one electorate per company and one count per holder and company. The attributed holdings are disjoint and their sum must fit the corresponding electorate. Overlapping control rights need a separate representation. An omitted holding establishes no majority. A nominee relationship alone assigns no votes.

## Checks

In [subsidiary.cases](subsidiary.cases), “A missing register leaves whole ownership unsettled” and “An explicitly empty register satisfies the member test” differ only in certification. An empty register satisfies the literal exception test without proving control. The tally checks separate 50 from 51 votes in 100. The book cannot determine how Schedule 6 would attribute a nominee’s votes.
