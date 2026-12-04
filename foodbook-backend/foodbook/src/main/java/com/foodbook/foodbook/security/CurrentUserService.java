package com.foodbook.foodbook.security;

import com.foodbook.foodbook.common.UnauthorizedException;
import com.foodbook.foodbook.user.User;
import com.foodbook.foodbook.user.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;

import java.util.Optional;

/** Resolves the logged-in user from the JWT subject (the user id). */
@Service
@RequiredArgsConstructor
public class CurrentUserService {

	private final UserRepository userRepository;

	/** The logged-in user; fails with 401 if there is none. */
	public User get() {
		return find().orElseThrow(() -> new UnauthorizedException("Not logged in"));
	}

	/** The logged-in user, or empty for anonymous visitors (public endpoints). */
	public Optional<User> find() {
		return currentUserId().flatMap(userRepository::findById);
	}

	public Optional<Long> currentUserId() {
		Authentication auth = SecurityContextHolder.getContext().getAuthentication();
		if (auth == null || auth instanceof AnonymousAuthenticationToken || auth.getName() == null) {
			return Optional.empty();
		}
		try {
			return Optional.of(Long.parseLong(auth.getName()));
		} catch (NumberFormatException e) {
			return Optional.empty();
		}
	}
}
