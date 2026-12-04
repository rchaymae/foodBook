package com.foodbook.foodbook.user;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public final class UserDtos {

	private UserDtos() {
	}

	/** Small author card shown on reviews, questions and chat messages. */
	public record UserSummary(Long id, String username, String displayName, String avatarUrl) {
		public static UserSummary of(User u) {
			return new UserSummary(u.getId(), u.getUsername(), u.getDisplayName(), u.getAvatarUrl());
		}
	}

	public record Profile(Long id, String username, String displayName, String bio, String city,
						  String avatarUrl, long reviews, long questions, long helpfulVotes, boolean me) {
	}

	public record UpdateProfileRequest(
			@NotBlank @Size(max = 60) String displayName,
			@Size(max = 300) String bio,
			@Size(max = 80) String city) {
	}
}
