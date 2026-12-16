import Law.Book.Translation

/-! Render and restore one condition per line in either language. -/
namespace Law.Book

namespace Articles
open Law.Draft Law.Rel

/- A line carries exactly one condition. Remove quotation marks only where
   the inverse can reconstruct the very same argument boundaries. -/
private def word (he : Bool) (en : String) :=
  if he then ((Hebrew.phrases.find? (·.1 == en)).map Prod.snd).getD en else en

private structure Context where
  roles : Names
  topic : Option String := none
  phrases : List (String × String) := []

private def Context.make (roles : Names) (topic : Option String) (he : Bool)
    (deps : List Dependency) : Except String Context := do
  let some matter := topic | return {roles}
  let forms := (deps.flatMap Dependency.forms).filter (·.language == (if he then "he" else "en"))
  let phrases ← forms.mapM fun f => do
    let full := (f.action matter).text
    return (f.sentence,← if he then Hebrew.convert true full else pure full)
  return {roles,topic,phrases}

private def delimit (ctx : Context) (he : Bool) (s : String) : String := Id.run do
  if s.contains '"' then return s
  let sep := fun op => " " ++ word he op ++ " "
  let neg := word he "not" ++ " "
  let pre := if s.startsWith neg then neg else ""
  let body := (s.dropPrefix pre).toString
  if let some full := ctx.phrases.lookup body then return pre ++ full
  if let [label,args] := body.splitOn "  [" then
    if args.endsWith "]" then
      let mut out := pre ++ quote label
      for arg in (args.dropEnd 1).toString.splitOn ", " do
        let [formal,actual] := arg.splitOn " := " | return s
        out := out ++ sep "using" ++ quote actual ++ sep "as" ++ quote formal
      return out
  for op in ["had already performed","intends to","must not","must","may","did"] do
    if let [actor,tail] := body.splitOn (sep op) then
      unless ctx.roles.contains actor do continue
      let tail := if tail.contains (sep "concerning") then tail else
        let pieces := tail.splitOn (sep "at")
        let act := pieces.headD "" ++ (ctx.topic.map (sep "concerning" ++ ·)).getD ""
        String.intercalate (sep "at") (act :: pieces.drop 1)
      if let [act,rest] := tail.splitOn (sep "concerning") then
        let mut result := pre ++ quote actor ++ sep op
        result := result ++ String.intercalate (sep "towards") ((act.splitOn (sep "towards")).map quote)
        result := result ++ sep "concerning"
        let parts := (rest.splitOn (sep "before")).map fun x =>
          String.intercalate (sep "at") ((x.splitOn (sep "at")).map quote)
        return result ++ String.intercalate (sep "before") parts
  for op in [Bound.below,.atMost,.above,.atLeast] do
    if let [x,rest] := body.splitOn (sep op.phrase) then
      let n :: domain := rest.splitOn " " | continue
      if ctx.roles.contains x && n.toNat?.isSome && !domain.isEmpty then
        return pre ++ quote x ++ sep op.phrase ++ n ++ " " ++ quote (String.intercalate " " domain)
  if let [x,rest] := body.splitOn (sep "is within") then
    if let [n,y] := rest.splitOn (sep "periods from") then
      if ctx.roles.contains x && n.toNat?.isSome then
        return pre ++ quote x ++ sep "is within" ++ n ++ sep "periods from" ++ quote y
  for op in ["differs from","equals","precedes","is no later than","is less than","has value"] do
    if let [x,y] := body.splitOn (sep op) then
      if ctx.roles.contains x then return pre ++ quote x ++ sep op ++ quote y
  return pre ++ quote body

private def compact (ctx : Context) (he : Bool) (s : String) : String := Id.run do
  let bare := s.replace "\"" ""
  let sep := fun op => " " ++ word he op ++ " "
  for (sentence,full) in ctx.phrases do
    if full == s && delimit ctx he sentence == s then return sentence
  let mut short := bare
  if let some topic := ctx.topic then
    short := short.replace (sep "concerning" ++ topic) ""
  let label :: args := split s (sep "using") | return s
  if !args.isEmpty then
    let mut pairs := #[]
    for arg in args do
      let [actual,formal] := split arg (sep "as") | return s
      pairs := pairs.push (formal ++ " := " ++ actual)
    short := (label ++ "  [" ++ String.intercalate ", " pairs.toList ++ "]").replace "\"" ""
  if delimit ctx he short == s then return short
  return if delimit ctx he bare == s then bare else s

/-- The square brackets keep the result arguments or local witnesses
    visible without putting role declarations into the sentence. -/
private def heading (ctx : Context) (he clause : Bool) (text : String) : String := Id.run do
  if text.contains '"' then return text
  let pre := if clause then word he "under" ++ " " else ""
  let bare := (text.dropPrefix pre).toString
  if let [label,slots] := bare.splitOn "  [" then
    if slots.endsWith "]" then
      let op := word he (if clause then "for some" else "for")
      return pre ++ quote label ++ " " ++ op ++ " " ++
        namesText ((slots.dropEnd 1).toString.splitOn ", ")
  return if clause then pre ++ quote bare else delimit ctx he text

