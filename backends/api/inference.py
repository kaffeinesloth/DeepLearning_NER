"""NER model loading and multi-paragraph inference logic."""

from collections import Counter
from functools import lru_cache
from pathlib import Path
import re
from threading import Lock
from time import perf_counter
from typing import Any

import torch
from transformers import AutoModelForTokenClassification, AutoTokenizer

from .config import (
    CHUNK_STRIDE,
    CONFIDENCE_DECIMALS,
    INFERENCE_BATCH_SIZE,
    MAX_LENGTH,
    MODEL_DIR,
)


PARAGRAPH_PATTERN = re.compile(r"\S.*?(?=\n\s*\n|\Z)", flags=re.DOTALL)
SENTENCE_BOUNDARY_PATTERN = re.compile(r"(?<=[.!?])\s+")


class ModelNotAvailableError(RuntimeError):
    """Raised when the exported model directory is incomplete."""


class NERInferenceEngine:
    """Load the trained model once and perform document-level NER."""

    def __init__(self, model_dir: Path = MODEL_DIR) -> None:
        required_files = [
            model_dir / "config.json",
            model_dir / "model.safetensors",
            model_dir / "tokenizer.json",
        ]
        missing = [str(path) for path in required_files if not path.exists()]
        if missing:
            raise ModelNotAvailableError(
                "The trained model export is incomplete: " + ", ".join(missing)
            )

        if torch.cuda.is_available():
            self.device = torch.device("cuda")
        elif torch.backends.mps.is_available():
            self.device = torch.device("mps")
        else:
            self.device = torch.device("cpu")

        self.tokenizer = AutoTokenizer.from_pretrained(str(model_dir), use_fast=True)
        self.model = AutoModelForTokenClassification.from_pretrained(str(model_dir))
        self.model.to(self.device)
        self.model.eval()
        self.id2label = {
            int(label_id): label for label_id, label in self.model.config.id2label.items()
        }
        self._inference_lock = Lock()

    @property
    def model_name(self) -> str:
        return str(getattr(self.model.config, "name_or_path", "bert-base-cased"))

    def predict_document(self, text: str) -> dict[str, Any]:
        """Extract PER, ORG and LOC entities from an English document."""
        if not isinstance(text, str):
            raise TypeError("Input text must be a string.")

        started_at = perf_counter()
        if not text.strip():
            return self._empty_result(len(text))

        paragraphs, sentences = self._split_document(text)
        chunks = self._build_chunks(sentences)
        token_spans = self._predict_token_spans(chunks)
        entities = self._merge_token_spans(text, sentences, token_spans)
        type_counts = Counter(entity["type"] for entity in entities)

        return {
            "summary": {
                "text_length": len(text),
                "paragraph_count": len(paragraphs),
                "sentence_count": len(sentences),
                "chunk_count": len(chunks),
                "entity_count": len(entities),
                "people_count": type_counts.get("PER", 0),
                "organization_count": type_counts.get("ORG", 0),
                "location_count": type_counts.get("LOC", 0),
                "relationship_count": 0,
                "processing_time_ms": round((perf_counter() - started_at) * 1000, 2),
            },
            "paragraphs": paragraphs,
            "sentences": sentences,
            "entities": entities,
        }

    @staticmethod
    def _empty_result(text_length: int) -> dict[str, Any]:
        return {
            "summary": {
                "text_length": text_length,
                "paragraph_count": 0,
                "sentence_count": 0,
                "chunk_count": 0,
                "entity_count": 0,
                "people_count": 0,
                "organization_count": 0,
                "location_count": 0,
                "relationship_count": 0,
                "processing_time_ms": 0.0,
            },
            "paragraphs": [],
            "sentences": [],
            "entities": [],
        }

    @staticmethod
    def _split_document(text: str) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
        paragraphs: list[dict[str, Any]] = []
        sentences: list[dict[str, Any]] = []
        global_sentence_index = 1

        for paragraph_index, paragraph_match in enumerate(
            PARAGRAPH_PATTERN.finditer(text), start=1
        ):
            paragraph_text = paragraph_match.group(0)
            paragraph_start = paragraph_match.start()
            paragraph_sentence_indices: list[int] = []
            local_start = 0
            local_ranges: list[tuple[int, int]] = []

            for boundary in SENTENCE_BOUNDARY_PATTERN.finditer(paragraph_text):
                local_ranges.append((local_start, boundary.start()))
                local_start = boundary.end()
            local_ranges.append((local_start, len(paragraph_text)))

            sentence_in_paragraph = 1
            for range_start, range_end in local_ranges:
                raw_segment = paragraph_text[range_start:range_end]
                leading_space = len(raw_segment) - len(raw_segment.lstrip())
                trailing_space = len(raw_segment) - len(raw_segment.rstrip())
                clean_start = range_start + leading_space
                clean_end = range_end - trailing_space if trailing_space else range_end
                if clean_start >= clean_end:
                    continue

                sentence = {
                    "paragraph_index": paragraph_index,
                    "sentence_index": global_sentence_index,
                    "sentence_in_paragraph": sentence_in_paragraph,
                    "text": paragraph_text[clean_start:clean_end],
                    "start": paragraph_start + clean_start,
                    "end": paragraph_start + clean_end,
                }
                sentences.append(sentence)
                paragraph_sentence_indices.append(global_sentence_index)
                global_sentence_index += 1
                sentence_in_paragraph += 1

            paragraphs.append(
                {
                    "paragraph_index": paragraph_index,
                    "text": paragraph_text,
                    "start": paragraph_start,
                    "end": paragraph_match.end(),
                    "sentence_indices": paragraph_sentence_indices,
                }
            )

        return paragraphs, sentences

    def _build_chunks(self, sentences: list[dict[str, Any]]) -> list[dict[str, Any]]:
        chunks: list[dict[str, Any]] = []
        for sentence in sentences:
            encoded = self.tokenizer(
                sentence["text"],
                return_offsets_mapping=True,
                return_overflowing_tokens=True,
                truncation=True,
                max_length=MAX_LENGTH,
                stride=CHUNK_STRIDE,
                padding=False,
            )
            for chunk_index in range(len(encoded["input_ids"])):
                model_inputs = {
                    key: encoded[key][chunk_index]
                    for key in self.tokenizer.model_input_names
                    if key in encoded
                }
                chunks.append(
                    {
                        "paragraph_index": sentence["paragraph_index"],
                        "sentence_index": sentence["sentence_index"],
                        "sentence_start": sentence["start"],
                        "model_inputs": model_inputs,
                        "offset_mapping": encoded["offset_mapping"][chunk_index],
                    }
                )
        return chunks

    def _predict_token_spans(self, chunks: list[dict[str, Any]]) -> list[dict[str, Any]]:
        probability_sums: dict[tuple[int, int, int], torch.Tensor] = {}
        observation_counts: Counter[tuple[int, int, int]] = Counter()
        span_metadata: dict[tuple[int, int, int], dict[str, int]] = {}

        for batch_start in range(0, len(chunks), INFERENCE_BATCH_SIZE):
            batch_chunks = chunks[batch_start : batch_start + INFERENCE_BATCH_SIZE]
            padded_batch = self.tokenizer.pad(
                [chunk["model_inputs"] for chunk in batch_chunks],
                padding=True,
                return_tensors="pt",
            )
            model_inputs = {
                key: value.to(self.device) for key, value in padded_batch.items()
            }

            with self._inference_lock, torch.inference_mode():
                probabilities = torch.softmax(
                    self.model(**model_inputs).logits, dim=-1
                ).cpu()

            for batch_index, chunk in enumerate(batch_chunks):
                offsets = chunk["offset_mapping"]
                for token_probabilities, (local_start, local_end) in zip(
                    probabilities[batch_index, : len(offsets)], offsets
                ):
                    if local_start == local_end:
                        continue
                    global_start = chunk["sentence_start"] + local_start
                    global_end = chunk["sentence_start"] + local_end
                    key = (chunk["sentence_index"], global_start, global_end)
                    if key not in probability_sums:
                        probability_sums[key] = torch.zeros_like(token_probabilities)
                    probability_sums[key] += token_probabilities
                    observation_counts[key] += 1
                    span_metadata[key] = {
                        "paragraph_index": chunk["paragraph_index"],
                        "sentence_index": chunk["sentence_index"],
                        "start": global_start,
                        "end": global_end,
                    }

        token_spans: list[dict[str, Any]] = []
        for key, probability_sum in probability_sums.items():
            average = probability_sum / observation_counts[key]
            predicted_id = int(torch.argmax(average))
            token_spans.append(
                {
                    **span_metadata[key],
                    "label": self.id2label[predicted_id],
                    "confidence": float(average[predicted_id]),
                }
            )
        return sorted(
            token_spans,
            key=lambda span: (span["sentence_index"], span["start"], span["end"]),
        )

    @staticmethod
    def _merge_token_spans(
        text: str,
        sentences: list[dict[str, Any]],
        token_spans: list[dict[str, Any]],
    ) -> list[dict[str, Any]]:
        sentence_lookup = {
            sentence["sentence_index"]: sentence for sentence in sentences
        }
        spans_by_sentence: dict[int, list[dict[str, Any]]] = {}
        for span in token_spans:
            spans_by_sentence.setdefault(span["sentence_index"], []).append(span)

        entities: list[dict[str, Any]] = []
        entity_id = 1

        for sentence_index in sorted(spans_by_sentence):
            current: dict[str, Any] | None = None

            def close_current() -> None:
                nonlocal current, entity_id
                if current is None:
                    return
                confidences = current.pop("token_confidences")
                current["entity_id"] = entity_id
                current["text"] = text[current["start"] : current["end"]]
                current["confidence"] = round(
                    sum(confidences) / len(confidences), CONFIDENCE_DECIMALS
                )
                current["evidence"] = sentence_lookup[sentence_index]["text"]
                entities.append(current)
                entity_id += 1
                current = None

            for span in spans_by_sentence[sentence_index]:
                label = span["label"]
                if label == "O":
                    close_current()
                    continue

                prefix, entity_type = label.split("-", maxsplit=1)
                starts_new = (
                    prefix == "B"
                    or current is None
                    or current["type"] != entity_type
                )
                if starts_new:
                    close_current()
                    sentence = sentence_lookup[sentence_index]
                    current = {
                        "type": entity_type,
                        "start": span["start"],
                        "end": span["end"],
                        "paragraph_index": span["paragraph_index"],
                        "sentence_index": sentence_index,
                        "sentence_in_paragraph": sentence["sentence_in_paragraph"],
                        "token_confidences": [span["confidence"]],
                    }
                else:
                    current["end"] = span["end"]
                    current["token_confidences"].append(span["confidence"])

            close_current()

        return entities


@lru_cache(maxsize=1)
def get_inference_engine() -> NERInferenceEngine:
    """Return the process-wide inference engine singleton."""
    return NERInferenceEngine()


def model_is_loaded() -> bool:
    return get_inference_engine.cache_info().currsize > 0
