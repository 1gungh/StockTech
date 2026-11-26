class AuthenticationError(Exception):
    def __init__(
        self,
        message: str = "Authentication failed.",
    ):
        self.message = message
        super().__init__(message)


class AccountAlreadyExistsError(Exception):
    def __init__(
        self,
        message: str = "Account already exists.",
    ):
        self.message = message
        super().__init__(message)


class InvalidRefreshTokenError(Exception):
    def __init__(
        self,
        message: str = "Invalid or expired refresh token.",
    ):
        self.message = message
        super().__init__(message)