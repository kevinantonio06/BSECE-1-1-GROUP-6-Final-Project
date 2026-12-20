#!/bin/bash
cd "$(dirname "$0")" || exit 1
if ! command -v docker >/dev/null 2>&1; then
  echo "Docker CLI not found. Install Docker Desktop and try again."
  read -n 1
  exit 1
fi
if ! docker info >/dev/null 2>&1; then
  echo "Docker Desktop is not running. Starting it..."
  open -a Docker >/dev/null 2>&1 || true
  i=0
  while [ $i -lt 40 ]; do
    sleep 3
    if docker info >/dev/null 2>&1; then break; fi
    i=$((i+1))
  done
fi
if ! docker info >/dev/null 2>&1; then
  echo "Docker did not become ready in time."
  read -n 1
  exit 1
fi
echo "Starting this device..."
docker compose up -d --build || {
  echo "docker compose failed. Read the error above. If a port is already used by an old container, stop it on its own folder with docker compose down first."
  read -n 1
  exit 1
}
open http://localhost:3000 >/dev/null 2>&1 || true
echo "Device is running at http://localhost:3000"
