import Law.BookRun
import Law.Edition

/-! Specialize the portable checker to the catalog installed with the CLI. -/
namespace Law.Book

abbrev Checked := Certified Edition.catalog
abbrev declarations := declarationsWith Edition.catalog
abbrev decode := decodeWith Edition.catalog
abbrev load := loadWith Edition.catalog
abbrev Source.check (s : Source) := s.checkWith Edition.catalog

theorem injective {x y : Checked} (h : x.source.text = y.source.text) : x.source = y.source :=
  Certified.injective h

end Law.Book
