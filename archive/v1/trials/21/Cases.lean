import Law.Hebrew

/-! Independent examples for direct clashes. A fictional relay game schedules
    card passes between players. All expectations concern derived norms in a
    single reading, counted once per opposing pair and grounded action. -/
namespace Trial21

private def relay := r#"Roles
  "player" from "players"
  "teammate" from "players"
  "card" from "cards"
  "round" from "rounds"

Findings
  varying "relay assignment" for "player", "teammate", "card", "round"
  varying "bonus" for "player", "teammate", "card", "round"
  varying "freeze" for "player", "teammate", "card", "round"
  varying "waiver" for "player", "teammate", "card", "round"
  varying "last chance" for "player", "teammate", "card", "round"
  varying "signal requested" for "player", "teammate", "card", "round"
  varying "player" did "show" towards "teammate" concerning "card" at "round"
  varying "player" did "pass" towards "teammate" concerning "card" at "round"

In each reading
  "player" must "pass" towards "teammate" concerning "card" at "round"
    under "relay rule" if "relay assignment"
    under "last chance rule" if "last chance"
  "player" may "pass" towards "teammate" concerning "card" at "round"
    under "bonus rule" if "bonus"
  "player" must not "pass" towards "teammate" concerning "card" at "round"
    under "freeze rule" if "freeze" and not "waiver"
  "player" must "signal" towards "teammate" concerning "card" at "round"
    under "signal rule" if "signal requested"
    fulfilled as "signal given"
    under "pass as signal" if "player" did "pass" towards "teammate" concerning "card" at "round"
    under "show as signal" if "player" did "show" towards "teammate" concerning "card" at "round"

Evidence
Domain "players" contains "A", "B", "C"
Domain "cards" contains "sun", "moon"
Domain "rounds" contains "one", "two"
Complete "relay assignment"
Complete "bonus"
Complete "freeze"
Complete "waiver"
Complete "last chance"
Complete "signal requested"
Complete "player" did "show" towards "teammate" concerning "card" at "round"
Complete "player" did "pass" towards "teammate" concerning "card" at "round"

Reading "referee""#

private def fact (name : String) :=
  "\nYes \"" ++ name ++ "\" for \"A\", \"B\", \"sun\", \"one\""

private def duty := fact "relay assignment"
private def permission := fact "bonus"
private def ban := fact "freeze"
private def waiver := fact "waiver"
private def secondReading := "\n\nReading \"spectator\""
private def shown := "\nYes \"A\" did \"show\" towards \"B\" concerning \"sun\" at \"one\""

/-- Equal arity and identical strings in every argument position. One norm
    names a target, while the other names a time. The optional slots matter. -/
private def shapes := r#"Roles
  "player" from "players"
  "teammate" from "players"
  "card" from "cards"
  "round" from "rounds"

Findings
  varying "schedule" for "player", "card", "round"
  varying "restricted pair" for "player", "teammate", "card"

In each reading
  "player" must "pass" concerning "card" at "round"
    under "schedule rule" if "schedule"
  "player" must not "pass" towards "teammate" concerning "card"
    under "pair rule" if "restricted pair"

Evidence
Domain "players" contains "A", "B"
Domain "cards" contains "B", "C"
Domain "rounds" contains "C"
Complete "schedule"
Complete "restricted pair"

Reading "same strings"
Yes "schedule" for "A", "B", "C"
Yes "restricted pair" for "A", "B", "C""#

def cases : List (String × String × Nat) := [
  ("silence", relay, 0),
  ("duty against prohibition", relay ++ duty ++ ban, 1),
  ("express permission against prohibition", relay ++ permission ++ ban, 1),
  ("permission alongside duty", relay ++ permission ++ duty, 0),
  ("two distinct oppositions", relay ++ duty ++ permission ++ ban, 2),
  ("one duty supported twice", relay ++ duty ++ fact "last chance" ++ ban, 1),
  ("exception defeats prohibition", relay ++ duty ++ permission ++ ban ++ waiver, 0),
  ("waiver for another player", relay ++ duty ++ ban ++ waiver.replace "\"A\"" "\"C\"", 1),
  ("other actor", relay ++ duty ++ ban.replace "\"A\"" "\"C\"", 0),
  ("other target", relay ++ duty ++ ban.replace "\"B\"" "\"C\"", 0),
  ("reversed direction", relay ++ duty ++ ban.replace "\"A\", \"B\"" "\"B\", \"A\"", 0),
  ("other matter", relay ++ duty ++ ban.replace "sun" "moon", 0),
  ("other time", relay ++ duty ++ ban.replace "one" "two", 0),
  ("two simultaneous cards", relay ++ duty ++ ban ++ (duty ++ ban).replace "sun" "moon", 2),
  ("same tuple split across readings", relay ++ duty ++ permission ++ secondReading ++ ban, 0),
  ("exception in only one reading", relay ++ duty ++ ban ++ waiver ++ secondReading ++ duty ++ ban, 1),
  ("different verb with an open alternative", relay ++ fact "signal requested" ++ ban ++ shown, 0),
  ("performance despite prohibition", relay ++ ban ++ shown.replace "show" "pass", 0),
  ("time and target occupy different slots", shapes, 0)]

end Trial21
