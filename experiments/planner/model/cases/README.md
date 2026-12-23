# Cases written from the statute alone

`bailees.json` and `used-car.json` were written by two agents that were
given only the enacted text. They were committed before the models were
repaired, and they are not edited to fit a model. A case that turns out
to be wrong gets a note here, with the reason.

Each entry is a base record and one change, with the answer expected of
both. A fact that is not listed is known not to hold. "undecided" means
that a decisive fact is unknown. "disputed" means that the statute
supports more than one answer, and `readings` gives them.

`bailees-more.json` has four pairs about situations that we chose after
the checker had found them (`b22`) or to try the repair. Their writer was
given the facts and not what we expected.

`*-parts.json` came later, when we saw that taking out about half of the
parts of the rules changed no answer in any case. The same two writers
then wrote a pair for each element of the statutes. `used-car-more.json`
and `bailees-last.json` fill what was still missing. For those the
writers were told the situation and not the answer. `bailees-parts.facts`
and `used-car-parts.facts` were translated by agents that saw neither the
answers nor the rules, and each file lists what we changed in it.

`*.facts` has the same facts in the words of the model, and is written by
whoever keeps the model. `node ../run-cases.mjs` puts them to the engine.
When the Bailees model was repaired, three of these changed: one fire
that destroyed two things is now two losses (`b10`, `b12`, `b14`). The
questions also name the owner or the thing where the model now needs it.

Three lines in these files are about the answers:

* `takes N`: the statute has several readings, and the model follows
  reading N. If it slips into another, the case fails.
* `same WHY`: both sides have one record. The model cannot see the
  difference, and the expected answer is the same anyway.
* `misses WHY`: the model cannot express the difference and gives a wrong
  answer. It is not counted as right. There are nine. `b77` and `b103`
  turn on an amount, and `b105` on what another law is about. `q35` and
  `q36` turn on a contract, `r40b` on the law of sale, and `s14` on the thing
  for which some money stands. `v37` and `v38` are mistakes that we know of
  and have not repaired.

`lost-property*.json` belong to the [unseen law](../UNSEEN.md). The first two
files were written before its rules, `-parts` and `-last` after them, from a
list of situations. Every `.facts` file was translated by an agent that saw
neither the rules nor the expected answers, and was scored before anything
was changed.

`lost-property-review.json` is different. Its pairs were written by whoever
keeps the model, from the reports of two readers who had seen the rules. They
keep repaired mistakes from coming back, and are no evidence that the rules
are right. The last nine, and the three in `used-car-review.json`, come from a
review by another model.

Two more words can stand in these files. `lacks WHAT` is the translator's note
on something in the record that the model has no word for. `ask not …` turns the
question round.

**Not independent:** `b05`, one thing kept for two owners. Its writer had
seen a note that described this situation and what the model then said.
`b23` raises the same question. The writer of `b76` had read that the
model accepted the keeper as the “third party”.
Both writers also knew, in general terms, what the project is and that
identities had been lost somewhere.
