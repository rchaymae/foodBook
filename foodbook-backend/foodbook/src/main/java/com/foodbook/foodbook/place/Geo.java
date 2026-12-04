package com.foodbook.foodbook.place;

/** Distance helpers on plain latitude/longitude (no PostGIS needed). */
public final class Geo {

	private static final double EARTH_RADIUS_KM = 6371.0088;

	private Geo() {
	}

	public static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
		double dLat = Math.toRadians(lat2 - lat1);
		double dLng = Math.toRadians(lng2 - lng1);
		double a = Math.sin(dLat / 2) * Math.sin(dLat / 2)
				+ Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
				* Math.sin(dLng / 2) * Math.sin(dLng / 2);
		return 2 * EARTH_RADIUS_KM * Math.asin(Math.min(1, Math.sqrt(a)));
	}

	/** A box that contains the circle, used to narrow the query before the exact distance check. */
	public record Box(double south, double west, double north, double east) {
	}

	public static Box boxAround(double lat, double lng, double radiusKm) {
		double dLat = Math.toDegrees(radiusKm / EARTH_RADIUS_KM);
		double cos = Math.max(0.01, Math.cos(Math.toRadians(lat)));
		double dLng = Math.toDegrees(radiusKm / (EARTH_RADIUS_KM * cos));
		return new Box(lat - dLat, lng - dLng, lat + dLat, lng + dLng);
	}

	public static boolean validLatLng(Double lat, Double lng) {
		return lat != null && lng != null && lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180;
	}

	public static double round(double km) {
		return Math.round(km * 100.0) / 100.0;
	}
}
