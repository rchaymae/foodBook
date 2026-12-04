package com.foodbook.foodbook.auth;

import com.foodbook.foodbook.auth.AuthDtos.AuthResponse;
import com.foodbook.foodbook.auth.AuthDtos.LoginRequest;
import com.foodbook.foodbook.auth.AuthDtos.RegisterRequest;
import com.foodbook.foodbook.common.ConflictException;
import com.foodbook.foodbook.common.UnauthorizedException;
import com.foodbook.foodbook.security.TokenService;
import com.foodbook.foodbook.user.User;
import com.foodbook.foodbook.user.UserDtos.UserSummary;
import com.foodbook.foodbook.user.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Locale;

@Service
@RequiredArgsConstructor
public class AuthService {

	private final UserRepository users;
	private final PasswordEncoder passwordEncoder;
	private final TokenService tokens;

	@Transactional
	public AuthResponse register(RegisterRequest req) {
		String username = req.username().trim().toLowerCase(Locale.ROOT);
		String email = req.email().trim().toLowerCase(Locale.ROOT);
		if (users.existsByUsernameIgnoreCase(username)) {
			throw new ConflictException("This username is taken");
		}
		if (users.existsByEmailIgnoreCase(email)) {
			throw new ConflictException("An account already uses this email");
		}
		String displayName = req.displayName() == null || req.displayName().isBlank()
				? req.username().trim() : req.displayName().trim();
		User user = users.save(new User(username, email, passwordEncoder.encode(req.password()), displayName));
		return new AuthResponse(tokens.createToken(user), UserSummary.of(user));
	}

	@Transactional(readOnly = true)
	public AuthResponse login(LoginRequest req) {
		String login = req.login().trim();
		User user = (login.contains("@") ? users.findByEmailIgnoreCase(login) : users.findByUsernameIgnoreCase(login))
				.filter(u -> passwordEncoder.matches(req.password(), u.getPasswordHash()))
				.orElseThrow(() -> new UnauthorizedException("Wrong username or password"));
		return new AuthResponse(tokens.createToken(user), UserSummary.of(user));
	}
}
