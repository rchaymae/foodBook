package com.foodbook.foodbook.review;

import com.foodbook.foodbook.user.UserDtos.UserSummary;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;

import java.time.Instant;
import java.util.List;

public final class ReviewDtos {

	private ReviewDtos() {
	}

	public record DishRatingInput(@NotBlank @Size(max = 100) String name, @Min(1) @Max(5) int rating) {
	}

	/**
	 * Body of a new or edited review. Sent as JSON, or as the "review" part of a multipart request
	 * whose "photos" parts are the pictures. On edit, {@code keepPhotos} lists the existing photo URLs to keep.
	 */
	public record ReviewRequest(
			@Min(1) @Max(5) int rating,
			@Size(max = 2000) String text,
			@Size(max = 10) List<@Valid DishRatingInput> dishes,
			List<String> keepPhotos) {
	}

	public record PlaceRef(Long id, String name) {
	}

	public record ReviewView(Long id, PlaceRef place, UserSummary author, int rating, String text,
							 List<String> photos, List<DishRatingInput> dishes, long helpfulCount,
							 boolean helpfulByMe, boolean mine, Instant createdAt, Instant updatedAt) {
	}

	public record ReviewPage(List<ReviewView> items, long total, int page, int size) {
	}
}
