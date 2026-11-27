from rest_framework.test import APIClient


def test_health_returns_ok_without_credentials():
    # No API key or login on purpose: health must stay public (it guards AllowAny in B5).
    client = APIClient()

    response = client.get("/api/health/")

    assert response.status_code == 200
    assert response.json() == {"status": "ok"}
