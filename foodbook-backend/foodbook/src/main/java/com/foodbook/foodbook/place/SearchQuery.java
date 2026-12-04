package com.foodbook.foodbook.place;

/**
 * Search filters. Location is either a circle (lat, lng, radiusKm) or the visible map box
 * (north, south, east, west); with neither the whole catalogue is searched.
 * {@code lat}/{@code lng} alone still give distances and the "distance" sort.
 */
public record SearchQuery(String q, Double lat, Double lng, Double radiusKm,
						  Double north, Double south, Double east, Double west,
						  Category category, String cuisine, Double minRating, Integer maxPrice,
						  Boolean openNow, String sort, Integer page, Integer size) {
}
