package com.foodbook.foodbook.auth;

import com.foodbook.foodbook.auth.AuthDtos.AuthResponse;
import com.foodbook.foodbook.auth.AuthDtos.LoginRequest;
import com.foodbook.foodbook.auth.AuthDtos.RegisterRequest;
import com.foodbook.foodbook.security.CurrentUserService;
import com.foodbook.foodbook.user.UserDtos.UserSummary;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

	private final AuthService service;
	private final CurrentUserService currentUser;

	@PostMapping("/register")
	@ResponseStatus(HttpStatus.CREATED)
	public AuthResponse register(@Valid @RequestBody RegisterRequest req) {
		return service.register(req);
	}

	@PostMapping("/login")
	public AuthResponse login(@Valid @RequestBody LoginRequest req) {
		return service.login(req);
	}

	@GetMapping("/me")
	public UserSummary me() {
		return UserSummary.of(currentUser.get());
	}
}
