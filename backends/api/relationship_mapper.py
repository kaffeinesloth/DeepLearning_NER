"""Sentence-level entity association mapping logic."""

from collections import defaultdict
from typing import Any


def _unique_texts(entities: list[dict[str, Any]], entity_type: str) -> list[str]:
    seen: set[str] = set()
    values: list[str] = []
    for entity in entities:
        if entity["type"] != entity_type:
            continue
        key = " ".join(entity["text"].casefold().split())
        if key not in seen:
            seen.add(key)
            values.append(entity["text"])
    return values


def _mapping_status(people: list[str], organizations: list[str], locations: list[str]) -> str:
    if people and organizations and locations:
        return "complete_person_organization_location"
    if people and organizations:
        return "partial_person_organization"
    if people and locations:
        return "partial_person_location"
    if organizations and locations:
        return "partial_organization_location"
    return "entities_without_cross_type_association"


def map_relationships(inference_result: dict[str, Any]) -> dict[str, Any]:
    """Group detected entities by evidence sentence.

    This mapper records sentence-level co-occurrence. It does not infer semantic
    predicates such as ``works_for`` or resolve pronouns.
    """
    entities_by_sentence: dict[int, list[dict[str, Any]]] = defaultdict(list)
    for entity in inference_result["entities"]:
        entities_by_sentence[entity["sentence_index"]].append(entity)

    association_groups: list[dict[str, Any]] = []
    relationships: list[dict[str, Any]] = []

    for sentence in inference_result["sentences"]:
        sentence_index = sentence["sentence_index"]
        sentence_entities = entities_by_sentence.get(sentence_index, [])
        if not sentence_entities:
            continue

        people = _unique_texts(sentence_entities, "PER")
        organizations = _unique_texts(sentence_entities, "ORG")
        locations = _unique_texts(sentence_entities, "LOC")
        association_groups.append(
            {
                "association_id": f"A{len(association_groups) + 1:03d}",
                "paragraph_index": sentence["paragraph_index"],
                "sentence_index": sentence_index,
                "status": _mapping_status(people, organizations, locations),
                "people": people,
                "organizations": organizations,
                "locations": locations,
                "evidence": sentence["text"],
            }
        )

        if people and (organizations or locations):
            for person in people:
                relationships.append(
                    {
                        "relationship_id": f"R{len(relationships) + 1:03d}",
                        "person": person,
                        "organizations": organizations,
                        "locations": locations,
                        "evidence": sentence["text"],
                        "paragraph_index": sentence["paragraph_index"],
                        "sentence_index": sentence_index,
                        "mapping_type": "sentence_cooccurrence",
                    }
                )

    return {
        "relationships": relationships,
        "association_groups": association_groups,
    }
