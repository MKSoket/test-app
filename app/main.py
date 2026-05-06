"""Simple REST API for DevOps junior test assignment."""

from __future__ import annotations

import os
from typing import Any

from flask import Flask, jsonify, request
from werkzeug import Response


INITIAL_USERS: dict[int, dict[str, Any]] = {
    1: {"id": 1, "name": "Alice", "email": "alice@gmail.com"},
    2: {"id": 2, "name": "Bob", "email": "bob@gmail.com"},
}


REQUIRED_USER_FIELDS = ("name", "email")


def create_app() -> Flask:
    """Create and configure the Flask application."""
    app = Flask(__name__)
    app.config["USERS"] = {user_id: user.copy() for user_id, user in INITIAL_USERS.items()}
    app.config["NEXT_USER_ID"] = max(INITIAL_USERS) + 1

    @app.get("/")
    def index() -> Response:
        return jsonify({"message": "Hello, World!"})

    @app.get("/health")
    def health() -> Response:
        return jsonify({"status": "ok"})

    @app.get("/api/users")
    def list_users() -> Response:
        users = sorted(app.config["USERS"].values(), key=lambda user: user["id"])
        return jsonify({"users": users})

    @app.post("/api/users")
    def create_user() -> tuple[Response, int]:
        payload = request.get_json(silent=True)

        if not isinstance(payload, dict):
            return jsonify({"error": "Request body must be a JSON object"}), 400

        missing_fields = [field for field in REQUIRED_USER_FIELDS if not payload.get(field)]
        if missing_fields:
            return (
                jsonify(
                    {
                        "error": "Missing required fields",
                        "missing_fields": missing_fields,
                    }
                ),
                400,
            )

        user_id = app.config["NEXT_USER_ID"]
        app.config["NEXT_USER_ID"] += 1

        user = {
            "id": user_id,
            "name": str(payload["name"]),
            "email": str(payload["email"]),
        }
        app.config["USERS"][user_id] = user

        return jsonify(user), 201

    @app.get("/api/users/<int:user_id>")
    def get_user(user_id: int) -> Response | tuple[Response, int]:
        user = app.config["USERS"].get(user_id)
        if user is None:
            return jsonify({"error": "User not found"}), 404
        return jsonify(user)

    @app.delete("/api/users/<int:user_id>")
    def delete_user(user_id: int) -> tuple[Response, int]:
        user = app.config["USERS"].pop(user_id, None)
        if user is None:
            return jsonify({"error": "User not found"}), 404
        return jsonify({"deleted": user_id}), 200

    @app.errorhandler(404)
    def not_found(_: Exception) -> tuple[Response, int]:
        return jsonify({"error": "Not found"}), 404

    @app.errorhandler(405)
    def method_not_allowed(_: Exception) -> tuple[Response, int]:
        return jsonify({"error": "Method not allowed"}), 405

    return app


application = create_app()


if __name__ == "__main__":
    port = int(os.getenv("PORT", "5000"))
    application.run(host="0.0.0.0", port=port)