private def shortHeading (ctx : Context) (he clause : Bool) (label : String) (args : Names) (original : String) :=
  let pre := if clause then word he "under" ++ " " else ""
  let trial := pre ++ label ++ (if args.isEmpty then "" else "  [" ++ String.intercalate ", " args ++ "]")
  if heading ctx he clause trial == original then trial else original

def title (he : Bool) := if he then "סעיפים" else "Articles"

private def join (he : Bool) (first neg : Bool) :=
  if first then word he "if" else if neg then (if he then "אלא אם" else "unless") else word he "and"

def render (he : Bool) (s : Source) : Except String String := do
  let convert := fun x => if he then Hebrew.convert true x else .ok x
  let sections ← (s.text.splitOn "\n\n").mapM fun part => do
    unless part.startsWith "In each reading\n" do return ← convert part
    let mut lines := #[title he]
    let topics := (s.per.filterMap fun d => (Action.ofAtom? d.head).map (·.matter)).eraseDups
    let topic := if topics.length == 1 then topics.head? else none
    let ctx ← Context.make (s.roles.map Prod.fst) topic he s.dependencies
    if let some x := topic then lines := lines.push ("  " ++ word he "concerning" ++ " " ++ quote x)
    for d in s.per do
      let original ← convert (signatureText d.head)
      let title := if (Action.ofAtom? d.head).isSome then
        let t := compact ctx he original
        if heading ctx he false t == original then t else original
      else
        shortHeading ctx he false d.head.name d.head.args original
      lines := lines.push ("  " ++ title)
      if let some gate := d.gate then
        lines := lines.push ("    " ++ (← convert ("only when " ++ gate.text)))
      for (marker,clauses) in [(none,d.clauses)] ++ d.performance.toList.map (fun p => (some p.result,p.routes)) do
        if let some x := marker then lines := lines.push ("    " ++ word he "fulfilled as" ++ " " ++ quote x)
        for c in clauses do
          let heading := "under " ++ quote c.label ++
            (if c.witnesses.isEmpty then "" else " for some " ++ namesText c.witnesses)
          lines := lines.push ("    " ++ shortHeading ctx he true c.label c.witnesses (← convert heading))
          for (test,i) in c.tests.zipIdx do
            let neg := i != 0 && test.text.startsWith "not "
            let text := if neg then (test.text.dropPrefix "not ").toString else test.text
            let body ← convert text
            lines := lines.push ("      " ++ join he (i == 0) neg ++ " " ++ compact ctx he body)
    return String.intercalate "\n" lines.toList
  return String.intercalate "\n\n" sections

def restore (he : Bool) (src : String) : Except String String := do
  let sections ← (src.splitOn "\n\n").mapM fun part => do
    unless part.startsWith (title he ++ "\n") do return part
    let mut out := #[word he "In each reading"]
    let r :: f :: _ := src.splitOn "\n\n" | throw "missing article declarations"
    let en := fun x => if he then Hebrew.convert false x else .ok x
    let (env,deps,_) ← declarations (← en r) (← en f)
    let roles := env.map Prod.fst
    let mut ctx : Context := {roles}
    let topic := "  " ++ word he "concerning" ++ " "
    for line in (part.splitOn "\n").drop 1 do
      if line.startsWith topic then
        let x ← name (line.dropPrefix topic).toString
        unless out.size == 1 && ctx.topic.isNone && roles.contains x do throw "expected one declared article topic"
        ctx ← Context.make roles (some x) he deps
        continue
      if ["fulfilled as","only when"].any (fun marker => line.startsWith ("    " ++ word he marker ++ " ")) then
        out := out.push line
        continue
      if line.startsWith "      " then
        let rest := (line.drop 6).toString
        let unlessWord := join he false true ++ " "
        let neg := rest.startsWith unlessWord
        let intro := if neg then unlessWord else if rest.startsWith (word he "if" ++ " ") then
          word he "if" ++ " " else word he "and" ++ " "
        unless rest.startsWith intro do throw ("expected a connective in " ++ line)
        let prefixWord := if neg then word he "and" ++ " " ++ word he "not" ++ " " else intro
        out := out.push ("      " ++ prefixWord ++ delimit ctx he (rest.dropPrefix intro).toString)
      else if line.startsWith "    " then out := out.push ("    " ++ heading ctx he true (line.drop 4).toString)
      else if line.startsWith "  " then out := out.push ("  " ++ heading ctx he false (line.drop 2).toString)
      else throw ("expected an indented article in " ++ line)
    return String.intercalate "\n" out.toList
  return String.intercalate "\n\n" sections

end Articles

end Law.Book
