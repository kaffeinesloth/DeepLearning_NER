"""Backend configuration and portable project paths."""

from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parent.parent
MODEL_DIR = BACKEND_DIR / "models" / "final_model"
RESULTS_DIR = BACKEND_DIR / "results"

MAX_LENGTH = 128
CHUNK_STRIDE = 32
INFERENCE_BATCH_SIZE = 16
CONFIDENCE_DECIMALS = 4
