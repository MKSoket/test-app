## Стек

- Python 3.12+
- Flask
- pytest
- Docker / Docker Compose
- GitHub Actions
- Ansible
- Bash + shellcheck

## Структура проекта

```text
simple-app/
├── app/
│   ├── __init__.py
│   ├── main.py
│   ├── requirements.txt
│   └── tests/
│       └── test_app.py
├── scripts/
│   └── server-info.sh
├── Dockerfile
├── docker-compose.yml
├── pytest.ini
├── ansible/
│   ├── playbook.yml
│   ├── inventory.ini
│   └── roles/
│       ├── docker/
│       │   └── tasks/main.yml
│       └── app/
│           ├── tasks/main.yml
│           └── handlers/main.yml
├── .github/
│   └── workflows/
│       └── build.yml
├── Makefile
└── README.md
```

## REST API

Приложение слушает порт `5000`.

| Метод | Endpoint | Описание | Успешный статус |
|---|---|---|---|
| GET | `/` | Приветственное сообщение | `200` |
| GET | `/health` | Health check | `200` |
| GET | `/api/users` | Список пользователей | `200` |
| POST | `/api/users` | Создание пользователя | `201` |
| GET | `/api/users/<id>` | Получить пользователя | `200` / `404` |
| DELETE | `/api/users/<id>` | Удалить пользователя | `200` / `404` |

Пример создания пользователя:

```bash
curl -X POST http://localhost:5000/api/users \
  -H 'Content-Type: application/json' \
  -d '{"name":"Charlie","email":"charlie@example.com"}'
```

Если в `POST /api/users` не передать обязательные поля `name` или `email`, API вернет `400 Bad Request`.

## Локальный запуск без Docker

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r app/requirements.txt
python app/main.py
```

Проверка:

```bash
curl http://localhost:5000/health
```

Ожидаемый ответ:

```json
{"status":"ok"}
```

## Тесты

```bash
pytest -q
```

В проекте реализованы тесты для:

- `GET /`
- `GET /health`
- `GET /api/users`
- успешного `POST /api/users`
- ошибки валидации `POST /api/users`
- дополнительной проверки `404`
- удаления пользователя

## Bash-скрипт диагностики

Скрипт находится в `scripts/server-info.sh`.

Запуск только диагностики сервера:

```bash
./scripts/server-info.sh
```

Проверка HTTP-сервисов:

```bash
./scripts/server-info.sh http://localhost:5000/health http://localhost:8080/health
```

Справка:

```bash
./scripts/server-info.sh --help
```

Скрипт выводит:

- дату, hostname, ОС, kernel, uptime;
- CPU, load average, RAM, disk `/`;
- список запущенных Docker-контейнеров, если Docker доступен;
- результаты HTTP health checks;
- логирует результат в `logs/server-info-YYYYMMDD.log`.

Если хотя бы один URL недоступен, скрипт завершится с exit code `1`.

Проверка shellcheck:

```bash
shellcheck scripts/server-info.sh
```

## Docker

Сборка образа:

```bash
docker build -t simple-app:latest .
```

Запуск контейнера:

```bash
docker run --rm -p 5000:5000 simple-app:latest
```

Проверка health endpoint:

```bash
curl http://localhost:5000/health
```

В `Dockerfile` добавлены:

- официальный образ `python:3.12-slim`;
- установка зависимостей из `app/requirements.txt`;
- запуск от непривилегированного пользователя `appuser`;
- `EXPOSE 5000`;
- `HEALTHCHECK`;
- запуск через `gunicorn`.

## Docker Compose

Запуск:

```bash
docker compose up -d --build
```

Проверка статуса:

```bash
docker compose ps
```

Логи:

```bash
docker compose logs -f app
```

Остановка:

```bash
docker compose down
```

## Ansible

Файлы Ansible находятся в каталоге `ansible/`.

По умолчанию `inventory.ini` настроен на локальный запуск:

```ini
[app_servers]
localhost ansible_connection=local
```

Запуск playbook:

```bash
ansible-playbook -i ansible/inventory.ini ansible/playbook.yml
```

Playbook выполняет:

1. установку Docker Engine и Docker Compose plugin на Debian/Ubuntu-хосте;
2. копирование приложения в `/opt/simple-app`;
3. запуск приложения через `docker compose up -d --build`;
4. перезапуск приложения через Ansible handler при изменении файлов.

Для реального сервера замените `localhost` в `ansible/inventory.ini` на IP-адрес или DNS-имя сервера, например:

```ini
[app_servers]
app-server-1 ansible_host=192.0.2.10 ansible_user=ubuntu
```

## GitHub Actions

Pipeline находится в `.github/workflows/build.yml`.

Он выполняет:

- установку Python 3.12;
- установку зависимостей;
- запуск `pytest`;
- установку `shellcheck`;
- проверку Bash-скрипта;
- сборку Docker-образа.

Pipeline запускается на `push` и `pull_request`.

## Makefile

Основные команды:

```bash
make install
make test
make lint-shell
make docker-build
make docker-run
make compose-up
make compose-logs
make compose-down
make server-info
make ansible-deploy
```

## Conventional Commits

Рекомендуемый порядок коммитов:

```bash
git add app
git commit -m "feat: add flask rest api"

git add app/tests
git commit -m "test: add api endpoint tests"

git add scripts/server-info.sh
git commit -m "feat: add server diagnostics script"

git add Dockerfile docker-compose.yml .dockerignore
git commit -m "build: add docker configuration"

git add .github/workflows/build.yml
git commit -m "ci: add build and test workflow"

git add ansible
git commit -m "feat: add ansible deployment"

git add Makefile README.md .gitignore
git commit -m "docs: add project documentation and helper commands"
```

## Быстрая проверка всего проекта

```bash
make install
make test
make lint-shell
make docker-build
make compose-up
./scripts/server-info.sh http://localhost:5000/health
make compose-down
```
