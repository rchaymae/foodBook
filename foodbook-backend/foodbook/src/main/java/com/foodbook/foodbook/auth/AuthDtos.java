package com.foodbook.foodbook.auth;

import com.foodbook.foodbook.user.UserDtos.UserSummary;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public final class AuthDtos {

	private AuthDtos() {
	}

	public record RegisterRequest(
			@NotBlank @Pattern(regexp = "^[a-zA-Z0-9_.]{3,30}$",
					message = "3 to 30 letters, numbers, dots or underscores") String username,
			@NotBlank @Email @Size(max = 255) String email,
			@NotBlank @Size(min = 8, max = 100, message = "must be at least 8 characters") String password,
			@Size(max = 60) String displayName) {
	}

	/** {@code login} is a username or an email. */
	public record LoginRequest(@NotBlank String login, @NotBlank String password) {
	}

	public record AuthResponse(String token, UserSummary user) {
	}
}
