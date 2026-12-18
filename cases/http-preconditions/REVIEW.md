# Precondition order

## Scope

Which step decides one request for one selected representation? [RFC 9110 §13.2.2](SOURCE.md) gives the first decisive check priority. The origin checks for lost updates before cache validation. Range processing comes last and applies here only to GET with both range fields.

## Evidence

The request record supplies one method from GET, HEAD and PUT and identifies the recipient. The recipient supplies field presence, test results, range applicability and knowledge of prior success for a state change. All tables are complete. Omission means false, so an omitted origin flag selects a cache. An absent field skips its check. A present precondition with no positive result fails its test.

## Checks

In [precedence.cases](precedence.cases), “A failed date check on HEAD prevents performance” and “On GET a failed date check takes priority over a usable range” both give 304 with the failed check. Removing the field yields `perform` for HEAD and 206 for GET. The book selects one outcome except where established prior success leaves a failed lost update check unresolved. It cannot predict the final status after `perform`.
