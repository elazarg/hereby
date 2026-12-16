# Public brief

[New York UCC §2-209(5)](https://www.nysenate.gov/legislation/laws/UCC/2-209). A party who waived an executory term may retract by reasonable notification received by the counterparty requiring strict performance, unless unjust because of material change of position in reliance on the waiver.

Buyer already waived strict performance of one executory term by seller at t0. At t1 buyer (alternatively seller attempting to retract buyer's waiver) sends the other party a notice demanding strict performance. It reaches the recipient at t3. No other effects or notices. Any material change of position in reliance occurred before t1. Reasonableness of notice and injustice due to that reliance are separate judgments. Ask if retraction by this route has taken effect at t2 and t4 and why.

Append domain implementation to your engine file, keep existing engine unchanged. Implement solve(actor, reasonable, change, unjust) returning a tuple (at2, at4). Each entry is frozenset of possible outcomes where each outcome is a frozenset of ALL applicable obstacles as strings 'actor', 'receipt', 'reasonable', 'reliance' (latter is injustice due to material change). Empty obstacle set means success. Evaluate conditions independently even before receipt. actor is 'buyer' or 'seller', reasonable and unjust are True/False/None (unknown), change is bool. If no change unjust is False. No reading variants required. Finish promptly and report.

Reserved question SHA256, UTF-8 without trailing newline

    5c29b74779da47be1c2d6e0743c3c40229ee3c11ea9472ea008016dbcb2ba368
