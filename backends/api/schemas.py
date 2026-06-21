"""Pydantic request and response schemas for the NER API."""

from typing import Literal

from pydantic import BaseModel, Field


EntityType = Literal["PER", "ORG", "LOC"]


class TextRequest(BaseModel):
    """Text submitted for NER or relationship analysis."""

    text: str = Field(min_length=1, max_length=100_000)


class HealthResponse(BaseModel):
    status: str
    model_available: bool
    model_loaded: bool
    model_name: str


class AnalysisSummary(BaseModel):
    text_length: int
    paragraph_count: int
    sentence_count: int
    chunk_count: int
    entity_count: int
    people_count: int
    organization_count: int
    location_count: int
    relationship_count: int = 0
    processing_time_ms: float


class EntityResult(BaseModel):
    entity_id: int
    text: str
    type: EntityType
    start: int
    end: int
    confidence: float
    paragraph_index: int
    sentence_index: int
    sentence_in_paragraph: int
    evidence: str


class AssociationGroup(BaseModel):
    association_id: str
    paragraph_index: int
    sentence_index: int
    status: str
    people: list[str]
    organizations: list[str]
    locations: list[str]
    evidence: str


class RelationshipResult(BaseModel):
    relationship_id: str
    person: str
    organizations: list[str]
    locations: list[str]
    evidence: str
    paragraph_index: int
    sentence_index: int
    mapping_type: Literal["sentence_cooccurrence"] = "sentence_cooccurrence"


class PredictResponse(BaseModel):
    summary: AnalysisSummary
    entities: list[EntityResult]


class AnalyzeResponse(PredictResponse):
    relationships: list[RelationshipResult]
    association_groups: list[AssociationGroup]
