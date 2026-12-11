from fastapi.testclient import TestClient

from src.main import app


client = TestClient(app)


def test_catalog_paginates_products():
    response = client.get("/products", params={"offset": 1, "limit": 1})
    assert response.status_code == 200
    assert response.json()["products"][0]["id"] == 2
    assert response.json()["total"] == 50


def test_catalog_rejects_invalid_pagination():
    assert client.get("/products", params={"offset": -1}).status_code == 422
    assert client.get("/products", params={"limit": 0}).status_code == 422
