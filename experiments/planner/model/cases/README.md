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

`*.facts` has the same facts in the words of the model, and is written by
whoever keeps the model. `node ../run-cases.mjs` puts them to the engine.
When the Bailees model was repaired, three of these changed: one fire
that destroyed two things is now two losses (`b10`, `b12`, `b14`). The
questions also name the owner or the thing where the model now needs it.

**Not independent:** `b05`, one thing kept for two owners. Its writer had
seen a note that described this situation and what the model then said.
`b23` raises the same question.
Both writers also knew, in general terms, what the project is and that
identities had been lost somewhere.
