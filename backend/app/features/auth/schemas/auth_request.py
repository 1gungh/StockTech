from pydantic import (
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    field_validator,
)


class RegisterRequest(BaseModel):
    model_config = ConfigDict(
        str_strip_whitespace=True,
        extra="forbid",
    )

    display_name: str = Field(
        min_length=2,
        max_length=100,
    )

    email: EmailStr

    password: str = Field(
        min_length=8,
        max_length=128,
    )

    @field_validator("password")
    @classmethod
    def validate_password(cls, value: str) -> str:
        if value.isspace():
            raise ValueError(
                "Password tidak boleh hanya berisi spasi."
            )

        return value


class LoginRequest(BaseModel):
    model_config = ConfigDict(
        str_strip_whitespace=True,
        extra="forbid",
    )

    email: EmailStr

    password: str = Field(
        min_length=1,
        max_length=128,
    )


class RefreshTokenRequest(BaseModel):
    model_config = ConfigDict(
        extra="forbid",
    )

    refresh_token: str = Field(
        min_length=1,
        max_length=4096,
    )


class GoogleAuthRequest(BaseModel):
    model_config = ConfigDict(
        extra="forbid",
    )

    id_token: str = Field(
        min_length=1,
        max_length=8192,
    )