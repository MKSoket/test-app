from app.main import create_app


import pytest


@pytest.fixture()
def client():
    app = create_app()
    app.config.update(TESTING=True)
    return app.test_client()


def test_get_root(client):
    response = client.get("/")

    assert response.status_code == 200
    assert response.get_json() == {"message": "Hello, World!"}


def test_get_health(client):
    response = client.get("/health")

    assert response.status_code == 200
    assert response.get_json() == {"status": "ok"}


def test_get_users(client):
    response = client.get("/api/users")
    data = response.get_json()

    assert response.status_code == 200
    assert "users" in data
    assert len(data["users"]) >= 2


def test_post_user_success(client):
    payload = {"name": "Charlie", "email": "charlie@example.com"}

    response = client.post("/api/users", json=payload)
    data = response.get_json()

    assert response.status_code == 201
    assert data["id"] == 3
    assert data["name"] == payload["name"]
    assert data["email"] == payload["email"]


def test_post_user_validation_error(client):
    response = client.post("/api/users", json={"name": "Charlie"})
    data = response.get_json()

    assert response.status_code == 400
    assert data["error"] == "Missing required fields"
    assert data["missing_fields"] == ["email"]


def test_get_user_not_found(client):
    response = client.get("/api/users/999")

    assert response.status_code == 404
    assert response.get_json() == {"error": "User not found"}


def test_delete_user_success(client):
    response = client.delete("/api/users/1")

    assert response.status_code == 200
    assert response.get_json() == {"deleted": 1}

    response_after_delete = client.get("/api/users/1")
    assert response_after_delete.status_code == 404
