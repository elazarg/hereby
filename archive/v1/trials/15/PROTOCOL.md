# Trial 15 · Partial transfers

Before implementation, generate 80 private synthetic histories with an OS-random seed and commit the SHA-256 digest and generator. Open the data only after the interpreter and scoring client are frozen. Keep development cases separate. Report exact first-pass matches on all 18 end-of-period balances and both sets of transaction IDs per history. A run error counts as a failure. Preserve the original result if the implementation changes.

Three people hold six indivisible units of each of two assets. Each authorized instruction transfers a positive number of units between distinct people at one of three instants. Group instructions by sender, asset and instant. The whole group succeeds if it fits that sender's opening balance at that instant. Otherwise all members fail. Receipts are spendable only at the next instant. Unauthorized instructions do nothing. This is a fictional allocation policy.

The test holds out the draws, not the policy or generator. The same author designs both models. Python assigns individual tokens while Lean will calculate quantities. This tests implementation and integration, not legal fidelity or generalization to a new policy.
