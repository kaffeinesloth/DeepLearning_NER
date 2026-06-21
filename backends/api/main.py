"""FastAPI application entry point."""

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from .config import MODEL_DIR
from .inference import ModelNotAvailableError, get_inference_engine, model_is_loaded
from .relationship_mapper import map_relationships
from .schemas import (
    AnalyzeResponse,
    HealthResponse,
    PredictResponse,
    TextRequest,
)

app = FastAPI(
    title="NER Entity Relationship Mapping API",
    description=(
        "Fine-tuned BERT NER with transparent sentence-level entity association."
    ),
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
def health_check() -> HealthResponse:
    """Return the API health status."""
    return HealthResponse(
        status="ok",
        model_available=(MODEL_DIR / "model.safetensors").exists(),
        model_loaded=model_is_loaded(),
        model_name="google-bert/bert-base-cased",
    )


def _predict(text: str) -> dict:
    if not text.strip():
        raise HTTPException(status_code=422, detail="Text must not be empty.")
    try:
        return get_inference_engine().predict_document(text)
    except ModelNotAvailableError as error:
        raise HTTPException(status_code=503, detail=str(error)) from error


@app.post("/predict", response_model=PredictResponse)
def predict(request: TextRequest) -> PredictResponse:
    """Return detected PER, ORG and LOC entities without relationship mapping."""
    result = _predict(request.text)
    return PredictResponse(summary=result["summary"], entities=result["entities"])


@app.post("/analyze", response_model=AnalyzeResponse)
def analyze(request: TextRequest) -> AnalyzeResponse:
    """Return entities and transparent sentence-level relationship mappings."""
    result = _predict(request.text)
    mapping = map_relationships(result)
    result["summary"]["relationship_count"] = len(mapping["relationships"])
    return AnalyzeResponse(
        summary=result["summary"],
        entities=result["entities"],
        relationships=mapping["relationships"],
        association_groups=mapping["association_groups"],
    )
