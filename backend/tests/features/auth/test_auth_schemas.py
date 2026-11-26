import pytest
from pydantic import ValidationError

from app.features.auth.schemas import (
    LoginRequest,
    RegisterRequest,
    RefreshTokenRequest,
)


def test_register_request_accepts_valid_data():
    request = RegisterRequest(
        display_name="StockTech User",
        email="user@example.com",
        password="SecurePassword123",
    )

    assert request.display_name == "StockTech User"
    assert request.email == "user@example.com"


def test_register_request_rejects_short_password():
    with pytest.raises(ValidationError):
        RegisterRequest(
            display_name="StockTech User",
            email="user@example.com",
            password="123",
        )


def test_login_request_accepts_valid_data():
    request = LoginRequest(
        email="user@example.com",
        password="SecurePassword123",
    )

    assert request.email == "user@example.com"


def test_refresh_request_requires_token():
    with pytest.raises(ValidationError):
        RefreshTokenRequest(
            refresh_token="",
        )