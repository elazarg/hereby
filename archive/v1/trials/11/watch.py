"""Additional input for Occurrence.lean, using precisely the old transcription."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "10"))
import cards

if __name__ == "__main__":
    (Path(sys.argv[1]) / "swap.fields").write_text(cards.evidence("{a:KAx2 | Ax2}"))
