# NER Backend

This directory contains the notebooks, trained model artifacts, FastAPI service,
evaluation results, and tests for the Entity Relationship Mapping System.

## Workflow

1. Explore and prepare WikiANN in the numbered notebooks.
2. Train and evaluate the NER model on the RTX 3060 PC.
3. Save the final Hugging Face model to `models/final_model/`.
4. Run the FastAPI service on the deployment computer.

## Run the API

From the repository root:

```bash
uvicorn backends.api.main:app --reload
```
