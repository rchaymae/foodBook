package com.foodbook.foodbook.place;

import com.foodbook.foodbook.user.UserDtos.UserSummary;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Set;

public final class PlaceDtos {

	private PlaceDtos() {
	}

	/** A pin on the map and a row in the results list. */
	public record PlaceSummary(Long id, String name, Category category, Set<String> cuisines,
							   String address, String neighborhood, String city,
							   double latitude, double longitude, Integer priceLevel, String photoUrl,
							   Double rating, long reviewCount, Boolean openNow, Double distanceKm,
							   boolean verified, boolean saved) {
	}

	public record DishView(String name, Double priceMad) {
	}

	public record HoursView(int dayOfWeek, String opens, String closes) {
	}

	public record PopularDish(String name, double rating, long mentions) {
	}

	public record PlaceDetail(Long id, String name, String description, Category category, Set<String> cuisines,
							  String address, String neighborhood, String city,
							  double latitude, double longitude, String phone, String website,
							  Integer priceLevel, String photoUrl, boolean verified,
							  Double rating, long reviewCount, Map<Integer, Long> ratingDistribution,
							  Boolean openNow, List<HoursView> hours, List<DishView> dishes,
							  List<PopularDish> popularDishes, UserSummary createdBy, Instant createdAt,
							  boolean saved, Long myReviewId, boolean mine) {
	}

	public record SearchResult(List<PlaceSummary> items, long total, int page, int size) {
	}

	public record CuisineCount(String key, long places) {
	}

	public record DishInput(@NotBlank @Size(max = 100) String name, @PositiveOrZero Double priceMad) {
	}

	public record HoursInput(@Min(1) @Max(7) int dayOfWeek,
							 @NotBlank @Pattern(regexp = "^([01]\\d|2[0-3]):[0-5]\\d$") String opens,
							 @NotBlank @Pattern(regexp = "^([01]\\d|2[0-3]):[0-5]\\d$") String closes) {
	}

	/** A user suggesting a place that is missing from the map (or its creator editing it). */
	public record PlaceRequest(
			@NotBlank @Size(max = 120) String name,
			@Size(max = 1000) String description,
			@NotNull Category category,
			@Size(max = 8) Set<@NotBlank @Size(max = 40) String> cuisines,
			@NotBlank @Size(max = 255) String address,
			@Size(max = 80) String neighborhood,
			@NotBlank @Size(max = 80) String city,
			@NotNull @DecimalMin("-90") @DecimalMax("90") Double latitude,
			@NotNull @DecimalMin("-180") @DecimalMax("180") Double longitude,
			@Size(max = 40) String phone,
			@Size(max = 255) String website,
			@Min(1) @Max(4) Integer priceLevel,
			@Size(max = 40) List<@Valid DishInput> dishes,
			@Size(max = 21) List<@Valid HoursInput> hours) {
	}

	/** A place attached to a chat message ("try this one"). */
	public record PlaceCard(Long id, String name, Category category, String neighborhood,
							double latitude, double longitude, String photoUrl, Double rating, long reviewCount) {
		public static PlaceCard of(Place p) {
			return new PlaceCard(p.getId(), p.getName(), p.getCategory(), p.getNeighborhood(),
					p.getLatitude(), p.getLongitude(), p.getPhotoUrl(), p.rating(), p.getReviewCount());
		}
	}
}
