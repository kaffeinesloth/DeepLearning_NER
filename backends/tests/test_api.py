"""Tests for FastAPI endpoints."""

from fastapi.testclient import TestClient

from api.main import app


client = TestClient(app)


def test_health() -> None:
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_analyze() -> None:
    response = client.post(
        "/analyze",
        json={"text": "Tim Cook is the CEO of Apple in California."},
    )
    assert response.status_code == 200
    payload = response.json()
    assert payload["summary"]["entity_count"] == 3
    assert payload["relationships"][0]["person"] == "Tim Cook"
