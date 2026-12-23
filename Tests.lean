import Law
import Tests.Estimate
import Tests.Rebinding
import Tests.Expansion
import Tests.Inquiry
import Tests.Failures
import Tests.Serialization
import Tests.Schedule
import Tests.Quantity
import Tests.Evaluation
import Tests.Decisions
import Tests.Review
import Tests.Contracts
import Tests.Composition
import Tests.Contexts
import Tests.Publication

open Tests

def main : IO Unit := do
  Estimate.run
  Rebinding.run
  Expansion.run
  Inquiry.run
  Failures.run
  Quantity.check
  Serialization.run
  Schedule.run
  Evaluation.emission
  Review.readingCatalogues
  Publication.readingStyles
  Publication.namedHeadings
  Review.evidenceAudit
  Evaluation.focused
  Evaluation.prepared
  Evaluation.intervals
  Review.amendments
  Composition.libraries
  Contracts.duties
  Contracts.allocations
  Contracts.typedBooks
  Publication.agreement
  Publication.fieldBindings
  Decisions.assumptions
  Decisions.alternatives
  Review.records
  Publication.inspection
  Publication.inspectClaims
  Contexts.contexts
  Contexts.contextInterfaces
  Contexts.statutes
  Composition.parts
  Composition.periods
  Publication.publication
  Evaluation.validation
  Evaluation.conditions
  Evaluation.arithmetic
  Evaluation.recursion
  Decisions.choices
  Decisions.inquiry
  Decisions.comparisons
  Review.jointRecords
  Evaluation.circuits
