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


class InvalidGoogleTokenError(Exception):
    def __init__(
            self,
            message: str = "Google authentication failed.",
    ):
        self.message = message
        super().__init__(message)


class AccountLinkRequiredError(Exception):
    def __init__(
            self,
            message: str = "This email is already registered.",
    ):
        self.message = message
        super().__init__(message)