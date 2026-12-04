package com.foodbook.foodbook.community;

import com.foodbook.foodbook.place.PlaceDtos.PlaceCard;
import com.foodbook.foodbook.user.UserDtos.UserSummary;
import jakarta.validation.constraints.*;

import java.time.Instant;

public final class CommunityDtos {

	private CommunityDtos() {
	}

	public record QuestionRequest(
			@NotBlank @Size(min = 5, max = 500) String text,
			@Size(max = 120) String areaName,
			@NotNull @DecimalMin("-90") @DecimalMax("90") Double latitude,
			@NotNull @DecimalMin("-180") @DecimalMax("180") Double longitude) {
	}

	public record QuestionView(Long id, UserSummary author, String text, String areaName,
							   double latitude, double longitude, boolean resolved, long messageCount,
							   Instant lastMessageAt, Instant createdAt, Double distanceKm, boolean mine) {
	}

	public record MessageRequest(@NotBlank @Size(max = 1000) String text, Long placeId) {
	}

	public record MessageView(Long id, Long questionId, UserSummary author, String text, PlaceCard place,
							  Instant createdAt) {
	}

	public record ResolveRequest(boolean resolved) {
	}

	/**
	 * What the server pushes on STOMP topics. On {@code /topic/questions/{id}}: MESSAGE (with message)
	 * and QUESTION_UPDATED. On {@code /topic/questions}: QUESTION_CREATED and QUESTION_UPDATED.
	 */
	public record ChatEvent(String type, QuestionView question, MessageView message) {
	}
}
