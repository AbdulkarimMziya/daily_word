from rest_framework.test import APIClient


def test_health_returns_ok_without_credentials():
    # No credentials on purpose: health must stay public even after the other
    # endpoints start requiring an API key, because the uptime ping calls it.
    client = APIClient()

    response = client.get("/api/health/")

    assert response.status_code == 200
    assert response.json() == {"status": "ok"}
