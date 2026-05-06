.PHONY: help install test lint-shell docker-build docker-run compose-up compose-down compose-logs server-info ansible-deploy clean

IMAGE_NAME ?= simple-app:latest
PORT ?= 5000

help:
	@echo "Available commands:"
	@echo "  make install        Install Python dependencies"
	@echo "  make test           Run pytest"
	@echo "  make lint-shell     Run shellcheck for Bash scripts"
	@echo "  make docker-build   Build Docker image"
	@echo "  make docker-run     Run Docker container"
	@echo "  make compose-up     Start app with Docker Compose"
	@echo "  make compose-down   Stop Docker Compose stack"
	@echo "  make compose-logs   Follow app logs"
	@echo "  make server-info    Run local diagnostics"
	@echo "  make ansible-deploy Run Ansible deployment"

install:
	python -m pip install --upgrade pip
	python -m pip install -r app/requirements.txt

test:
	pytest -q

lint-shell:
	shellcheck scripts/server-info.sh

docker-build:
	docker build -t $(IMAGE_NAME) .

docker-run:
	docker run --rm -p $(PORT):5000 $(IMAGE_NAME)

compose-up:
	docker compose up -d --build

compose-down:
	docker compose down

compose-logs:
	docker compose logs -f app

server-info:
	./scripts/server-info.sh http://localhost:5000/health

ansible-deploy:
	ansible-playbook -i ansible/inventory.ini ansible/playbook.yml

clean:
	rm -rf .pytest_cache app/__pycache__ app/tests/__pycache__ logs
