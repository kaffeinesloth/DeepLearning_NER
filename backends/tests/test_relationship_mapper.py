"""Tests for sentence-level relationship mapping."""

from api.relationship_mapper import map_relationships


def test_maps_complete_sentence() -> None:
    inference_result = {
        "sentences": [
            {
                "paragraph_index": 1,
                "sentence_index": 1,
                "text": "Tim Cook leads Apple in California.",
            }
        ],
        "entities": [
            {"text": "Tim Cook", "type": "PER", "sentence_index": 1},
            {"text": "Apple", "type": "ORG", "sentence_index": 1},
            {"text": "California", "type": "LOC", "sentence_index": 1},
        ],
    }

    mapped = map_relationships(inference_result)

    assert len(mapped["relationships"]) == 1
    assert mapped["relationships"][0]["person"] == "Tim Cook"
    assert mapped["relationships"][0]["organizations"] == ["Apple"]
    assert mapped["relationships"][0]["locations"] == ["California"]
