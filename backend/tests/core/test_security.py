import uuid

import jwt

from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_access_token,
    hash_password,
    hash_refresh_token,
    verify_password,
)


def test_password_hashing():
    password = "SecurePassword123"

    hashed = hash_password(password)

    assert hashed != password
    assert verify_password(password, hashed)
    assert not verify_password("WrongPassword123", hashed)


def test_access_token_creation():
    user_id = uuid.uuid4()

    token = create_access_token(user_id)

    payload = decode_access_token(token)

    assert payload["sub"] == str(user_id)
    assert payload["type"] == "access"


def test_refresh_token_generation():
    token = create_refresh_token()

    assert len(token) > 40


def test_refresh_token_hashing():
    token = create_refresh_token()

    hashed = hash_refresh_token(token)

    assert len(hashed) == 64
    assert hashed != token
    assert hash_refresh_token(token) == hashed