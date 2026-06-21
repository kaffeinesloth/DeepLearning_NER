"""Tests for NER model inference."""

from api.inference import get_inference_engine


def test_expected_demo_entities() -> None:
    result = get_inference_engine().predict_document(
        "Tim Cook is the CEO of Apple in California."
    )
    observed = {(entity["text"], entity["type"]) for entity in result["entities"]}

    assert ("Tim Cook", "PER") in observed
    assert ("Apple", "ORG") in observed
    assert ("California", "LOC") in observed
