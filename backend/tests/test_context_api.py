from fastapi.testclient import TestClient

from backend.api.auth import get_current_user
from backend.main import app


def _user():
    return {"id": "test-user", "username": "tester", "role": "user"}


def test_context_endpoints_require_and_return_governed_evidence():
    app.dependency_overrides[get_current_user] = _user
    try:
        with TestClient(app) as client:
            response = client.get("/api/context/resolve", params={"question": "新增用户收入"})
            assert response.status_code == 200
            assert response.json()["metrics"][0]["metric_key"] == "new_user_revenue_fix"
            impact = client.get("/api/context/impact/ads.ads_bs_day_report_v3")
            assert impact.status_code == 200
            assert impact.json()["subject"] == "ads.ads_bs_day_report_v3"
    finally:
        app.dependency_overrides.clear()
